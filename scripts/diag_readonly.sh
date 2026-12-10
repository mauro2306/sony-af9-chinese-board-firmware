#!/usr/bin/env bash
# READ-ONLY diagnostic of a Sony Android TV over network ADB.
# Writes nothing, installs nothing and changes no setting on the TV.
# Usage: ./diag_readonly.sh <TV_IP> [output_dir]
set -u
IP="${1:?Usage: $0 <TV_IP> [output_dir]}"
OUT="${2:-./diag_tv_$(date +%Y%m%d_%H%M%S)}"
DEV="$IP:5555"
mkdir -p "$OUT"

adb connect "$DEV"
echo ">> Accept the ADB authorization prompt on the TV screen if it appears..."
adb -s "$DEV" wait-for-device
A() { adb -s "$DEV" shell "$@"; }

A getprop                                                  > "$OUT/getprop.txt" 2>&1
A cat /system/etc/update_engine/update-payload-key.pub.pem > "$OUT/update-payload-key.pub.pem" 2>&1
A 'cat /proc/partitions 2>&1; df -h 2>&1'                  > "$OUT/storage.txt" 2>&1
A pm list packages -f                                       > "$OUT/packages.txt" 2>&1
A dumpsys ethernet                                          > "$OUT/ethernet.txt" 2>&1
A 'logcat -d -b all | grep -aE "Destination:|sRegionType|ModelVariationInfo|CTRL-EVENT-DISCONNECTED"' > "$OUT/region_wifi.txt" 2>&1

echo ">> Results in $OUT"
grep -E 'ro\.(build\.fingerprint|build\.date\.utc|boot\.(slot_suffix|verifiedbootstate))' "$OUT/getprop.txt"
echo "-- Board destination (stored in the board, not changed by a firmware update):"
grep -m3 -E "Destination:|sRegionType" "$OUT/region_wifi.txt"
