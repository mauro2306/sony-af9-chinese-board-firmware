#!/usr/bin/env bash
# Install an official Sony A/B OTA package (2018 "UR" Android TV 10 platform,
# e.g. KD-65AF9 / KD-65A9F) from a USB stick, by calling Sony's own updater
# service over network ADB. No root, no unlock, no modified firmware: the
# TV's update_engine still checks Sony's signature before writing anything.
#
# It writes the INACTIVE slot only. The running system is untouched until
# you power the TV off (that is when it switches slot). If the new slot does
# not boot, the bootloader falls back to the old one.
#
# Method adapted from Chiphell thread 2915377 (Sony "NddManualAgentService").
#
# Requirements:
#   - TV: Developer options -> USB debugging + network ADB enabled
#   - A USB stick (FAT32/exFAT) with the INNER zip
#     (sony_dtv<model>_<variant>_<package>.zip, extracted from
#     sony_atvotafull_..._auth.zip) plugged into the TV
#   - adb on the PC
#
# Usage:
#   DEV=<TV_IP>:5555 REMOTE_ZIP=/storage/<USB_VOLUME>/<folder>/<inner.zip> \
#   ZIP_SHA256=<sha256 of the inner zip> ./sony_usb_ota_via_adb.sh <phase>
#
# Phases:
#   prepare : check the zip from the TV (SHA-256), grant the updater the
#             USB read permission, temporarily disable online OTA provisioning
#   start   : start an on-TV log recorder, then Sony's updater on the zip
#   status  : show the update progress / result lines recorded on the TV
#   restore : undo the temporary changes of "prepare" (always run it after)
#   switch  : optional, open Sony's "restart to apply update" screen
#             (simply powering the TV off with the remote does the same)
#
# Tip: find the USB volume name with:  adb -s <TV_IP>:5555 shell ls /storage
set -uo pipefail
DEV="${DEV:?set DEV=<TV_IP>:5555}"
REMOTE_ZIP="${REMOTE_ZIP:-}"
ZIP_SHA256="${ZIP_SHA256:-}"
LOGDIR=/data/local/tmp/upd
A() { timeout "${TO:-60}" adb -s "$DEV" shell "$@" </dev/null; }

need_zip() {
  [ -n "$REMOTE_ZIP" ] || { echo "!! set REMOTE_ZIP=/storage/<USB volume>/<folder>/<inner zip>"; exit 1; }
  case "$REMOTE_ZIP" in
    /storage/emulated/*|/sdcard/*) echo "!! the zip must be on a USB stick: SELinux blocks update_engine from internal storage (error 1002)"; exit 1;;
  esac
}
ensure() {  # (re)connect until the TV answers (Wi-Fi may drop)
  local i
  for i in $(seq 1 90); do
    [ "$(TO=8 A echo ok 2>/dev/null | tr -d '\r')" = ok ] && return 0
    adb disconnect "$DEV" >/dev/null 2>&1 </dev/null
    timeout 8 adb connect "$DEV" >/dev/null 2>&1 </dev/null
    sleep 2
  done
  echo "!! TV unreachable"; exit 1
}
retry() {  # short TV command, retried across network drops
  local i
  for i in $(seq 1 10); do ensure; A "$@" && return 0; sleep 3; done
  return 1
}

case "${1:-}" in
  prepare)
    need_zip
    [ -n "$ZIP_SHA256" ] || { echo "!! set ZIP_SHA256 (sha256sum of the inner zip on your PC)"; exit 1; }
    ensure
    echo "Current build: $(A getprop ro.build.fingerprint | tr -d '\r')  slot: $(A getprop ro.boot.slot_suffix | tr -d '\r')"
    echo ">> Checking the zip from the TV (SHA-256, takes a minute)..."
    R=""
    for i in $(seq 1 5); do
      ensure
      R=$(TO=240 A "sha256sum '$REMOTE_ZIP'" | cut -d' ' -f1 | tr -d '\r')
      [ -n "$R" ] && break
    done
    echo "expected: $ZIP_SHA256"; echo "TV      : ${R:-none}"
    [ "$R" = "$ZIP_SHA256" ] || { echo "!! zip missing or corrupted - stopping"; exit 1; }
    retry pm grant com.sony.dtv.systemupdate android.permission.READ_EXTERNAL_STORAGE || exit 1
    retry pm disable-user --user 0 com.sony.dtv.otaurlprovisioning || exit 1
    echo ">> Ready. Next: $0 start"
    ;;
  start)
    need_zip
    ensure
    # stop a previous recorder (not pkill -f: it would match this very command)
    A "for p in \$(pidof logcat); do grep -q upd /proc/\$p/cmdline 2>/dev/null && kill \$p; done; rm -rf $LOGDIR; mkdir -p $LOGDIR"
    A "nohup setsid logcat -b main,system,crash -v time -f $LOGDIR/log -r 8192 -n 6 >/dev/null 2>&1 </dev/null &"
    sleep 2
    ensure
    # "SEAECH_TYPE" is Sony's own spelling of the extra name.
    A am start-foreground-service --user 0 \
      -n com.sony.dtv.systemupdate/com.sony.dtv.systemupdate.service.NddManualAgentService \
      -a com.sony.dtv.intent.action.START_UPDATE \
      --es com.sony.dtv.intent.extra.URL "file://$REMOTE_ZIP" \
      --ei com.sony.dtv.intent.extra.SEAECH_TYPE 0
    echo ">> Started (about 5 minutes). Follow with: $0 status"
    echo "   Success = 'onPayloadApplicationComplete(errorCode=0)'. Do not unplug the stick before that."
    ;;
  status)
    ensure
    A "cat $LOGDIR/log.* $LOGDIR/log 2>/dev/null | grep -aiE 'update_engine|NddManual|UpdateSession|errorCode|postinstall|percent=' | tail -${N:-30}"
    ;;
  restore)
    retry pm enable com.sony.dtv.otaurlprovisioning
    retry pm revoke com.sony.dtv.systemupdate android.permission.READ_EXTERNAL_STORAGE
    echo ">> Temporary changes undone. Power the TV off with the remote to switch to the new firmware."
    ;;
  switch)
    retry am start -n com.sony.dtv.systemupdate/com.sony.dtv.systemupdate.ui.activities.SwitchSlotActivity \
      -a com.sony.dtv.intent.action.SHOW_UPDATE_CONFIRMATION
    echo ">> Confirm on the TV: it restarts onto the new firmware."
    ;;
  *) echo "Usage: DEV=... REMOTE_ZIP=... ZIP_SHA256=... $0 prepare|start|status|restore|switch"; exit 1;;
esac
