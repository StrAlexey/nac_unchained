# NAC UNCHAINED

A set of add-ons ("features") for the **NAC Wave 4** head unit (HW19 and HW21). It will probably be extended to Wave2 and/or other variants.

The features are installed on the NAC's working file system and survive reboots. Each one installs and uninstalls on its own: any combination, in any order. Factory files are never replaced as a whole. A feature changes only its own line, block or a few bytes, and restores exactly those on removal.

## What this fork adds

This is a fork of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained) v1.5. It adds:

- features **10–13** for CarPlay: the track and the album cover on the cluster, map drag, 60 pictures per second;
- installers that finish even if the connection drops, and do not run two at a time.

What was changed, why, and what was and was not checked: **[FORK_CHANGES.md](FORK_CHANGES.md)**.

## READ THIS FIRST

The features were tested, and are known to work, **only on a Peugeot 3008 (P84)**.

**DO NOT TRY TO INSTALL ON WAVE2** — at best, the installer will refuse; at worst, you may end up with a bricked unit. You have been warned. When Wave2 is supported, I will let you know.

- **Other vehicles were not tested.** Installation on any other car has not been checked, even on one with the same NAC Wave 4 head unit.
- **Operation on other cars is not guaranteed.** A feature may not work there at all, or may work wrongly. Installing on another car is entirely at your own risk.

## Features

| No. | Folder | What it does |
|---|---|---|
| 01 | `01_AA_AutoStart` | Android Auto starts by itself when the phone is plugged in, like CarPlay |
| 02 | `02_Wireless_AA_CarPlay` | Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot |
| 03 | `03_True_Fullscreen` | Android Auto and CarPlay across the whole 1920×720 screen, no side panels |
| 04 | `04_Cluster_Nav_From_Phone` | the Android Auto map on the instrument cluster, cut from the main screen. Deprecated for now, because there is a much better alternative: 06 |
| 05 | `05_Speed_And_Touch` | twice the frame rate, instant touch, Android Auto at 60 frames per second |
| 06 | `06_AA_Proxy_Cluster_Map` | AA and Carplay own navigation picture on the instrument cluster. A killer feature: the most sought-after 'Google Maps on the cluster' |
| 07 | `07_Debloating` | less CPU load: five engineering diagnostics services do not start |
| 08 | `08_Rear_Camera_Tweaks` | the rear camera on the whole wide screen, sharper, 25 frames per second. Only for VP1 so far (rear camera only!) |
| 09 | `09_Themes_Menus` | **Peugeot ONLY!** Themes 3 and 5 swapped; new themes 7 SAPPHIRE and 8 CASHMERE (adapted from DS). To see new themes, first make sure that you telecoded all 8 ambiances! |
| 10 | `10_CarPlay_Cluster_Info` | the CarPlay track title, album and artist on the instrument cluster |
| 11 | `11_CarPlay_Map_Drag` | CarPlay maps can be dragged with one finger (about 300 ms lag on the car where it was tried) |
| 12 | `12_CarPlay_Cover` | the CarPlay album cover of the current track on the cluster (use with 10) and on the Music screen |
| 13 | `13_CarPlay_60FPS` | CarPlay asks the phone for 60 pictures per second instead of 30 (firmware 44.06.44.22 only; checked on a bench, never run on a car) |

- **04 and 06 are alternatives:** both put a map on the instrument cluster, so they are never installed together.
- **06 asks for the cluster type during installation:** CIROCCO or Visteon.
- **10 and 12 go together:** 10 puts the text on the cluster, 12 the cover. 12 also stops the Music screen from keeping an old cover. Each patches only its own bytes, so they install in any order, also next to 03 (11 and 03 patch different places of the same `libCarPlayAL`).
- **10, 11 and 12 were tried on one car only** (Peugeot 3008 GT 2021, 44.07.33.32, iPhone with iOS 26). Each module README says what was checked and what was not.

## Requirements

- NAC Wave 4 with firmware **44.07.33.32** or **44.06.44.22**. New versions will be added in due course.
- A root shell on the NAC. You all know how to get one, so we won't cover it here ;)
- A way to copy files to the NAC: FTP, a USB stick, etc.

## Installation

1. Copy the **whole** project folder to the NAC as `/var/temp/NAC_UNCHAINED`. A single feature folder will not install without the `_framework` folder next to it.
2. Open a shell on the NAC and go to that folder:
   ```
   cd /var/temp/NAC_UNCHAINED
   ```
3. Run the dialog:
   ```
   sh install-all.sh
   ```
   - It lists all features and shows which ones are already installed.
   - Enter numbers (`2 5`) or `all`; Enter alone exits.
   - It asks `y` before installing, and asks once about a reboot at the end.

Without questions, by numbers:
```
sh install-all.sh 01 03
```

One feature on its own:
```
sh 02_Wireless_AA_CarPlay/install.sh
```

Always run the scripts as `sh <script>`: a USB stick on the NAC is mounted without execute permission.

**If the connection drops** while a script is writing, the script goes on to its end. Run at a terminal, `install.sh` and `uninstall.sh` therefore show their output when the writing is done, not line by line, and keep it in `/tmp/nacu-<NN>-install.log` or `/tmp/nacu-<NN>-uninstall.log` until the next reboot. After reconnecting, read that file; `install-all.sh` and `uninstall-all.sh` also leave a one-line result in `/tmp/nacu-install-all.log` or `/tmp/nacu-uninstall-all.log`.

