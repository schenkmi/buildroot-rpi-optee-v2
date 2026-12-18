#!/bin/sh
# One-off: create an RSA signing key and the public-key DTB that U-Boot embeds.
# Run from <buildroot> after `make host-uboot-tools` (needs mkimage with FIT signature support).
# Keep keys/ OUT of git (dev.key is the private key).
set -e


BR="$(pwd)"
EXT="$(realpath "${BR2_EXTERNAL_RPI3_OPTEE_PATH:-../buildroot-external}")"
BOARD_DIR="${EXT}/board/rpi3-optee"
KEYDIR="${BOARD_DIR}/keys"
MKIMAGE="${BR}/output/host/bin/mkimage"
DTC="${BR}/output/host/bin/dtc"
TMP="$(mktemp -d)"

mkdir -p "${KEYDIR}"
[ -f "${KEYDIR}/dev.key" ] || {
    openssl genpkey -algorithm RSA -out "${KEYDIR}/dev.key" \
        -pkeyopt rsa_keygen_bits:2048 -pkeyopt rsa_keygen_pubexp:65537
    openssl req -batch -new -x509 -key "${KEYDIR}/dev.key" -out "${KEYDIR}/dev.crt"
}

# Empty control DTB that mkimage -K fills with /signature/key-dev
echo '/dts-v1/; / { };' | "${DTC}" -I dts -O dtb -o "${BOARD_DIR}/pubkey.dtb"

# Dummy FIT with the same key-name-hint/algo as the real one, only to export the pubkey
echo dummy > "${TMP}/dummy.bin"
cat > "${TMP}/dummy.its" <<EOF
/dts-v1/;
/ {
	description = "dummy";
	#address-cells = <1>;
	images {
		kernel {
			data = /incbin/("dummy.bin");
			type = "kernel"; arch = "arm64"; os = "linux"; compression = "none";
			load = <0x80000>; entry = <0x80000>;
			hash-1 { algo = "sha256"; };
		};
	};
	configurations {
		default = "conf-1";
		conf-1 {
			kernel = "kernel";
			signature-1 {
				algo = "sha256,rsa2048";
				key-name-hint = "dev";
				sign-images = "kernel";
			};
		};
	};
};
EOF
( cd "${TMP}" && "${MKIMAGE}" -f dummy.its -K "${BOARD_DIR}/pubkey.dtb" -k "${KEYDIR}" -r dummy.fit )
rm -rf "${TMP}"
echo "wrote ${BOARD_DIR}/pubkey.dtb"
