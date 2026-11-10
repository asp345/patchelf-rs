#! /bin/sh -e

SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp contiguous-note-sections "${SCRATCH}/"

# Two note sections with different alignments share one PT_NOTE segment.
# --set-interpreter must accept this binary.
"${PATCHELF}" --set-interpreter ld-linux-x86-64.so.2 "${SCRATCH}/contiguous-note-sections"
