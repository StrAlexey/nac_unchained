#!/bin/sh
# NAC UNCHAINED, an addition of our own - 16_Bluetooth_First: is anything of it left on this NAC? 0 = nothing
R=${NACU_ROOT:-}; bad=0
for f in "$R/opt/nac-unchained/features/16-bluetooth-first" "$R"/etc/systemd/system/nacu16-*.service "$R"/etc/systemd/system/*.target.wants/nacu16-*.service; do
    if [ -e "$f" ] || [ -L "$f" ]; then echo "left: $f"; bad=1; fi; done
f=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications/UIFramework/UIFwkApplications/HMIInternalApplication/qml/StatusBar/LWHDScreenUILogicZ5.qml
if grep -qF "NACU 16-bluetooth-first" "$f" 2>/dev/null; then echo "left: our block in $f"; bad=1; fi
if grep -q "^EXTRA=.*nacu16" "$R/opt/nac-unchained/features/06-aa-cluster-map/config" 2>/dev/null; then echo "left: our word in the settings of 06"; bad=1; fi
if grep -qs "nacu16" "$R"/etc/systemd/system/*.service.d/zz-nacu-preload.conf; then echo "left: our library in the list of a service"; bad=1; fi
[ "$bad" = 0 ] && echo "16_Bluetooth_First: nothing left"
exit $bad
