# NAC UNCHAINED

A set of add-ons ("features") for the **NAC Wave 4** head unit (HW19 and HW21). It will probably be extended to Wave2 and/or other variants.

The features are installed on the NAC's working file system and survive reboots. Each one installs and uninstalls on its own: any combination, in any order. Factory files are never replaced as a whole. A feature changes only its own line, block or a few bytes, and restores exactly those on removal.

## What this fork adds

This is a fork of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained): its release 2.2 as it is, plus six features for firmware 44.06.44.22: **11** (CarPlay comes back by itself), **13** (temperature and date beside CarPlay), **14** (the map on the cluster of a 508 from farther away), **15** (all 8 themes in the menu), **16** (CarPlay over the hotspot waits for Bluetooth), **18** (speed limit and cameras on the CarPlay map of the cluster, for Lithuania, Belarus and Poland). More: [FORK_CHANGES.md](FORK_CHANGES.md).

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

You do not have to uninstall anything first, and your settings are kept. If you already have 06, just press Enter when it asks which base fits the car: any other answer replaces your settings, and the numbers 1 and 2 mean other cars than in v1.6.

**Going back to an older release?** First remove the features with the `uninstall-all.sh` of the release that is installed now. An older one does not know the newer parts and would leave them on the NAC. Removing a feature also deletes its `config`: copy it first if you want to keep your settings.

## What's new

