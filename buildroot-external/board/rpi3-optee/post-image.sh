#!/bin/sh
# Build armstub8.bin (TF-A BL1 + FIP at 128 KiB) and the SD card image.
set -e

BOARD_DIR="$(dirname "$0")"
GENIMAGE_CFG="${BOARD_DIR}/genimage.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"

# TF-A rpi3 layout: BL1 at offset 0, FIP at 0x20000. Verify against the
# TF-A docs (docs/plat/rpi3.rst) for the TF-A version Buildroot ships.
dd if="${BINARIES_DIR}/bl1.bin" of="${BINARIES_DIR}/armstub8.bin" bs=1 conv=notrunc 2>/dev/null
dd if="${BINARIES_DIR}/fip.bin" of="${BINARIES_DIR}/armstub8.bin" bs=1 seek=131072 conv=notrunc 2>/dev/null

cp "${BOARD_DIR}/config.txt" "${BINARIES_DIR}/rpi-firmware/config.txt"

rm -rf "${GENIMAGE_TMP}"
genimage \
    --rootpath "${TARGET_DIR}" \
    --tmppath "${GENIMAGE_TMP}" \
    --inputpath "${BINARIES_DIR}" \
    --outputpath "${BINARIES_DIR}" \
    --config "${GENIMAGE_CFG}"
