# GC8 display architecture

**TL;DR — this is a fancy display with the SOM acting as a video/HDMI capture
card.** The GC8 "screen" is effectively a self-contained USB monitor. The SOM
(SoC module) does not drive the glass with its own MIPI DSI; it produces video
that an external DisplayLink chain ingests and paints onto the panel — the SOM's
role is closer to a capture-card / video source than a classic panel driver.

## The actual signal chain (stock)
```
  SoC (MSM8953) renders a framebuffer
        |  USB
        v
  TI USB hub (0451:8242)
        |  USB
        v
  DL4101  (DisplayLink, USB video decoder)   17e9:ff17
        |  LVDS
        v
  LT2911R (Lontium LVDS -> MIPI DSI converter, i2c-5 @0x29)
        |  MIPI DSI
        v
  YSs99216oi050hd 5.0" HD panel
```
So the panel is fed **LVDS -> DSI by the LT2911R**, and the LVDS itself comes
from a **DisplayLink USB decoder**. Stock Android literally "pretends to be a
monitor": it renders to a virtual framebuffer that DisplayLink carries over USB.

## Why the SoC's native DSI is a dead end here
The LT2911R's own stock vendor driver (recovered/decompiled — see
`gc8-re-notes/captures/lt2911/`) only ever programs **LVDS-RX -> MIPI-TX**. It
has zero MIPI/DSI-receiver code and no input-select/mux register usage. The chip
consumes LVDS, not DSI, so the SoC's MIPI DSI never flows through it. There is
also no GPIO that selects "SoC DSI" vs "DisplayLink" as the panel source. Net:
the SoC's MDSS DSI0 does not reach the panel.

## What's in the tree anyway
- `gc8-kernel-patches/.../panel-mdss-yss99216.c` — a proper DRM DSI panel driver
  built from the stock YSs99216 DCS init, with a SoC-native `mdss_dsi0 -> panel`
  DT path. It compiles and packs into `boot.img`, but is **unconfirmed on
  hardware** and, per the above, most likely cannot light the panel on its own.
- `lontium-lt2911.c` (bridge) — the LVDS->DSI bridge driver matching the stock
  behaviour, for the DisplayLink path.

## Practical implication
To drive this display from mainline Linux you reproduce the DisplayLink path
(USB video -> DL4101 -> LVDS -> LT2911R -> panel), i.e. treat it as an external
USB monitor, rather than expecting the SoC to scan out to a local DSI panel.
