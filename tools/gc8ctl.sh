#!/bin/bash
# gc8ctl — GC8 bench control. Runs on aibox HOST.
#   button via Pico (/dev/ttyACM*), power via gc8-power plug (CT142), mode via lsusb, console on ttyUSB0.
set -u
ACM=$(ls /dev/serial/by-id/usb-Raspberry_Pi_Pico_* 2>/dev/null | head -1); [ -n "${ACM:-}" ] || ACM=/dev/ttyACM0
CON=/dev/ttyUSB0
PLUG_CT=142; TOPIC="zigbee2mqtt/gc8-power/set"

pico(){ stty -F "$ACM" raw -echo 115200 2>/dev/null || { echo "NO-PICO@$ACM"; return 2; }
  ( timeout 2 cat "$ACM" > /tmp/.picoack ) & local p=$!; sleep 0.2
  printf '%s\n' "$*" > "$ACM"; wait "$p" 2>/dev/null; tr -d '\r' < /tmp/.picoack | grep -aE 'OK|STATE|ready' | tail -1; }

power(){ case "${1:-}" in
  off) pct exec $PLUG_CT -- mosquitto_pub -t "$TOPIC" -m '{"state":"OFF"}'; echo "plug OFF";;
  on)  pct exec $PLUG_CT -- mosquitto_pub -t "$TOPIC" -m '{"state":"ON"}';  echo "plug ON";;
  cycle) pct exec $PLUG_CT -- mosquitto_pub -t "$TOPIC" -m '{"state":"OFF"}'; sleep "${2:-6}"; pct exec $PLUG_CT -- mosquitto_pub -t "$TOPIC" -m '{"state":"ON"}'; echo "plug CYCLED";;
  *) echo "power off|on|cycle [s]";; esac; }

gcusb(){ lsusb | grep -iE '05c6:9008|18d1:d00d|095d:9160' || echo '(no GC8 SoC-USB device visible)'; }
mode(){ if lsusb|grep -q 05c6:9008; then echo EDL; elif lsusb|grep -q 18d1:d00d; then echo FASTBOOT; elif lsusb|grep -q 095d:9160; then echo NORMAL; else echo UNKNOWN; fi; }
con(){ stty -F "$CON" 115200 cs8 -cstopb -parenb -ixon -crtscts raw -echo 2>/dev/null; timeout "${1:-8}" cat "$CON"; }

enter_edl(){ echo "[*] press (low)"; pico low
  ( timeout 28 cat "$CON" > /tmp/.edlcon 2>/dev/null ) & local c=$!
  power off; sleep 5; power on; echo "[*] hold 9s through power-on"; sleep 9
  echo "[*] release (hiz)"; pico hiz; sleep 2
  echo "[*] mode=$(mode)  usb: $(gcusb|tr '\n' ' ')"
  echo "[*] console:"; tr '\r' '\n' < /tmp/.edlcon | grep -aiE 'welcome to lk|fastboot|reverting|dload|booting linux' | head -6; wait "$c" 2>/dev/null; }

cmd="${1:-}"; shift 2>/dev/null || true
case "$cmd" in
  btn)   pico "$@";;
  power) power "$@";;
  usb)   gcusb;;
  mode)  mode;;
  con)   con "$@";;
  edl)   enter_edl;;
  *) echo "usage: gc8ctl {btn low|hiz|tap [ms]|state | power off|on|cycle [s] | usb | mode | con [s] | edl}";;
esac
