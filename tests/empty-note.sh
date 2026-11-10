#! /bin/sh -e

SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"
cp "$(dirname "$(readlink -f "$0")")/empty-note" "${SCRATCH}/"

# One of this binary's PT_NOTE segments is too small to hold a note.
# --set-interpreter must accept it.
"${PATCHELF}" --set-interpreter ld-linux-x86-64.so.2 "${SCRATCH}/empty-note"
