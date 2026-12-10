# Sony KD-65AF9: reviving the TV with a Chinese KD-65A9F main board

*[Version française](README.fr.md)*

This is how a European **Sony KD-65AF9** (BRAVIA OLED, 2018, Android TV 10) was brought back to life with a **mainland-China KD-65A9F main board**. It ends up on an official Sony firmware with the Play Store and no Chinese interface.

- No root, no bootloader unlock, no eMMC programmer, no modified firmware.
- Only Sony's own signed OTA packages, installed with Sony's own updater, triggered over network ADB.
- It was tested on the **65"** model only (KD-65AF9 with a KD-65A9F board).
- It **should also work for the 55" KD-55AF9 / KD-55A9F**, which is the same 2018 OLED family on the same platform. The regional package (`sony_atvotafull_2018_…_hka_auth.zip`) contains one single inner zip that Sony uses for the whole 2018 range of that region, so the 55" receives the same file. This is **not tested**: check that your board also reports `DESTINATION_DTMB_CN` (`scripts/diag_readonly.sh`) before you start. Feedback welcome.
- The same logic probably applies to other 2018 Sony "UR" Android TVs (ZF9, XF90…) sold with Chinese boards, but this is untested too.

## Background

- Many AF9 boards die from the well-known **eMMC failure**: the TV is stuck on the logo, boot loops, or the eMMC is corrupted. The EU board is **1-983-356-11**.
- Cheap replacement boards are often **Chinese KD-65A9F boards (1-983-356-21)**. They fit and drive the panel, but they run the Chinese firmware: Chinese UI, no Google Play, Chinese apps.
- The Chinese and European models share the same Sony model ID (`0FA70A0BA0AB`), so Sony's signed packages for other regions install on the Chinese board.

## TL;DR: which firmware?

| Firmware on the Chinese board | Result |
|---|---|
| Chinese (original) | Works, but Chinese UI, no Google Play |
| **EU v6.6230** | Installs and boots (Play Store OK), **but**: the Ethernet port never gets a link, Wi-Fi drops every ~3 min, and **after standby the screen shows horizontal coloured lines or goes black** (the Sony logo is fine, the UI is still audible behind) |
| **Hong Kong v6.6230 (recommended)** | So far it works: Play Store, Ethernet link, normal picture after standby. Observed over a short period only, on one TV. Choose your own language and country during setup. |

What the screen looked like with the **EU firmware**, after standby (the pattern changes with the menu behind it):

<p>
<img src="images/eu_firmware_lines_after_standby_1.jpg" width="49%" alt="EU firmware on the Chinese board: coloured horizontal lines after standby">
<img src="images/eu_firmware_lines_after_standby_2.jpg" width="49%" alt="EU firmware on the Chinese board: green and white horizontal lines after standby">
</p>

With the **HK firmware** the picture has been normal so far (short observation period).

**Possible explanation (a hypothesis, not proven):** the board keeps its **destination** in its own memory: `DESTINATION_DTMB_CN`, region CN (ModelVariation key 39), and a firmware update does not change that (this part was checked). My guess is that the EU firmware, running with a Chinese destination, configures some hardware wrongly, which could explain the Ethernet and display problems. Hong Kong uses the same TV standard as China (DTMB), so the HK firmware may simply match that destination better. I have not identified the exact cause, and a hardware or timing issue can't be ruled out.

## Rollback and timestamps (important)

- **Rollback protection** (AVB): the TV refuses a package whose number is *lower* than the installed one. The number is in the inner zip name, e.g. `..._16062301000725.zip`. Moving between regions with the **same** number works (EU v6.6230 → HK v6.6230).
- **Build timestamp:** the HK v6.6230 build is **94 seconds older** than the EU v6.6230 build. `update_engine` logged `The current OS build timestamp (…) is newer than the maximum timestamp in the manifest (…)`, but **it did not block the install**. On this Sony build, that check is a warning only, so the EU → HK move went through.
- You **cannot** go back to an older package number, for example an older Chinese or HK firmware.

## What you need

- The TV with the Chinese board, connected to your network.
- A PC with `adb` (Android platform-tools).
- A USB stick formatted FAT32 or exFAT, with ~2 GB free.
- The **Hong Kong v6.6230** package from Sony: `sony_atvotafull_2018_1606230100_hka_auth.zip` (1,476,059,951 bytes). It is on Sony's Hong Kong support page ("Firmware update to v6.6230 for Hong Kong", sony-asia.com / sony.com.hk, document 00302385). Those pages may refuse visitors outside Asia.
- For reference, the EU package is `https://tv.update.me.sony.com/OND/2018/eu/main/PS215296/sony_atvotafull_2018_1606230100_eua_auth.zip`. It is **not recommended** on the Chinese board, as explained above.

