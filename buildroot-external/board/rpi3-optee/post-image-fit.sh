#!/bin/sh
# Replacement for post-image.sh when FIT signature verification is on.
set -e

BOARD_DIR="$(dirname "$0")"
GENIMAGE_CFG="${BOARD_DIR}/genimage-fit.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"
MKIMAGE="${HOST_DIR}/bin/mkimage"
DTC="${HOST_DIR}/bin/dtc"

# armstub8.bin = BL1 + FIP @128 KiB (see note in post-image.sh)
dd if="${BINARIES_DIR}/bl1.bin" of="${BINARIES_DIR}/armstub8.bin" bs=1 conv=notrunc 2>/dev/null
dd if="${BINARIES_DIR}/fip.bin" of="${BINARIES_DIR}/armstub8.bin" bs=1 seek=131072 conv=notrunc 2>/dev/null

# The firmware-provided DTB (which OP-TEE patches at runtime) is NOT used once the
# FIT carries its own fdt, so add the optee node statically.
"${DTC}" -I dtb -O dts -o "${BINARIES_DIR}/rpi3bp.dts" "${BINARIES_DIR}/bcm2837-rpi-3-b-plus.dtb"
cat >> "${BINARIES_DIR}/rpi3bp.dts" <<'EOF'
/ {
	firmware {
		optee {
			compatible = "linaro,optee-tz";
			method = "smc";
		};
	};
};
EOF
"${DTC}" -I dts -O dtb -o "${BINARIES_DIR}/bcm2837-rpi-3-b-plus-optee.dtb" "${BINARIES_DIR}/rpi3bp.dts"

# Build + sign the FIT (private key stays on the build host)
cp "${BOARD_DIR}/kernel.its" "${BINARIES_DIR}/kernel.its"
( cd "${BINARIES_DIR}" && "${MKIMAGE}" -f kernel.its -k "${BOARD_DIR}/keys" kernel.fit )

cp "${BOARD_DIR}/config.txt" "${BINARIES_DIR}/rpi-firmware/config.txt"

rm -rf "${GENIMAGE_TMP}"
genimage --rootpath "${TARGET_DIR}" --tmppath "${GENIMAGE_TMP}" \
    --inputpath "${BINARIES_DIR}" --outputpath "${BINARIES_DIR}" \
    --config "${GENIMAGE_CFG}"
