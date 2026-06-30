# gc8-firmware-build


The GC8's SOC does not seem to be connected to the display, The FFC going into the CSI/DSI header seems to only be for streaming captured video from a HDMI-CSI interface out via the SOC and the internal hub. The display is driven by a DL4101 usb to LVDS/eDP chip and is unconnected from the SOC. Other than backlight control and initialization of the DL4101 and lt2911 and a few other hosuekeeping functions, the SOC is a capture card.

Image packaging + dev/recovery tools for the **Polycom GC8**
(Qualcomm APQ8053 / MSM8953, single-slot, **appended-DTB, no AVB/dtbo/vbmeta**).

Kernel from `gc8-kernel-patches`, rootfs from `gc8-rootfs`. Unlike the i.MX
TC8/C60, GC8 is Qualcomm: LK/aboot, `fastboot`/EDL, `secure:no`.

## What it does
- Packs the mainline kernel + GC8 DTB into a stock-geometry Android `boot.img`
  (`build.sh`, via `mkbootimg`).
- Profiles (`profiles/`): `ram-nfs` (dev — RAM kernel + NFS root, eMMC untouched),
  `emmc-slot` (kernel to the `boot` slot).
- Bench/recovery tools (`tools/gc8ctl.sh`): button (Pico), power, mode, EDL.

## Dev loop — RAM + NFS, nothing written
```
fastboot boot out/boot-nfs.img     # RAM kernel, root over NFS; power-cycle to reboot
```
See `docs/NFS-DEV.md`. Persist to flash: `docs/KERNEL-SLOT.md`.
Getting into fastboot: `docs/FASTBOOT-ENTRY.md`.

## Repo layout
```
build.sh      # pack boot.img (mkbootimg, stock geometry, appended DTB)
profiles/     # ram-nfs.env, emmc-slot.env  (cmdline + ramdisk)
lk2nd/        # build.sh + apq8053-poly-gc8.dts  (open 2nd-stage LK / own fastboot)
tools/        # gc8ctl.sh  (+ edl/fastboot helpers)
docs/         # NFS-DEV, KERNEL-SLOT, FASTBOOT-ENTRY, LK2ND
out/          # build output (gitignored)
```
Needs `mkbootimg` (`$MKBOOTIMG`) and the kernel build tree (`$GC8_ROOT`).
RE reference: `gc8-re-notes/BOOT_CHAIN.md`, `debugging_actions.md`.
