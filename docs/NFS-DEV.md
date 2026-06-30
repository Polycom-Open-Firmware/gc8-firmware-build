# Dev loop: RAM kernel + NFS root

Iterate without touching eMMC. `fastboot boot` a kernel; rootfs over NFS;
power-cycle = clean reboot.

## Path
1. `gc8-rootfs` → unpack `out/rootfs.tar.gz` to the NFS server at `NFS_PATH`.
2. Initramfs brings up the **USB-Ethernet gadget** (the only NIC), `ip=dhcp`,
   then mounts `nfsroot` and switch_root.
3. Pack with `profiles/ram-nfs.env` → `out/boot-nfs.img`.
4. `fastboot boot out/boot-nfs.img`.

## Open
- USB-net gadget must enumerate over the SoC USB (internal / USB-C / SOM tap).
- NFS server = bench host (lab gateway `10.42.42.1`, or wherever the rootfs lives).
- Until the gadget NIC is up, the only access is the UART console (TX-only as wired —
  needs RX, or the gadget).
