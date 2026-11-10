#! /bin/sh -e
SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp libtoomanystrtab.so "${SCRATCH}"/

"${PATCHELF}" --set-rpath "\$ORIGIN" "${SCRATCH}/libtoomanystrtab.so"

# The library has a second section named .shstrtab (too-many-strtab2.s).
# Patching it a second time must work as well.
exitCode=0
("${PATCHELF}" --set-rpath "\$ORIGIN" "${SCRATCH}/libtoomanystrtab.so") || exitCode=$?
if test "$exitCode" != 0; then
    echo "bad exit code!"
    exit 1
fi

