# 11 Auto Return

You leave CarPlay for the climate, the radio, the media player, the apps or the menu of the NAC. When nothing is touched for `SECONDS_IDLE` seconds (10), CarPlay comes back by itself. Only for firmware 44.06.44.22.

- One try for each time you leave. Every touch starts the count again.
- It never acts during a call, the rear camera, voice control, a window on top, in the settings or in the NAC's own navigation.
- It works at once, no reboot. No file of the firmware is changed: one program, one unit.
- Settings: `/opt/nac-unchained/features/11-auto-return/config`. Its log: `/tmp/nacu11-return.log`.
- Tested on the PC and the bench, not yet in a car.
