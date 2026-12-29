# 15 All Themes

Which themes the menu of the NAC offers is coded in the car, most cars have 1 to 3 of the 8. With this feature the menu shows all 8. Only for firmware 44.06.44.22. It needs feature 09 (themes 7 and 8 come from there) and changes nothing in it.

- **How:** at every start, before the interface, copies of two libraries (`libHMIMasterLib`, `libSettingsAppLogic`) with a few changed instructions are laid over the stock ones for that boot. No file of the firmware is written, the coding of the car is not touched.
- **The cluster:** a theme the instrument cluster does not have shows on the NAC only, the cluster gets its first one.
- **Safety:** it works only on a boot where 09 has put its themes in place. When the interface does not come up 3 times in a row, 09 switches itself off, and this feature does nothing then.
- **The switch:** `ALL_THEMES=0` in `/opt/nac-unchained/features/15-all-themes/config`, then `sh feature-apply.sh` there and a reboot.
- Updating 09 does not take the themes away.
- Its log: `/tmp/nacu15-themes.log`.
- The same changes worked in a car inside our former version of 09. As a feature of its own it has been tested on the PC only.
