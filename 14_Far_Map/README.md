# 14 Far Map

The iPhone's map on the instrument cluster of a Peugeot 508, seen from farther away: more of the road, and the car marker in the middle with every navigator, with a route and without. Only for firmware 44.06.44.22. It needs feature 06 (from release 2.0 on) and changes no program of it.

- **How:** 06 asks the iPhone for a bigger picture (1280x592) whose free strip is in the middle, so the navigators put the marker there. The small program `nacu14-view` cuts it, makes it smaller and hands it to the map program of 06. The picture of Android Auto goes through unchanged.
- **What it changes:** six lines (`CARPLAY_PICTURE`, `CARPLAY_CROP_...`) and one word in `EXTRA` in the settings of 06. The lines of before are kept and come back with the switch or the removal.
- **The switch:** `MAP=0` in `/opt/nac-unchained/features/14-far-map/config`, then `sh feature-apply.sh` there and a reboot. `MAP=1` puts it on again.
- **Fine tuning:** the file `numbers` there, read again within 2 seconds, no restart. A bigger row of `app` = the marker higher on the cluster.
- When 06 is updated, this feature stays. When another car is chosen in 06, run `sh feature-apply.sh` of 14 once more, or restart the NAC twice.
- `CARPLAY_PICTURE` and `CARPLAY_CROP_...` cannot be set by hand while it is on.
- Its log: `/tmp/nacu14-view.log`.
- Tested on the PC. The car has not shown this version yet.
