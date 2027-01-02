# 14 Far Map

The iPhone's map on the instrument cluster of a Peugeot 508 or a DS 7, seen from farther away: more of the road, and the car marker in the middle with every navigator, with a route and without. For firmware 44.06.44.22 and 44.07.33.32. It needs feature 06 (from release 2.0 on) and changes no program of it.

- **How:** 06 asks the iPhone for a bigger picture (1280x592) whose free strip is in the middle, so the navigators put the marker there. The small program `nacu14-view` cuts it, makes it smaller and hands it to the map program of 06. The picture of Android Auto goes through unchanged.
- **What it changes:** six lines (`CARPLAY_PICTURE`, `CARPLAY_CROP_...`) and one word in `EXTRA` in the settings of 06. The lines of before are kept and come back with the switch or the removal.
- **The switch:** `MAP=0` in `/opt/nac-unchained/features/14-far-map/config`, then `sh feature-apply.sh` there and a reboot. `MAP=1` puts it on again.
- **Fine tuning:** the file `numbers` there, read again within 2 seconds, no restart. A bigger row of `app` = the marker higher on the cluster.
- **The marker of Yandex Navigator** stands too low, because this app looks at the free part of the picture only when it changes. The small library `libnacu14area.so` in the CarPlay service gives the iPhone a few more view areas for the cluster and changes to one of them and back: three times at the start, then every 10 seconds by two rows, which is not seen. It never looks at the picture or asks which navigator runs. `MARKER=1` in `config` switches it on, `MARKER=0` off (the first time a reboot is needed, later the next connection of the iPhone is enough); `MARKER_STEP=2` to `5` = always a bigger change. Its log: `/tmp/nacu14-area.log`. After three sessions in a row that end soon after its command it stays quiet until the next start. Works on the cable and over the hotspot; through a wireless dongle only when the dongle hands the command `updateViewArea` on. For firmware 44.06.44.22; on another one the library does nothing.
- **Two cars:** `CAR=auto` takes the numbers of the DS 7 when 06 has read its map sizes from the NAC (window and popup 344x343, full 800x480), otherwise those of the 508. `CAR=508` or `CAR=ds7` is always that one. Another car puts its own `numbers` in.
- On the DS 7 the full map shows all 480 rows, so 976 columns are the most that fits into the picture of 592 rows, and the marker cannot stand higher there.
- When 06 is updated, this feature stays. When another car is chosen in 06, run `sh feature-apply.sh` of 14 once more, or restart the NAC twice.
- `CARPLAY_PICTURE` and `CARPLAY_CROP_...` cannot be set by hand while it is on.
- Its log: `/tmp/nacu14-view.log`.
- The 508 has shown the far map in the car. The part for Yandex Navigator has been tested on the PC only. The numbers of the DS 7 are calculated and tested on the PC only.
