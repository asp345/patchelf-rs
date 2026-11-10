#! /bin/sh -e
SCRATCH=scratch/$(basename "$0" .sh)
READELF=${READELF:-readelf}

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp libsimple.so "${SCRATCH}"/

debugTag=$($READELF -d "${SCRATCH}/libsimple.so")
echo ".dynamic before: $debugTag"
if echo "$debugTag" | grep -q DEBUG; then
    echo "failed --add-debug-tag test. Expected no line with (DEBUG), got: $debugTag"
    exit 1
fi

"${PATCHELF}" --add-debug-tag "${SCRATCH}/libsimple.so"

debugTag=$($READELF -d "${SCRATCH}/libsimple.so")
echo ".dynamic before: $debugTag"
if ! echo "$debugTag" | grep -q DEBUG; then
    echo "failed --add-debug-tag test. Expected line with (DEBUG), got: $debugTag"
    exit 1
fi