- **v2.2**
  - **08, a new camera screen:**
    - **IVI-style camera view.** The buttons of the views are on the left now, one touch for each view. There is no bar at the bottom any more: the picture is as high as the screen, and the panel on the right, with the car and the sensors, is bigger. **You get this screen when you update, too.** To have the bar back, set `MENU=bottom` in the `config` of 08 and reboot.
    - **Cars with two cameras, front and rear (VP2), are supported now.** 08 finds out by itself which car it is. The picture of two cameras comes ready from a box outside the NAC, so 08 can only stretch it: everything looks 1.3 times wider, and you do not see more than before. `TWO_CAMERAS=0` leaves the factory screen.
    - **More contrast, stronger colours:** new setting `CONTRAST`, from 0 to 100. The default is `100`, and `0` is the picture as it was before.
    - **The camera comes on about twice as fast:** in about half a second on the bench, and the buttons almost together with the picture. In the first minute after the NAC starts it still takes longer.
    - The first picture after a start is in its place. Before, it was shifted to the right.
    - The screens of the automatic parking use the whole width too. Before, the camera picture was squeezed there. Checked only on a PC so far.
    - A camera view that 08 does not know (on some 208 and 508) now fills its place. Before, it was small, with black sides.
    - The menu of the views that hung too high is gone, the new screen does not need it.
    - `VIEW=stretched`: the view of the factory screen, only stretched, instead of the wider one.
    - The pictures of the new screen and all settings: [README of 08](08_Rear_Camera_Tweaks/README.md).
  - **06:** the map in the pop-up window is there from the start of the NAC. Before, it stayed black until you opened "Navigation" on the cluster once.
  - **10, the "Car" key turns the camera on,** in cars with a front and a rear camera: hold the key for 2 seconds, and hold it again to turn the camera off. The car chooses which of the two you see. A short press opens the car menu as before, and in cars with one camera nothing changes. New switch `CAR_KEY`: `1` (default) or `0`, the key as from the factory.
  - Thanks to [Bonjoveh](https://github.com/Bonjoveh) for finding when the pop-up map stays black, to [leskiewiczm98](https://github.com/leskiewiczm98) and [NazzaFBcD](https://github.com/NazzaFBcD) for the videos of the camera, and to [rootedetc](https://github.com/rootedetc) for the logs.
- **v2.1**
  - **02, wireless CarPlay:**
    - **The NAC shows the song:** title, artist, album and cover on its Music screen, as with a cable. With 10 they are on the instrument cluster too ([issue 88](https://github.com/Omelnyk55/nac_unchained/issues/88)). Two new switches, both on by default: `CP_TRACK` and `CP_TRACK_COVER`. More: [Settings of 02](02_Wireless_AA_CarPlay/README.md#settings).
    - After a crash of the Wi-Fi chip, 02 stopped watching the Wi-Fi for 10 minutes, and the 10 second freezes were back ([issue 97](https://github.com/Omelnyk55/nac_unchained/issues/97)). Fixed.
    - 02 no longer cuts off a write to the Wi-Fi chip that is only slow. That could crash the chip.
  - **02 and 06, maneuvers in wireless CarPlay:** the instrument cluster shows them without a cable too. Apple Maps always, Google Maps not always at the start of a route, Waze never: it is the same with a cable. Install both 02 and 06 from this release.
  - **06:** `feature-apply.sh --status` now also tells whether CarPlay maneuvers come without a cable, and if not, why.
  - **10, the "Navi" key opens the phone:** while Android Auto or CarPlay is running, a short press opens it as you left it. Hold the key for 2 seconds to open the built-in navigation. Without a phone the key works as before. New switch `NAVI_KEY`: `2` (default) is the phone as you left it, `1` its map, `0` the key as from the factory. More: [The "Navi" key](10_Misc_Stuff/README.md#the-navi-key).
  - **Installing and removing:** on some NACs, `y` to "Reboot the NAC now?" only gave `Failed to connect to dbus`, and the NAC did not reboot ([issue 82](https://github.com/Omelnyk55/nac_unchained/issues/82), [issue 96](https://github.com/Omelnyk55/nac_unchained/issues/96)). Fixed.
  - Thanks to [StrAlexey](https://github.com/StrAlexey) for the way to get the song and the cover in wireless CarPlay, and for the logs of the Wi-Fi crashes.
- **v2.0**
  - **06, the phone's map on the cluster:**
    - **The CarPlay map is drawn about three times faster.** The picture is the same, the NAC's processor has less to do.
    - **The maps fit the cluster of each car.** The installer reads their sizes from the NAC. Before, on cars other than the 3008, the small maps had a dark strip or a cut-off car marker ([issue 81](https://github.com/Omelnyk55/nac_unchained/issues/81), [issue 33](https://github.com/Omelnyk55/nac_unchained/issues/33)).
    - **Ready-made settings for six cars:** 3008 and 5008 before and after the 2020 facelift, 508, C5 Aircross, 2008 and Corsa F. The installer shows the list. **The numbers 1 and 2 mean other settings than in v1.6:** press Enter to keep yours. More: [Settings for your car](06_AA_Proxy_Cluster_Map/README.md#settings-for-your-car).
    - **New settings, the same for all three maps, for Android Auto and for CarPlay:** `PICTURE` for the margins, `CROP_…` for the part of the map, `SIZE_…` for its place on the cluster. Your old `config` goes on working. Every line with examples: [How the maps are set](06_AA_Proxy_Cluster_Map/README.md#how-the-maps-are-set).
    - **A second cut while there is a route** (`CROP_FULL_ROUTE`, `CROP_WINDOW_ROUTE`): for added fine-tuning of your cluster map.
    - A change of the CarPlay margins (`CARPLAY_PICTURE`) needs no reboot any more: run `feature-apply.sh` and connect the iPhone again.
    - CarPlay maneuvers, the track title and the cover no longer freeze during a phone call (iPhone on a cable, [issue 66](https://github.com/Omelnyk55/nac_unchained/issues/66)).
  - **02, wireless Android Auto and CarPlay:**
    - **Freezes of the NAC's Wi-Fi should no longer end the session.** The Wi-Fi sometimes stood still for 10 seconds, and most sessions had ended by then. Now such a freeze ends after about 0.1 seconds.
    - Now and then the first phone call ended a CarPlay session. Fixed.
    - After a drop, the next CarPlay session sometimes ended after about 10 seconds ([issue 76](https://github.com/Omelnyk55/nac_unchained/issues/76)). Fixed. If you set `BT_OFF=0` because of this, set it back to `1`.
  - **03, full screen:** four new switches for special cases, all off by default. How to use them: [Settings of 03](03_True_Fullscreen/README.md#settings).
    - `AA_LOW_RES=1`: for phones that lag in full-screen Android Auto ([issue 27](https://github.com/Omelnyk55/nac_unchained/issues/27)).
    - `CARPLAY_LOW_RES=1`: the same for iPhones that lag in CarPlay.
    - `CARPLAY_WIDTH=1912`: for screens that show CarPlay 8 pixels too far to the right ([issue 12](https://github.com/Omelnyk55/nac_unchained/issues/12)).
    - `CARPLAY_BWB_OFF=1`: for purple or green blocks over the map in CarPlay ([issue 21](https://github.com/Omelnyk55/nac_unchained/issues/21)). It may help, this is not proven yet.
  - **03 and 06:** a line in the `config` that cannot be used is now named, and the rest of your settings still works. Before, one missing quote stopped everything: in 06 the map was gone, in 03 no change took effect.
  - **08:** cars with two cameras, front and rear (VP2), are recognised now. The installer refuses there and changes nothing. Before, half of 08 still switched on: a small picture, no side panels, and on one car the whole screen froze in reverse ([issue 73](https://github.com/Omelnyk55/nac_unchained/issues/73)). If an older 08 is on such a car, remove it: `sh /var/temp/NAC_UNCHAINED/08_Rear_Camera_Tweaks/uninstall.sh`, then `reboot`. Nothing changes on cars with one camera.
  - **10:** music album covers no longer pile up in the NAC's memory until the next reboot (`COVER_NO_LEAK`, on by default).
  - Thanks for finding the causes and trying fixes in their own cars: [PierreBebawy](https://github.com/PierreBebawy), [Legioner23](https://github.com/Legioner23) and [romainmrnt](https://github.com/romainmrnt). And to the owners who shared the settings and photos of their cars: issues [22](https://github.com/Omelnyk55/nac_unchained/issues/22), [67](https://github.com/Omelnyk55/nac_unchained/issues/67) and [81](https://github.com/Omelnyk55/nac_unchained/issues/81).
  - **The files of all features are packed now,** one `pack.bin` in each folder. You install and remove exactly as before: the installer unpacks them on the NAC by itself.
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
| 02 | `02_Wireless_AA_CarPlay` | Android Auto and CarPlay without a cable, over the NAC's own Wi-Fi hotspot. In CarPlay also the song with its cover, and with 06 the maneuvers |
| 03 | `03_True_Fullscreen` | Android Auto and CarPlay across the whole 1920×720 screen, no side panels |
| 04 | `04_Cluster_Nav_From_Phone` | the Android Auto map on the instrument cluster, cut from the main screen. Deprecated for now, because there is a much better alternative: 06 |
| 05 | `05_Speed_And_Touch` | twice the frame rate, instant touch for NAC interface, Android Auto at 60 frames per second, the CarPlay map can be dragged with a finger |
| 06 | `06_AA_Proxy_Cluster_Map` | First and best! AA and Carplay own navigation picture on the instrument cluster. A killer feature: the most sought-after 'Google Maps on the cluster' |
| 07 | `07_Debloating` | less CPU load: five engineering diagnostics services do not start |
| 08 | `08_Rear_Camera_Tweaks` | the rear camera on the whole wide screen: sharper, with more contrast, IVI-style screen. In a car with two cameras, front and rear (VP2), the picture is only stretched, and nobody has tried it in a car yet |
| 09 | `09_Themes_Menus` | **Peugeot ONLY!** Themes 3 and 5 swapped; new themes 7 SAPPHIRE and 8 CASHMERE (adapted from DS). To see new themes, first make sure that you telecoded all 8 ambiances! |
| 10 | `10_Misc_Stuff` | small things, each with its own switch: the "Navi" key opens Android Auto or CarPlay, in a car with a front and a rear camera the "Car" key turns the camera on (hold it for 2 seconds), CarPlay track and cover on the instrument cluster, a cover that changes with the track, Android Auto track text on old clusters, covers that no longer pile up in memory |

- **04 and 06 are alternatives:** both put a map on the instrument cluster, so they are never installed together.
- **06 asks for your car during installation:** there are [ready-made settings for six cars](06_AA_Proxy_Cluster_Map/README.md#settings-for-your-car). If yours is not in the list, press Enter.

## Requirements

- NAC Wave 4 with firmware **44.07.33.32**, **44.07.05.22**, **44.06.44.22** or **44.02.16.52**. New versions will be added in due course. On any other firmware the installers stop and change nothing.
- A root shell on the NAC. You all know how to get one, so we won't cover it here ;)
- A way to copy files to the NAC: FTP, a USB stick, etc.

## Installation

Already have an older version? Read [Updating](#updating-from-an-older-version) first.

1. Copy the **whole** project folder to the NAC as `/var/temp/NAC_UNCHAINED`. A single feature folder will not install without the `_framework` folder next to it. Over FTP use binary mode: a damaged `pack.bin` is refused. You can change the settings before installing too: `payload/config` in the folder of a feature is a plain text file.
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

## Uninstallation

```
sh uninstall-all.sh
```
- The dialog lists the installed features and asks which ones to remove.
- By numbers, without questions: `sh uninstall-all.sh 03`. One feature on its own: `sh 03_True_Fullscreen/uninstall.sh`.
- After the reboot you can check that a feature left nothing behind: `sh 07_Debloating/check-clean.sh` (read-only; every feature has its own).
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

- **02:** CarPlay can still be laggy, the NAC's Wi-Fi is 2.4 GHz only. Since v2.0 its 10 second freezes should no longer end the session (big progress achieved!), but the Wi-Fi chip can still crash now and then. Then the session ends, and the Wi-Fi usually comes back by itself in one or two minutes. Connect only the phone to the NAC's hotspot: with more devices the Wi-Fi works worse. If your session still drops, please tell me.
- **06:** No wireless AA/CP dongles for you (so far)! But some seem to work with AA normally. If CarPlay through a dongle is small or does not start, [switch the map from the iPhone off](06_AA_Proxy_Cluster_Map/README.md#12-carplay-through-a-wireless-adapter).
- **08:** May work incorrectly in 2008/208 and other vehicles with 130deg cameras. Two cameras (VP2) and the screens of CityPark were not tried in a car yet.

## Important

- **LF line endings only.** Scripts, udev rules and systemd units must have LF line endings. `.gitattributes` turns off line-ending conversion in Git. The installers also strip CR on the NAC.
- **Use at your own risk.** The features were tested on a bench and in a car with firmware 44.07.33.32. With 44.06.44.22, features 02, 03 and 05 to 09 of v1.5 run in a Peugeot 2008 ([owner's report](https://github.com/Omelnyk55/nac_unchained/issues/20)). With 44.07.05.22, v1.6 runs in a Peugeot 208 ([owner's report](https://github.com/Omelnyk55/nac_unchained/issues/71)). 44.02.16.52 was only checked on a PC, on the files of that version. The installer shows the version it found and asks before it installs. There is no warranty (see the licence).
- **Do not mix features from different authors!** E.g. if you want to install a fullscreen feature from one author and the cluster map from here — don't. There is no way to predict how they will work together.

## Licence

[PolyForm Noncommercial 1.0.0](LICENSE): noncommercial use only — personal needs, study, hobby.

**Commercial use is prohibited.** This includes:
- selling;
- installing for payment;
- use in paid products or services.

Some of the packed files (QML, theme images) are modified copies of the NAC's factory files. Rights to the factory material belong to their owners and are not covered by this licence.

## Support the project

If you like the project and want to buy me a beer, please don't be shy. I love beer!

| Network | Coins | Address |
|---|---|---|
| Tron (TRC-20) | USDT, TRX | `TP7sgJegDReKGSPYKF72ztiVpGvZEUXRNj` |
| BNB Smart Chain (BEP-20) | USDT, BNB | `0x23eb89728fdB3bf8B80C66c402F3ad97aBa181Bf` |
| TON | USDT, TON | `UQA0nUHArw2a_rL9Xt3Bhojz2Ih6jcrA6AlpqiLpF97X9Ruh` |

**Choose one network and send only via that network.** Funds sent via a different network will be lost (but you already know that, don't you).
