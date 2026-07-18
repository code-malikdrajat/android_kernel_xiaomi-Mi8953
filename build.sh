#!/bin/bash
#
# Compile script for Destruction kernel (msm8953)

SECONDS=0 # builtin bash timer

# ===== BUILD CONFIG =====
# Mirrors the workflow_dispatch inputs `config` and `kernelname`
CONFIG="${CONFIG:-mi8953.config}"
KERNELNAME="${KERNELNAME:-Naughty}"

export TZ=Asia/Jakarta
ZIPNAME="Kernel-${KERNELNAME}-$(TZ=Asia/Jakarta date +"%Y%m%d").zip"

KERNEL_DIR="$(pwd)"
CLANG_VER="clang-r547379"
CLANG_DIR="${KERNEL_DIR}/prebuilts/clang/host/linux-x86/${CLANG_VER}"
CLANG_PATH="${CLANG_DIR}/bin"

# ===== INSTALL DEPENDENCIES =====
# Skip with SKIP_DEPS=1 if your machine already has these installed.
if [ "${SKIP_DEPS:-0}" != "1" ]; then
echo "Installing build dependencies..."
sudo apt-get update
sudo apt-get install -y \
bc bison flex libssl-dev build-essential \
gcc-aarch64-linux-gnu gcc-arm-linux-gnueabi \
gcc-arm-linux-gnueabihf python3 lld aria2 cpio
fi

export ARCH=arm64
export SUBARCH=arm64
export CLANG_TRIPLE=aarch64-linux-gnu-
export CROSS_COMPILE=aarch64-linux-gnu-
export CROSS_COMPILE_ARM32=arm-linux-gnueabi-
export CC=clang
export LD=ld.lld
export AR=llvm-ar
export NM=llvm-nm
export OBJCOPY=llvm-objcopy
export OBJDUMP=llvm-objdump
export STRIP=llvm-strip
export LLVM=1
export LLVM_IAS=1
export KBUILD_BUILD_USER=Ghnkz
export KBUILD_BUILD_HOST=AmeMikana
export PATH="${CLANG_PATH}:/usr/bin:$PATH"

# ===== TOOLCHAIN SETUP =====
if ! [ -d "${CLANG_DIR}" ]; then
echo "Clang not found! Downloading AOSP ${CLANG_VER}..."
mkdir -p "${CLANG_DIR}"
if ! aria2c -x 16 -s 16 -k 1M \
"https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/${CLANG_VER}.tar.gz" \
-d "${KERNEL_DIR}" -o "${CLANG_VER}.tar.gz"; then
echo "Download failed! Aborting..."
exit 1
fi
tar -xzf "${KERNEL_DIR}/${CLANG_VER}.tar.gz" -C "${CLANG_DIR}"
rm -f "${KERNEL_DIR}/${CLANG_VER}.tar.gz"
fi

# ===== KERNELSU-NEXT SETUP =====
if [ -d "${KERNEL_DIR}/KernelSU-Next" ]; then
echo "KernelSU-Next folder already exists, skipping setup..."
else
curl -LSs "https://raw.githubusercontent.com/Ghnkz/KernelSU-Next/stable/kernel/setup.sh" | bash -s syscall
fi

# ===== BUILD =====
mkdir -p out
make O=out vendor/msm8953-perf_defconfig "$CONFIG"

echo -e "\nStarting compilation...\n"
make -j"$(nproc --all)" O=out Image.gz-dtb

if ! [ -f "out/arch/arm64/boot/Image.gz-dtb" ]; then
echo -e "\nKernel compilation failed!\n"
exit 1
fi

echo -e "\nKernel compiled succesfully! Zipping up...\n"

# ===== PACKAGE =====
git clone --depth=1 https://github.com/Ghnkz/Anykernel3 -b mika AnyKernel
cp out/arch/arm64/boot/Image.gz-dtb AnyKernel
rm -f ./*.zip
cd AnyKernel
zip -r9 "../$ZIPNAME" * -x '*.git*' README.md *placeholder
cd ..
rm -rf AnyKernel
rm -rf out/arch/arm64/boot

echo -e "\nCompleted in $((SECONDS / 60)) minute(s) and $((SECONDS % 60)) second(s) !"
echo -e "Output: $ZIPNAME"