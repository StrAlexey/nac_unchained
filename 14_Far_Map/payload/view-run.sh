#!/bin/sh
# started by nacu14-view.service: takes the phone's cluster picture of feature 06, gives it on under a name of our own.
# A picture bigger than 800x480 is cut and made smaller, any other one (Android Auto too) goes through untouched.
D=$(cd "$(dirname "$0")" && pwd); T=${NACU_TMP:-/tmp}
exec "$D/nacu14-view" "$T/nacu06-cluster-frame" "$T/nacu14-frame" "$T/nacu06-turns" "$T/nacu02-nav" "$T/nacu14-view.log" "$D/numbers" "$T/nacu06-clustermap.log"
