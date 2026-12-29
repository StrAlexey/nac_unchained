# 15 All themes: the two libraries, read by apply.sh and feature-apply.sh (nothing runs here)
# Which themes the menu offers is coded in the car. In COPIES of two libraries of firmware 44.06.44.22 a few instructions differ:
#   libHMIMasterLib: 0x4f4d8 and 0x4f650, the list of themes is made without leaving any out
#   libSettingsAppLogic: 0x13e08 the entry shows whatever the cluster has; 0x129dc, 0x12a74, 0x12f50 a theme the cluster has not
#   is set in the NAC all the same, the cluster gets the first one it has; 0x126ac it is not replaced at the start
R=${NACU_ROOT:-}; T=${NACU_TMP:-/tmp}; D=$R/opt/nac-unchained/features/15-all-themes; D9=$R/opt/nac-unchained/features/09-themes-menus
M=$R/usr/lib/ovip/UIFramework/HMIMasterLib/libHMIMasterLib.so.1.0.0; MC=$D/all/libHMIMasterLib.so.1.0.0
S=$R/usr/lib/ovip/Settings/SettingsAppLogicLib/libSettingsAppLogic.so.1.0.0; SC=$D/all/libSettingsAppLogic.so.1.0.0
M0=6de83ddf1db51f54ac3b8717e4b37ff3; M1=b22e3bb5fd1cf5268fbd3daa9cc2f37c
S0=7fdd273b9b3b5311e8d92f0ff458e404; S1=e14995be2f9202fa33ec2b90ec50e137
md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }
copies() { [ "$(md5 "$MC")" = $M1 ] && [ "$(md5 "$SC")" = $S1 ]; }          # both copies are whole
stock() { [ "$(md5 "$M")" = $M0 ] && [ "$(md5 "$S")" = $S0 ]; }            # both libraries are the ones of the firmware
there() { [ "$(md5 "$M")" = $M1 ] && [ "$(md5 "$S")" = $S1 ]; }            # both copies lie over them now
known() { for k_ in "$M $M0 $M1" "$S $S0 $S1"; do set -- $k_; k_=$(md5 "$1"); [ "$k_" = "$2" ] || [ "$k_" = "$3" ] || return 1; done; }
themes() { grep -q libUniversePlugin_Pixel "$R/proc/mounts" 2>/dev/null; }  # 09 has laid its themes over on this boot
switch() { A=1; v=$(sed -n 's/^ALL_THEMES=\([01]\)[[:space:]]*$/\1/p' "$D/config" 2>/dev/null | tail -n 1); [ -n "$v" ] && A=$v; [ -e "$D/DISABLED" ] && A=0; [ "$A" = 1 ]; }
