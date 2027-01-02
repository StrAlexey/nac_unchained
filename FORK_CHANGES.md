# What this fork adds

This fork is release **2.2** of [Omelnyk55/nac_unchained](https://github.com/Omelnyk55/nac_unchained) (commit `f8e8cee`) exactly as it is published, plus six features of its own. None of them changes a file of the release. Each one is installed, switched off and removed on its own, like any other feature. They are made for firmware **44.06.44.22**; 14 and 18 also install on 44.07.33.32.

| No. | Folder | What it does | Needs | Switch |
|---|---|---|---|---|
| 11 | [11_Auto_Return](11_Auto_Return/README.md) | CarPlay comes back by itself after 10 seconds without a touch. Without CarPlay it does nothing | – | file `DISABLED` |
| 13 | [13_Status_Chip](13_Status_Chip/README.md) | outside temperature and date in the empty place of CarPlay's side bar | 03 | `SHOW=0` |
| 14 | [14_Far_Map](14_Far_Map/README.md) | Peugeot 508 and DS 7: the iPhone's map on the cluster from farther away, the car marker in the middle. `MARKER=1` also raises the marker of Yandex Navigator, which stands too low (off by default) | 06 | `MAP=0` |
| 15 | [15_All_Themes](15_All_Themes/README.md) | all 8 themes in the menu, also those not coded in the car | 09 | `ALL_THEMES=0` |
| 16 | [16_Bluetooth_First](16_Bluetooth_First/README.md) | CarPlay over the NAC's hotspot opens once the iPhone talks over Bluetooth, so that it comes up by itself after a start | 02 | `WAIT_BT=0` |
| 18 | [18_Speed_Signs](18_Speed_Signs/README.md) | the speed limit and the camera ahead on the CarPlay map of the cluster, with every navigator. Lithuania, Belarus and Poland, out of a base made from OpenStreetMap | 06 | `SHOW=0`, `CAMERAS=0` |

`sh install-all.sh` offers them with the others; `sh 14_Far_Map/install.sh` installs one of them.

## What was here before

Until commit `8789b5a` this fork changed the features of release 2.0 themselves. Those changes are gone:

- **02:** track, cover and maneuvers in wireless CarPlay are part of the release since 2.1. The waiting for Bluetooth at the start became feature 16. The fork's own way of bringing CarPlay back after a drop is gone.
- **06:** the map from farther away became feature 14. The two older settings for a 508 are gone, use `CIROCCO-508`. Where one of them is still set, 14 keeps `CIROCCO-508` as the lines of before.
- **09:** the list of all 8 themes in the menu became feature 15.
- Installers, removers and the boot hook are those of the release.

From that older state: install 02, 06, 09 and 10 from here over it, the settings are kept, 15 for the 8 themes and 16 for CarPlay over the hotspot. A few files of the older state stay unused in the folders of 02 and 06; to have none, remove the two first.

## What was checked

On a PC, with the programs of firmware 44.06.44.22 in an emulated NAC: installing, installing again, updating from 2.1, switching off and on, removing. After removal every file is as it was. **In a car** (Peugeot 508, with release 2.1): 11, 13, 14 and 15 work. **Not in a car yet:** release 2.2, 16 with CarPlay over the hotspot, 18, and the part of 14 for Yandex Navigator.

For 18, simulated drives over the real roads in and around four cities of the three countries were compared with the limits in the base: a wrong sign showed for 0.1 to 0.3 % of the way, in the largest city for 1.2 %. On slip roads it is much more, about 6 to 16 %. That checks the program, not how fresh the map is.

Map data of 18: © OpenStreetMap contributors, Open Database License.