Packages that were used (SHA-256 of the **inner** zip):

| Region | Inner zip | SHA-256 |
|---|---|---|
| HK v6.6230 | `sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip` | `35b084c91700e949127fbaff8f779947fd4425ad047b17f3b8e4ff452c125099` |
| EU v6.6230 | `sony_dtv0FA70A0BA0AB_00004100_16062301000725.zip` | `fde510726d427de2064188f60bc0b696b073a707e5d18460d242778fe77c0890` |

## Procedure

### 1. Enable ADB on the TV

Settings → Device Preferences → About → click **Build** 7 times. Then, in Developer options, enable **USB debugging** and **network ADB debugging**. Note the TV's IP address (Settings → Network).

### 2. Prepare the USB stick (on the PC)

```bash
unzip sony_atvotafull_2018_1606230100_hka_auth.zip   # gives the inner sony_dtv..._16062301000725.zip
sha256sum sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip
mkdir -p /media/<stick>/HK_FW && cp sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip /media/<stick>/HK_FW/
```

Copy the **inner** zip, not the outer `_auth.zip`. Eject the stick properly and plug it into the TV.

> The zip **must be on a USB stick**. If you copy it to the TV's internal storage, SELinux stops `update_engine` from reading it and the TV shows **error 1002** (nothing is written).

### 3. Run the update

```bash
adb connect <TV_IP>:5555            # accept the prompt on the TV
adb -s <TV_IP>:5555 shell ls /storage   # the USB volume is the entry that is not emulated/self/sdcard*, e.g. 1234-ABCD

chmod +x scripts/*.sh
export DEV=<TV_IP>:5555
export REMOTE_ZIP=/storage/<USB_VOLUME>/HK_FW/sony_dtv0FA70A0BA0AB_00004B00_16062301000725.zip
export ZIP_SHA256=35b084c91700e949127fbaff8f779947fd4425ad047b17f3b8e4ff452c125099

./scripts/sony_usb_ota_via_adb.sh prepare   # checks the zip from the TV, grants USB read permission
./scripts/sony_usb_ota_via_adb.sh start     # starts Sony's updater (about 5 minutes)
./scripts/sony_usb_ota_via_adb.sh status    # repeat until you see onPayloadApplicationComplete(errorCode=0)
./scripts/sony_usb_ota_via_adb.sh restore   # undoes the temporary changes
```

What `start` does is a single command, which you can also type by hand:

```bash
adb shell am start-foreground-service --user 0 \
  -n com.sony.dtv.systemupdate/com.sony.dtv.systemupdate.service.NddManualAgentService \
  -a com.sony.dtv.intent.action.START_UPDATE \
  --es com.sony.dtv.intent.extra.URL "file:///storage/<USB_VOLUME>/HK_FW/<inner zip>" \
  --ei com.sony.dtv.intent.extra.SEAECH_TYPE 0
```

(`SEAECH_TYPE` is Sony's spelling.) The TV may also say "Update ready, it will be installed when the TV is turned off".

The update is written to the **inactive slot** (A/B). The running system is untouched, and Sony's signature is checked before anything is written. If the new slot fails to boot, the TV falls back to the old one.

### 4. Switch to the new firmware

Turn the TV **off** with the remote. It restarts on the new slot, which takes a few minutes. Then check with `adb shell getprop ro.build.fingerprint`:

```
Sony/BRAVIA_UR1_4K_HK/BRAVIA_UR1_4K:10/QTG3.200305.006.S97/662301:user/release-keys
```

### 5. Factory reset

Do a factory reset (Settings → Device Preferences → Reset), then set the TV up with your own language and country. ADB is disabled again after the reset.

## Wi-Fi note

The Wi-Fi chip (MediaTek MT7668) follows the board's **CN** region. It cannot be changed without root. With the EU firmware the Wi-Fi dropped every ~3 minutes on a 5 GHz **DFS channel** (52–144); the CN region is my likely suspect, but this is not proven. Possible workarounds:

- use **Ethernet**: it has worked so far on the HK firmware; delete the saved Wi-Fi network so the TV always stays on the cable;
- or set your router's 5 GHz band to channels **36–48**, or use 2.4 GHz.

The kernel also has drivers for USB Ethernet adapters (Realtek RTL8153 `r8152`, ASIX AX88179).

## Read-only diagnostic

`scripts/diag_readonly.sh <TV_IP>` collects the build, partitions, Ethernet state and the board destination/region **without changing anything**.

## Credits and disclaimer

- The updater-service method comes from the Chiphell forum (thread 2915377), adapted to the 2018 UR platform.
- Discussion of the eMMC failure on these boards: elektroda.com.
- This worked on one TV. You do this at your own risk. Only official, Sony-signed packages are used, and the TV verifies them before writing.
