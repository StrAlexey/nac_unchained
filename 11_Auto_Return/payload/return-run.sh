#!/bin/sh
# started by nacu11-return.service: the program with the settings of ./config
D=/opt/nac-unchained/features/11-auto-return
SECONDS_IDLE=10; SCREENS="climate radio media menu apps"
v=$(sed -n 's/^SECONDS_IDLE=\([0-9][0-9]*\)[[:space:]]*$/\1/p' $D/config | tail -n 1); [ -n "$v" ] && SECONDS_IDLE=$v
v=$(sed -n 's/^SCREENS="\([a-z ]*\)"[[:space:]]*$/\1/p' $D/config | tail -n 1); [ -n "$v" ] && SCREENS=$v
until [ -S /run/dbus/system_bus_socket ] || [ -S /var/run/dbus/system_bus_socket ]; do sleep 2; done
export DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket}
exec $D/nacu11-return "$SECONDS_IDLE" "$SCREENS"
