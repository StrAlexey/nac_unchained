# NAC UNCHAINED

A set of add-ons ("features") for the **NAC Wave 4** head unit (HW19 and HW21). It will probably be extended to Wave2 and/or other variants.

The features are installed on the NAC's working file system and survive reboots. Each one installs and uninstalls on its own: any combination, in any order. Factory files are never replaced as a whole. A feature changes only its own line, block or a few bytes, and restores exactly those on removal.

## What this fork adds

This is a fork of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained), in step with its v1.6. It adds:

- feature **11**: the NAC's hotspot comes on by itself after every start;
- **02**: wireless CarPlay gets through more pauses of the Wi-Fi chip and comes back after a drop, belongs to one device, and shows the track and cover (44.06.44.22);
- **06** has settings for a Peugeot 508 and Waze, **09** shows all 8 themes without telecoding (44.06.44.22);
- installers that finish even if the connection drops, and do not run two at a time.

What was changed, why, and what was and was not checked: **[FORK_CHANGES.md](FORK_CHANGES.md)**.

## READ THIS FIRST

The features were tested, and are known to work, **only on a Peugeot 3008 (P84)**.

**DO NOT TRY TO INSTALL ON WAVE2** — at best, the installer will refuse; at worst, you may end up with a bricked unit. You have been warned. When Wave2 is supported, I will let you know.

- **Other vehicles were not tested.** Installation on any other car has not been checked, even on one with the same NAC Wave 4 head unit.
- **Operation on other cars is not guaranteed.** A feature may not work there at all, or may work wrongly. Installing on another car is entirely at your own risk.

## UPDATING FROM AN OLDER VERSION

**Reinstall every feature you already have, all from the new release. Do not mix features from different releases:** each release is tested only as a whole.

For example, if you add 10 from v1.6 but keep 06 from v1.5, the CarPlay maneuvers disappear from the instrument cluster.

