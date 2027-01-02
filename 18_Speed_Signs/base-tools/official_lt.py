#!/usr/bin/env python3
"""official_lt.py DIR: the open lists of the Lithuanian road service (gis.ktvis.lt) -> DIR/official.csv, DIR/offcams.csv for mkbase.
With --keep the answers already in DIR are used. Names of people in the lists are neither asked for nor kept."""
import json, os, sys, time, urllib.request
B = "https://gis.ktvis.lt/arcgis/rest/services/PUB/"
def get(path, q):
    with urllib.request.urlopen(B + path + "/query?where=1%3D1&outSR=4326&returnGeometry=true&f=json&" + q, timeout=60) as r: return json.load(r)
def main(d, keep):
    n = os.path.join(d, "r%d.json"); R = []; i = 0
    while True:
        if not (keep and os.path.exists(n % i)):
            a = get("PUB_KELIO_PARAMETRAI/MapServer/37", "outFields=kelionr,keliokryptis,greitisvasara,greitisziema,galiojimopabaiga&orderByFields=objectid&resultOffset=%d&resultRecordCount=2000&geometryPrecision=5&maxAllowableOffset=0.00003" % (i * 2000))
            if "features" not in a: raise SystemExit("!! no answer: " + str(a)[:200])
            json.dump(a, open(n % i, "w", encoding="utf-8")); time.sleep(.5)
        f = json.load(open(n % i, encoding="utf-8"))["features"]; R += f; i += 1
        if len(f) < 2000: break
    if len(R) < 15000: raise SystemExit("!! only %d sections - not taken" % len(R))
    now = time.time() * 1000; k = {"pirmyn": 1, "atgal": 2, "abiem": 3}; c = 0
    with open(os.path.join(d, "official.csv"), "w", newline="\n") as o:
        for f in R:
            a = f["attributes"]; e = a.get("galiojimopabaiga")
            if (e and e < now) or not a["greitisvasara"] or a["keliokryptis"] not in k: continue
            for p in (f.get("geometry") or {}).get("paths", []):
                if len(p) > 1: c += 1; o.write("%s;%d;%d;%d;%s\n" % (a["kelionr"].strip(), k[a["keliokryptis"]], a["greitisvasara"], a["greitisziema"] or 0, "".join("%d %d," % (round(y * 1e7), round(x * 1e7)) for x, y in p)))
    q = {}
    for l in (12, 13):       # speed cameras, average speed sections. 18 are cameras of the police for other things: never taken
        g = os.path.join(d, "its%d.json" % l)
        if not (keep and os.path.exists(g)): json.dump(get("PUB_ITS/MapServer/%d" % l, "outFields=objectid,galiojimopabaiga&geometryPrecision=6"), open(g, "w", encoding="utf-8")); time.sleep(.5)
        q[l] = [f for f in json.load(open(g, encoding="utf-8"))["features"] if not (f["attributes"].get("galiojimopabaiga") or now + 1) < now]
    with open(os.path.join(d, "offcams.csv"), "w", newline="\n") as o:
        for f in q[12]: o.write("%.6f;%.6f;0;1\n" % (f["geometry"]["y"], f["geometry"]["x"]))
        for f in q[13]:
            p = f["geometry"]["paths"]
            for x, y in (p[0][0], p[-1][-1]): o.write("%.6f;%.6f;0;2\n" % (y, x))
    print("sections of limits %d, cameras %d, average speed sections %d" % (c, len(q[12]), len(q[13])))
main(sys.argv[1], "--keep" in sys.argv)
