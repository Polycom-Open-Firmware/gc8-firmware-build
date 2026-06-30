#!/usr/bin/env bash
# GC8 lk2nd build — open 2nd-stage LK for the Polycom GC8 (APQ8053/MSM8953).
# Clones canonical lk2nd, drops in the GC8 device target, builds an Android-boot
# wrapped lk2nd.img (appended-DTB, secure:no). RAM-test with `fastboot boot`.
#
# Run inside CT143 (Debian 12 + internet + arm-none-eabi toolchain). aarch32 LK.
#   ./build.sh            # clone (pinned) + build -> out/lk2nd.img
#   ./build.sh --pull     # fetch + reset to PIN before building
set -euo pipefail

ROOT="${LK2ND_ROOT:-/root/gc8-lk2nd}"
SRC="https://github.com/msm8916-mainline/lk2nd"   # canonical (msm8953-mainline is archived)
PIN="${LK2ND_PIN:-fa1f52ea0f4e14484476d2031341d69bbc058213}"   # 2026-06-25
TREE="$ROOT/lk2nd"
DTS_DIR="$TREE/lk2nd/device/dts/msm8953"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/out"

PULL=0; for a in "$@"; do case "$a" in --pull) PULL=1;; esac; done

# deps (Debian/Ubuntu): aarch32 bare-metal gcc + dtc
need=(arm-none-eabi-gcc dtc make python3 git)
for t in "${need[@]}"; do command -v "$t" >/dev/null || {
  echo "missing $t — apt-get install -y gcc-arm-none-eabi device-tree-compiler libfdt-dev"; exit 1; }; done

mkdir -p "$ROOT"
if [[ ! -d "$TREE/.git" ]]; then
  git clone --recurse-submodules "$SRC" "$TREE"
fi
cd "$TREE"
if [[ $PULL -eq 1 ]]; then git fetch origin; git reset --hard "$PIN"; git submodule update --init --recursive; fi
echo "lk2nd @ $(git rev-parse --short HEAD)"

# drop in the GC8 device target + register its .dtb in ADTBS (idempotent)
cp "$HERE/apq8053-poly-gc8.dts" "$DTS_DIR/apq8053-poly-gc8.dts"
RULES="$DTS_DIR/rules.mk"
if ! grep -q "apq8053-poly-gc8.dtb" "$RULES"; then
  python3 - "$RULES" <<'PY'
import sys
p=sys.argv[1]; s=open(p).read()
n="\t$(LOCAL_DIR)/apq8053-lenovo-cd-18781y.dtb \\\n"
a="\t$(LOCAL_DIR)/apq8053-poly-gc8.dtb \\\n"
assert n in s, "anchor line not found in rules.mk"
open(p,"w").write(s.replace(n, n+a, 1))
print("registered apq8053-poly-gc8.dtb in ADTBS")
PY
fi

# Build. secure:no -> no SIGN_BOOTIMG. Stock LK dislikes embedded QCDT -> LK2ND_QCDTBS="".
# LK2ND_FORCE_FASTBOOT=1 -> drop to fastboot for the RAM test (GC8 has no volume keys).
make -j"$(nproc)" TOOLCHAIN_PREFIX=arm-none-eabi- \
  LK2ND_QCDTBS="" LK2ND_FORCE_FASTBOOT=1 lk2nd-msm8953

mkdir -p "$OUT"
cp "$TREE/build-lk2nd-msm8953/lk2nd.img" "$OUT/lk2nd.img"
echo
echo "[OK] $OUT/lk2nd.img  ($(stat -c%s "$OUT/lk2nd.img") bytes)"
echo "     RAM test:  fastboot boot $OUT/lk2nd.img"