**One change at a time.** While an install or uninstall is running, a second one refuses with `another install or uninstall is still running`: wait until the first has ended, do not reboot in the middle of it. This protection covers a dropped telnet or SSH session with a terminal; do not pipe the output of an installer back over the link.

## Uninstallation

```
sh uninstall-all.sh
```
- The dialog lists the installed features and asks which ones to remove.
- By numbers, without questions: `sh uninstall-all.sh 03`. One feature on its own: `sh 03_True_Fullscreen/uninstall.sh`.
- After the reboot you can check that a feature left nothing behind: `sh 07_Debloating/check-clean.sh` (read-only; every feature has its own). It ends with exit code 0 when nothing is left and 1 when there are `LEFT` lines.
- A factory file that is back to its factory content gets its factory time back too.
- When the last feature is removed, the shared part (`nac-unchained.service`) goes with it.
- Backup copies of factory files in `/opt/nac-unchained/backup` are kept on purpose.

## Where things live on the NAC

```
/opt/nac-unchained/
├── boot-apply.sh        ← applies the installed features at every boot
├── preload-sync.sh      ← the shared LD_PRELOAD list for factory services
├── backup/<feature>/    ← factory files as the feature first found them
└── features/<feature>/  ← the feature's files and its config
/etc/systemd/system/nac-unchained.service
```

**To switch a feature off without removing it,** create a file named `DISABLED` in its folder under `/opt/nac-unchained/features/`. Delete the file to switch it back on.

## What's new

- **Not released yet**
  - **All features:** a dropped connection no longer cuts an install or uninstall in the middle, and two of them cannot run at once.
  - **All features:** after removal the restored factory files also have their factory time.
  - **02, 04, 05, 06, 07, 08:** `check-clean.sh` ends with exit code 1 when something is left.
  - **02, 06, 08, 09:** a feature that is not installed no longer says "run install.sh again".
  - **Boot hook:** reports a failure by its exit code and keeps the newer half of a grown log instead of emptying it.
- **v1.5**
  - **02:** fixed phone calls and Siri in wireless CarPlay.
  - **06:** maneuvers from CarPlay on the cluster's own navigation widget (iPhone on a cable; Apple Maps and Google Maps, but not Waze: it does not give them to the car).
  - **06:** the map comes back by itself if its decoder stops, no need to reconnect the phone.
  - **06:** the map is there after a cold start with the phone left plugged in.
  - **06:** reduced the delay of the CarPlay map.
  - **03:** if something cannot be applied, Android Auto stays completely stock, with no shifted picture.
  - **All features:** safer installation and removal. A full disk no longer leaves half-written files, and a failure is always reported.
  - **All features:** a `config` edited on Windows now works.
  - **01, 03:** added `check-clean.sh`, so now every feature has one.
- **v1.4**
  - Added support for firmware 44.06.44.22. Installer will autodetect FW version and ask for confirmation in dialogue.
- **v1.3**
  - **06:** fixed personal and popup minimaps.
- **v1.2**
  - **02:** fixed music sound in wireless CarPlay.
  - **06:** frame-rate limits for both screens in CarPlay.
  - **09:** fixed invisible icons.
- **v1.1**
  - **02:** added firewall rules for wireless CarPlay.
- **v1.0**
  - Initial release.

## KNOWN ISSUES

- **02:** CarPlay is *very* laggy and occasionally reboots Wifi chip. Even AA may crash the Wifi, but very seldom in comparison (some progress achieved!).
- **06:** CarPlay still needs some love (hate it) — really laggy stuff (some progress achieved!).
- **06:** No wireless AA/CP dongles for you (so far)! But some seem to work with AA normally.
- **08:** does not show full screen for CityPark.

## Important

- **LF line endings only.** Scripts, udev rules and systemd units must have LF line endings. `.gitattributes` turns off line-ending conversion in Git. The installers also strip CR on the NAC.
- **Use at your own risk.** The features were tested on a bench and in a car with firmware 44.07.33.32. There is no warranty (see the licence).
- **Do not mix features from different authors!** E.g. if you want to install a fullscreen feature from one author and the cluster map from here — don't. There is no way to predict how they will work together.

## Licence

[PolyForm Noncommercial 1.0.0](LICENSE): noncommercial use only — personal needs, study, hobby.

**Commercial use is prohibited.** This includes:
- selling;
- installing for payment;
- use in paid products or services.

Some files in `payload` (QML, theme images) are modified copies of the NAC's factory files. Rights to the factory material belong to their owners and are not covered by this licence.

## Support the project

If you like the project and want to buy me a beer, please don't be shy. I love beer!

| Network | Coins | Address |
|---|---|---|
| Tron (TRC-20) | USDT, TRX | `TP7sgJegDReKGSPYKF72ztiVpGvZEUXRNj` |
| BNB Smart Chain (BEP-20) | USDT, BNB | `0x23eb89728fdB3bf8B80C66c402F3ad97aBa181Bf` |
| TON | USDT, TON | `UQA0nUHArw2a_rL9Xt3Bhojz2Ih6jcrA6AlpqiLpF97X9Ruh` |

**Choose one network and send only via that network.** Funds sent via a different network will be lost (but you already know that, don't you).