1. Delete the old `/var/temp/NAC_UNCHAINED` folder on the NAC and copy the whole new one in its place. If you keep files of your own there, save them first.
2. Run `sh install-all.sh` as described in [Installation](#installation). Enter the numbers of **all** features marked `[installed]`, plus any new ones you want.
3. Reboot.

You do not have to uninstall anything first, and your settings are kept. If you already have 06, just press Enter when it asks about the cluster: 1 or 2 would replace your settings.

## What's new

- **This fork, on top of v1.6** (details: [FORK_CHANGES.md](FORK_CHANGES.md))
  - **11 (new):** the NAC's hotspot comes up by itself after every start; the NAC's own Wi-Fi client is switched off for it. It was number 12 in this fork for two days; the installer takes over.
  - **Dropped:** CarPlay at 60 pictures per second (11, before 13). No gain was ever measured. Installing 11 removes it from the NAC.
  - **02, wireless CarPlay:**
    - The NAC waits 18–21 seconds for a silent iPhone instead of 9–12, so a 10-second pause of the Wi-Fi chip should no longer end the session. Not tried in a car yet.
    - After a drop CarPlay is looked for again until it is back, and the service is restarted only for the phone that had the session.
    - CarPlay belongs to one device; other phones and laptops in the hotspot get the Wi-Fi only.
    - Title, artist, album and cover in the Music app and on the instrument cluster. Firmware 44.06.44.22 only.
    - The hotspot also comes back after the NAC restarted its Wi-Fi chip as a client of a home network. The log survives a restart of the NAC.
  - **06:** `base=508` and `base=508-waze` for a Peugeot 508.
  - **09:** the menu shows all 8 themes, also those not coded in the car. The instrument cluster stays on its first theme when it does not have the chosen one. Firmware 44.06.44.22 only.
  - **All features:** a dropped connection no longer cuts an install or uninstall in the middle, and two of them cannot run at once.
  - **03, 05:** after removal the restored factory library also has its factory time, in any order of removal.
  - **02, 04, 05, 06, 07, 08:** `check-clean.sh` ends with exit code 1 when something is left.
  - **02, 06, 08, 09:** a feature that is not installed no longer says "run install.sh again".
  - **Boot hook:** reports a failure by its exit code and keeps the newer half of a grown log instead of emptying it.
- **v1.6**
  - **Two more firmware versions,** 44.07.05.22 and 44.02.16.52, for all features. Checked on a PC, not yet on a live NAC.
  - **10 (new):** small improvements for the phone's music, each with its own switch:
    - CarPlay: title, artist, album and cover on the instrument cluster (iPhone on a cable).
    - The cover changes with the track, on the Music screen too. Before, the first one stayed.
    - Android Auto: title, artist and album on old (pre-facelift) clusters, which showed only the cover. Every cluster then names the source "USB"; `AA_TRACK_TEXT=0` gives "Android Auto" back.
  - **05:** the CarPlay map can be dragged with a finger.
  - **06:** CarPlay maneuvers keep working together with the covers of 10.
  - **09:** with themes 3, 5, 7 and 8 the climate, audio and CarPlay screens no longer stay in the factory colours after some starts.
  - Thanks for the ideas and the first patches: [iharkh](https://github.com/iharkh) ([PR 10](https://github.com/Omelnyk55/nac_unchained/pull/10)) and [Legioner23](https://github.com/Legioner23) ([PR 58](https://github.com/Omelnyk55/nac_unchained/pull/58)).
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

## Features

| No. | Folder | What it does |
|---|---|---|
| 01 | `01_AA_AutoStart` | Android Auto starts by itself when the phone is plugged in, like CarPlay |
| 02 | `02_Wireless_AA_CarPlay` | Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot; the CarPlay track and cover also in the Music app and on the cluster (44.06.44.22) |
| 03 | `03_True_Fullscreen` | Android Auto and CarPlay across the whole 1920×720 screen, no side panels |
| 04 | `04_Cluster_Nav_From_Phone` | the Android Auto map on the instrument cluster, cut from the main screen. Deprecated for now, because there is a much better alternative: 06 |
| 05 | `05_Speed_And_Touch` | twice the frame rate, instant touch, Android Auto at 60 frames per second, the CarPlay map can be dragged with a finger |
| 06 | `06_AA_Proxy_Cluster_Map` | AA and Carplay own navigation picture on the instrument cluster. A killer feature: the most sought-after 'Google Maps on the cluster' |
| 07 | `07_Debloating` | less CPU load: five engineering diagnostics services do not start |
| 08 | `08_Rear_Camera_Tweaks` | the rear camera on the whole wide screen, sharper, 25 frames per second. Only for VP1 so far (rear camera only!) |
| 09 | `09_Themes_Menus` | **Peugeot ONLY!** Themes 3 and 5 swapped; new themes 7 SAPPHIRE and 8 CASHMERE (adapted from DS). With firmware 44.06.44.22 the menu shows all 8 themes; with the others, first make sure that you telecoded all 8 ambiances! |
| 10 | `10_Misc_Stuff` | small things, each with its own switch: CarPlay track and cover on the instrument cluster, a cover that changes with the track, Android Auto track text on old clusters |
| 11 | `11_Hotspot_AutoStart` | the NAC's own Wi-Fi hotspot comes on by itself after every start |

- **04 and 06 are alternatives:** both put a map on the instrument cluster, so they are never installed together.
- **06 asks for the cluster type during installation:** CIROCCO or Visteon.
- **11 is made for 02,** but works without it. The NAC cannot be a hotspot and a client of a home network at once, so 11 switches the client off: the NAC no longer joins your home network by itself. `HOTSPOT_CLIENT=0` in its `config` leaves the client on, and then the hotspot stays off. A hotspot you switch off in the menu stays off until the next start.

## Requirements

- NAC Wave 4 with firmware **44.07.33.32**, **44.07.05.22**, **44.06.44.22** or **44.02.16.52**. New versions will be added in due course.
- A root shell on the NAC. You all know how to get one, so we won't cover it here ;)
- A way to copy files to the NAC: FTP, a USB stick, etc.

## Installation

Already have an older version? Read [Updating](#updating-from-an-older-version) first.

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

## KNOWN ISSUES

- **02:** CarPlay is *very* laggy and occasionally reboots Wifi chip. Even AA may crash the Wifi, but very seldom in comparison (some progress achieved!).
- **06:** CarPlay still needs some love (hate it) — really laggy stuff (some progress achieved!).
- **06:** No wireless AA/CP dongles for you (so far)! But some seem to work with AA normally.
- **08:** does not show full screen for CityPark.

## Important

- **LF line endings only.** Scripts, udev rules and systemd units must have LF line endings. `.gitattributes` turns off line-ending conversion in Git. The installers also strip CR on the NAC.
- **Use at your own risk.** The features were tested on a bench and in a car with firmware 44.07.33.32. With 44.06.44.22, features 02, 03 and 05 to 09 of v1.5 run in a Peugeot 2008 ([owner's report](https://github.com/Omelnyk55/nac_unchained/issues/20)). 44.07.05.22 and 44.02.16.52 were only checked on a PC, on the files of those versions. The installer shows the version it found and asks before it installs. There is no warranty (see the licence).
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
