# 13 Temperature And Date

A small square in the empty place of CarPlay's side bar: the outside temperature and the date, in the language of the NAC. Only for firmware 44.06.44.22. It needs feature 03, which hides the side panels.

- **The switch:** `SHOW=1` shows it, `SHOW=0` hides it, in `/opt/nac-unchained/features/13-status-chip/config`, or `sh feature-apply.sh on` and `off` there. It acts within seconds, no reboot.
- The first time it shows after a reboot. One marked block in the file of the left side panel; the undo is byte for byte.
- The temperature is the one the NAC writes in its own panel. When the car gives none, only the date is shown.
- Tested on the PC and the bench, not yet in a car.
