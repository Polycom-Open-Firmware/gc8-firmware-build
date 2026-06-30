# Persist: kernel → boot slot (fastboot)

Single-slot, no AVB/dtbo. `boot.img` = stock geometry + appended DTB.

```
fastboot flash boot out/boot.img      # profiles/emmc-slot.env cmdline
fastboot reboot
```
Rootfs: flash `gc8-rootfs/out/rootfs.img` (label `userdata`) to the `userdata`
partition, or stay on NFS.

## Recovery
`secure:no`, so a bad `boot` is re-flashable. Back up stock `boot` first
(`gc8-re-notes/captures` has the full eMMC dump incl. `boot.bin`). If it won't
reach fastboot, recover over **EDL** (internal connector + button) — see
`FASTBOOT-ENTRY.md` and `gc8-re-notes/BOOT_CHAIN.md`.
