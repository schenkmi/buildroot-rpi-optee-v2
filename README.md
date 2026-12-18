# buildroot-rpi-optee-v2


```
cd /work/buildroot-rpi-optee-v2
git submodule add https://github.com/buildroot/buildroot.git buildroot
cd buildroot
git checkout 2026.11
```

```
cd ..
git add .gitmodules external/buildroot
git commit -m "Add Buildroot 2026.11 as submodule"
```


# Build

## Normal

cd /work/buildroot-rpi-optee-v2/buildroot
make O=../buildroot-output-rpi3 BR2_EXTERNAL=../buildroot-external rpi3_optee_defconfig
make O=../buildroot-output-rpi3 2>&1 | tee ../buildroot-output-rpi3/build.log






## FIT variant


cd /work/buildroot-rpi-optee-v2/buildroot
make BR2_EXTERNAL=../buildroot-external rpi3_optee_fit_defconfig
### FIT variant only: build host tools, then generate keys and pubkey.dtb

make host-dtc host-uboot-tools

BR2_EXTERNAL_RPI3_OPTEE_PATH=../buildroot-external ../buildroot-external/board/rpi3-optee/gen-keys.sh

make 2>&1 | tee build.log

# Change and update config
cd /work/buildroot-rpi-optee-v2/buildroot
make BR2_EXTERNAL=../buildroot-external menuconfig

make BR2_EXTERNAL=../buildroot-external update-defconfig


# Flash SD card

cd /work/buildroot-rpi-optee-v2
sudo umount /dev/sdX?*
sudo dd if=buildroot-output-rpi3/images/sdcard.img of=/dev/sdX bs=1M conv=fdatasync status=progress


