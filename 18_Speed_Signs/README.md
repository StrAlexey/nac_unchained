# 18 Speed Signs

The speed limit of the road and the camera ahead, drawn on the iPhone's map on the instrument cluster. It works the same with every navigator, because nothing comes from the navigator: the limit is looked up in a base of roads that lies on the NAC, by the NAC's own position. For firmware 44.06.44.22 and 44.07.33.32. It needs feature 06 (from release 2.0 on) and works together with 14.

- **Where:** lower left on the map. The camera stands above the sign, with the distance and a bar that gets shorter. A line under the camera picture = average speed is measured. Only on a map that comes from CarPlay: the picture of Android Auto is in the video memory, which we do not touch, so that map goes through unchanged.
- **The countries:** Lithuania, Belarus and Poland. Elsewhere there is no sign.
- **Not sure = no sign.** Where no limit is known, where two roads with different limits run side by side, or without a position for 6 seconds, nothing is shown. In the first hundred metres of a slip road the sign of the main road may still stand there.
- **It is a help, not the law.** The base is as old as its date, road works and changing signs are not in it. The signs beside the road count. In some countries a camera warning is not allowed while driving: `CAMERAS=0`.
- **The switch:** `SHOW=0` in `/opt/nac-unchained/features/18-speed-signs/config` takes the signs away within two seconds, `SHOW=1` brings them back; the map itself goes on. A file `DISABLED` there, or the removal, takes the feature out of the way altogether: the map goes on without signs until the next reboot, from then on 06 takes its picture directly. `CAMERAS=0` leaves the limit only. `SIZE`, `LEFT` and `BOTTOM` move it, `METRES=en` writes m instead of м. All of these are read while it runs.
- **What it changes:** one word in `EXTRA` in the settings of 06 and one service of its own. No file of the firmware, no program of 06 or 14. It only reads from the NAC: two questions a second to the positioning service, and only while a map of an iPhone is there.
- **Room:** the base takes 21 MB. The installer looks first and refuses when less than 20 MB would stay free.
- **The log:** `/tmp/nacu18-signs.log`, with road numbers and limits, without positions.
- **The base:** `signs.base`, its sources and date are in `payload/base.txt`. A new one is made with `base-tools` (`osmroads.c` takes the roads out of a map of OpenStreetMap, `mkbase.c` makes the base) and comes with a new installation. Every road of these maps is in it, also those without a known limit.
- Tested on a PC only, in no car yet.

Map data © OpenStreetMap contributors, under the Open Database License (openstreetmap.org/copyright). The figures are drawn with DejaVu Sans Bold.
