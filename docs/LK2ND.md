# lk2nd — open 2nd-stage LK for GC8

Stock GC8 LK (aboot) is closed; lk2nd is a community 2nd-stage LK that gives us a
reliable own fastboot (and later a key/touch trigger). Packed as an Android boot
image, chainloaded by stock LK: stock LK best-matches lk2nd's appended DTB by
`msm-id/board-id/pmic-id`, loads it, jumps; lk2nd then brings up USB fastboot.

- Source: `msm8916-mainline/lk2nd` (canonical; `msm8953-mainline/lk2nd` is archived).
  Pinned commit `fa1f52e` (2026-06-25). Target: `lk2nd-msm8953` (aarch32).
- GC8 target: `lk2nd/apq8053-poly-gc8.dts` — model "Polycom GC8", msm-id 0x130,
  board-id 0x08, pmic PMI8952. lk2nd's default msm8953 debug UART is
  BLSP1_UART0 @ `0x78AF000` = GC8 `ttyMSM0` — no override needed.
- `secure:no` → unsigned lk2nd runs; no AVB signing. Stock LK dislikes embedded
  QCDT → build with `LK2ND_QCDTBS=""` (appended-DTB path, matches GC8's scheme).

## Build (in CT143)
```
lk2nd/build.sh            # clone (pinned) + build -> lk2nd/out/lk2nd.img
```
Needs `gcc-arm-none-eabi device-tree-compiler libfdt-dev`. Output is an
`ANDROID!` image, base 0x80000000, page 2048, ~350 KB, GC8 DTB bundled.

## RAM test (no flash, safe)
```
fastboot boot lk2nd/out/lk2nd.img     # loads lk2nd into RAM; power-cycle to revert
```
Built with `LK2ND_FORCE_FASTBOOT=1` so it drops straight to its own fastboot
(GC8 has no volume keys). Confirm with `fastboot getvar product` / lk2nd banner.

## Flash later (persist)
Single-slot, no AVB/dtbo. Back up stock `boot` first (eMMC dump has `boot.bin`).
```
fastboot flash boot lk2nd/out/lk2nd.img
fastboot reboot
```
When flashed, lk2nd self-offsets by 512k in `boot` so later stages don't clobber it
(build handles this). lk2nd then chainloads the real kernel from `boot`'s payload.

## Recovery (EDL)
`secure:no`, so a bad `boot` is re-flashable. If it won't reach fastboot, recover
over EDL (PCB button at power-on → `05c6:9008`) and restore stock `boot.bin`:
```
edl w boot <stock boot.bin from CT143:/root/emmc/dump/>
```
See `FASTBOOT-ENTRY.md` and `../../gc8-re-notes/BOOT_CHAIN.md`.
