#!/bin/sh
# started by nacu18-signs.service: takes the picture of feature 14 when 14 is on, otherwise the one of 06, and gives it on with the signs
D=$(cd "$(dirname "$0")" && pwd); T=${NACU_TMP:-/tmp}; A=$T/nacu06-cluster-frame
grep -q '^EXTRA=.*--frame-file /tmp/nacu14-frame' "$D/../06-aa-cluster-map/config" 2>/dev/null && A=$T/nacu14-frame
exec "$D/nacu18-signs" "$D/signs.base" "$D/config" "$A" "$A" "$T/nacu18-frame" "$T/nacu06-clustermap.log" "$T/nacu18-signs.log"
