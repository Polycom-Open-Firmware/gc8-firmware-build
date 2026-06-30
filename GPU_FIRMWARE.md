# GC8 Adreno A506 GPU firmware

The mainline msm DRM driver is built-in (=y) and probes the GPU **before the rootfs
is mounted**, so the GPU firmware must be **embedded in the kernel** via
`CONFIG_EXTRA_FIRMWARE` (FW_LOADER_USER_HELPER is off, so request_firmware can't wait
for the rootfs). The firmware is NOT committed here (proprietary Qualcomm/Poly blobs).

## Source (the device's own stock firmware)
Mount the stock `system` partition (mmcblk0p25, PARTLABEL=system) read-only; the files
live in `/etc/firmware/`:
- `a530_pm4.fw`, `a530_pfp.fw`  — a5xx PM4/PFP microcode (a530 == a5xx family, shared)
- `a530_gpmu.fw2`               — GPMU firmware
- `a506_zap.mdt` + `.b00/.b01/.b02` — signed zap shader (takes GPU out of secure mode)

## Build integration
Copy those 7 files to `<kernel-src>/firmware/qcom/`, then in msm8953.config:
    CONFIG_EXTRA_FIRMWARE="qcom/a530_pm4.fw qcom/a530_pfp.fw qcom/a530_gpmu.fw2 qcom/a506_zap.mdt qcom/a506_zap.b00 qcom/a506_zap.b01 qcom/a506_zap.b02"
    CONFIG_EXTRA_FIRMWARE_DIR="firmware"

## DT requirements (in msm8953-poly-gc8.dts)
- `&mdss`/`&mdp` = okay  -> the msm DRM component master binds -> card0/renderD128 form
  (the GPU is a *component* of the msm drm master; without it the GPU never inits).
- `&gpu { zap-shader { firmware-name = "qcom/a506_zap.mdt"; }; }` — the zap signed-fw path
  uses request_firmware_direct() with the name verbatim; must carry the qcom/ prefix to
  match the embedded blob.
- `&zap_shader_region { reg = <0x00 0x84000000 0x00 0x100000>; }` — base dtsi puts it at
  0x81800000 (8KB) which (a) is too small for the zap segment span and (b) collides with
  our larger mainline kernel image (-> "failed to reserve"). 1MB @ 0x84000000 is free.

## Verified
`/sys/kernel/debug/dri/0/gpu` -> "revision: 506 (5.0.6.0)", live ringbuffer w/ retired
fences; dmesg: a530_pm4/pfp loaded, zap loaded, no hw-init error. card0 + renderD128 present.
