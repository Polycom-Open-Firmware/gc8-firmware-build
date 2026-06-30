# Getting into fastboot

GC8's LK (aboot) is stock/closed — we can't rebuild it like TC8's u-boot.
Options, best first:

1. **lk2nd** — community 2nd-stage LK for msm8953, flashed to `boot` (or RAM-tested
   with `fastboot boot`). Reliable fastboot + can host a key/touch trigger (the GC8
   analog of the TC8 4-finger gesture). A touch trigger needs a GT911/Himax reader in
   lk2nd — stretch. Build/RAM-test/flash/recovery: `docs/LK2ND.md` (GC8 target built).
2. **EDL button** — manual PCB button held at power-on → EDL (internal connector
   only; PBL mux default). From a host, re-flash or `boot`. Hands-free needs the
   actuator on the correct EDL pad (the Pico is currently mis-wired — it does not
   trigger EDL).
3. **blank-boot revert** — stock LK falls to fastboot when `boot` won't load
   ("Could not do normal boot. Reverting to fastboot mode."). Used during bring-up.

Notes: no `fastboot oem edl` on stock LK; `set_download_mode` is fused off.
Full state machine + USB mux behavior: `gc8-re-notes/debugging_actions.md`.
