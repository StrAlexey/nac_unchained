#!/bin/sh
# NAC UNCHAINED, an addition of our own - 13_Status_Chip: is anything of it left on this NAC? 0 = nothing
R=${NACU_ROOT:-}; bad=0
for f in "$R/opt/nac-unchained/features/13-status-chip" "$R"/etc/systemd/system/nacu13-*.service "$R"/etc/systemd/system/*.target.wants/nacu13-*.service; do
    if [ -e "$f" ] || [ -L "$f" ]; then echo "left: $f"; bad=1; fi; done
f=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications/UIFramework/UIFwkApplications/HMIInternalApplication/qml/StatusBar/LWHDScreenUILogicZ5.qml
if grep -qF "NACU 13-status-chip" "$f" 2>/dev/null; then echo "left: our block in $f"; bad=1; fi
if grep -q "^EXTRA=.*nacu13" "$R/opt/nac-unchained/features/06-aa-cluster-map/config" 2>/dev/null; then echo "left: our word in the settings of 06"; bad=1; fi
if grep -qs "nacu13" "$R"/etc/systemd/system/*.service.d/zz-nacu-preload.conf; then echo "left: our library in the list of a service"; bad=1; fi
[ "$bad" = 0 ] && echo "13_Status_Chip: nothing left"
exit $bad
