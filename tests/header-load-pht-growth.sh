#! /bin/sh -e

if test "$(uname -m)" != x86_64 || test "$(uname)" != Linux; then
    exit 77
fi

SCRATCH="scratch/$(basename "$0" .sh)"
READELF=${READELF:-readelf}

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"
cp notes-after-interp "${SCRATCH}/main"

# Eight bytes longer than the original, so .interp has to move and the
# program header table has to grow.
interpreter=$("${PATCHELF}" --print-interpreter notes-after-interp)
newInterpreter="$(dirname "${interpreter}")/////////$(basename "${interpreter}")"
"${PATCHELF}" --set-interpreter "${newInterpreter}" "${SCRATCH}/main"

# A second rewrite grows the run path. A LOAD segment must still cover the
# whole program header table.
"${PATCHELF}" --set-rpath "$(pwd):$(printf '%0200d' 0)" "${SCRATCH}/main"

check_phdr_covered() {
    phdr=$("${READELF}" -lW "${SCRATCH}/main" | awk '$1 == "PHDR" { print $2, $5 }')
    read -r phdr_offset phdr_size <<EOF
${phdr}
EOF
    phdr_end=$((phdr_offset + phdr_size))
    "${READELF}" -lW "${SCRATCH}/main" | awk '$1 == "LOAD" { print $2, $5 }' | {
        covered=0
        while read -r offset size; do
            if test "$((offset))" -le "$((phdr_offset))" &&
                test "$((offset + size))" -ge "${phdr_end}"; then
                covered=1
            fi
        done
        test "${covered}" -eq 1
    }
}

check_phdr_covered

"${SCRATCH}/main"

# A third, larger rewrite must preserve that coverage too.
"${PATCHELF}" --add-rpath "$(printf '%06000d' 0)" "${SCRATCH}/main"
check_phdr_covered
"${SCRATCH}/main"
