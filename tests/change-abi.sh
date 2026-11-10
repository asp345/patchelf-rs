#! /bin/sh -e

SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp simple-pie "${SCRATCH}/simple-pie"

OLDABI=$("${PATCHELF}" --print-os-abi "${SCRATCH}/simple-pie")
test -n "$OLDABI"

for ABI in "System V" "HP-UX" "NetBSD" "Linux" "GNU Hurd" "Solaris" "AIX" "IRIX" "FreeBSD" "Tru64" "OpenBSD" "OpenVMS"; do
  echo "Set OS ABI to '$ABI'..."
  "${PATCHELF}" --set-os-abi "$ABI" "${SCRATCH}/simple-pie"

  echo "Check is OS ABI is '$ABI'..."
  NEWABI=$("${PATCHELF}" --print-os-abi "${SCRATCH}/simple-pie")
  test "$NEWABI" = "$ABI"
done

"${PATCHELF}" --set-os-abi "$OLDABI" "${SCRATCH}/simple-pie"

"${SCRATCH}/simple-pie"
