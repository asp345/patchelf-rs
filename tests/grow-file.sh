#! /bin/sh -e

SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp simple-pie "${SCRATCH}/simple-pie"

printf '=%.0s' $(seq 1 4096) > "${SCRATCH}/foo.bin"

"${PATCHELF}" --add-rpath @"${SCRATCH}/foo.bin" "${SCRATCH}/simple-pie"

"${SCRATCH}/simple-pie"
