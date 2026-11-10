#! /bin/sh -e
SCRATCH=scratch/$(basename "$0" .sh)
PATCHELF="${PATCHELF:?}"

for arch in ppc64 ppc64le; do
    rm -rf "${SCRATCH}"
    mkdir -p "${SCRATCH}"

    cp "endianness/${arch}/main" "endianness/${arch}/libtest.so" "${SCRATCH}/"

    rpath="${PWD}/${SCRATCH}"

    "${PATCHELF}" --output "${SCRATCH}/main-rpath" --set-rpath "$rpath" "${SCRATCH}/main"

    # The directory provides libtest.so, so --shrink-rpath must keep it.
    "${PATCHELF}" --output "${SCRATCH}/main-shrunk" --shrink-rpath --debug "${SCRATCH}/main-rpath"

    if ! "${PATCHELF}" --print-rpath "${SCRATCH}/main-shrunk" | grep -q "$rpath"; then
        echo "rpath was removed for ${arch}"
        exit 1
    fi
done
