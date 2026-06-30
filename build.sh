#!/usr/bin/env bash
# GC8 mainline 6.6 build — kernel (msm8953-mainline) + GC8 DTB + Android boot.img
# Mirrors the TC8 "Linux-as-Android boot.img" model and GC8_BUILD.md's pack geometry,
# but for mainline arm64 (Debian aarch64-linux-gnu- toolchain, no AVB/dtbo/dt).
#
#   out/Image.gz-dtb   gzip kernel + appended GC8 DTB (LK best-match selects it)
#   out/boot.img       Android boot.img v0 (stock GC8 geometry) -> flash `boot`
#   out/boot-initramfs.img  same kernel + busybox initramfs (UART bring-up shell)
set -euo pipefail

ROOT="${GC8_ROOT:-/root/gc8-6.6}"
LINUX="$ROOT/src/linux"
OUT="$ROOT/out"
MKBOOTIMG="${MKBOOTIMG:-tools/mkbootimg/mkbootimg.py}"
JOBS="$(nproc)"
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-

DTB_REL="arch/arm64/boot/dts/qcom/msm8953-poly-gc8.dtb"

# Stock GC8 boot.img geometry (from GC8_BUILD.md / stock boot.bin header)
BASE=0x80000000
KOFF=0x00008000
ROFF=0x01000000
TOFF=0x00000100
PAGE=2048
# Mainline cmdline: msm_serial registers the uartdm console as ttyMSM0.
CMDLINE_ROOT="console=ttyMSM0,115200 earlycon root=PARTLABEL=userdata rw rootwait clk_ignore_unused pd_ignore_unused"
CMDLINE_INITRD="console=ttyMSM0,115200 earlycon clk_ignore_unused pd_ignore_unused"

SKIP_KERNEL=0
for a in "$@"; do case "$a" in --skip-kernel) SKIP_KERNEL=1;; --jobs=*) JOBS="${a#--jobs=}";; esac; done

mkdir -p "$OUT"
cd "$LINUX"

if [[ $SKIP_KERNEL -ne 1 ]]; then
  echo "===> [1/4] configure (defconfig + msm8953.config)"
  make O="$OUT/kbuild" defconfig msm8953.config

  echo "===> [2/4] build Image.gz + dtbs (-j$JOBS)"
  make O="$OUT/kbuild" -j"$JOBS" Image.gz qcom/msm8953-poly-gc8.dtb
fi

KIMG="$OUT/kbuild/arch/arm64/boot/Image.gz"
DTB="$OUT/kbuild/$DTB_REL"
[[ -f "$KIMG" ]] || { echo "ERROR: $KIMG missing"; exit 1; }
[[ -f "$DTB"  ]] || { echo "ERROR: $DTB missing"; exit 1; }

echo "===> [3/4] append DTB to kernel -> Image.gz-dtb"
cat "$KIMG" "$DTB" > "$OUT/Image.gz-dtb"
cp "$DTB" "$OUT/msm8953-poly-gc8.dtb"

echo "===> [4/4] pack boot.img (stock geometry, empty ramdisk, root=PARTLABEL=userdata)"
: > "$OUT/empty-ramdisk"
gzip -c "$OUT/empty-ramdisk" > "$OUT/empty-ramdisk.gz" 2>/dev/null || cp "$OUT/empty-ramdisk" "$OUT/empty-ramdisk.gz"
python3 "$MKBOOTIMG" --header_version 0 --pagesize $PAGE \
  --base $BASE --kernel_offset $KOFF --ramdisk_offset $ROFF --tags_offset $TOFF \
  --cmdline "$CMDLINE_ROOT" \
  --kernel "$OUT/Image.gz-dtb" --ramdisk "$OUT/empty-ramdisk.gz" \
  --output "$OUT/boot.img"

# Uncompressed-Image variant (byte-closer to stock LK; fallback if gz misbehaves)
cat "$OUT/kbuild/arch/arm64/boot/Image" "$DTB" > "$OUT/Image-dtb"
python3 "$MKBOOTIMG" --header_version 0 --pagesize $PAGE \
  --base $BASE --kernel_offset $KOFF --ramdisk_offset $ROFF --tags_offset $TOFF \
  --cmdline "$CMDLINE_ROOT" \
  --kernel "$OUT/Image-dtb" --ramdisk "$OUT/empty-ramdisk.gz" \
  --output "$OUT/boot-uncompressed.img"

# Optional busybox-static initramfs variant (best UART bring-up artifact).
if [[ -f "$OUT/initramfs.cpio.gz" ]]; then
  echo "===> pack boot-initramfs.img (busybox UART shell)"
  python3 "$MKBOOTIMG" --header_version 0 --pagesize $PAGE \
    --base $BASE --kernel_offset $KOFF --ramdisk_offset $ROFF --tags_offset $TOFF \
    --cmdline "$CMDLINE_INITRD" \
    --kernel "$OUT/Image.gz-dtb" --ramdisk "$OUT/initramfs.cpio.gz" \
    --output "$OUT/boot-initramfs.img"
fi

echo; echo "[OK] artifacts:"
ls -la "$OUT"/Image.gz-dtb "$OUT"/boot.img "$OUT"/boot-initramfs.img 2>/dev/null
echo "boot.img size: $(stat -c%s "$OUT/boot.img") bytes (must be <= 64 MiB = 67108864)"
