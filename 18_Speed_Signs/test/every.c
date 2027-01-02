/* every BASE ROADS...: each road of the source must be in the base: at the middle of its longest piece, in both directions, with its limits, summer and winter */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/match.h"
int main(int c, char **v) { static char l[800000]; static CAND k[400]; FILE *f = fopen(v[1], "rb"); fseek(f, 0, 2); long z = ftell(f); rewind(f); uint8_t *bf = malloc(z); if (fread(bf, 1, z, f) != (size_t)z) return 1; fclose(f); BASE b; if (!base_ok(bf, z, &b)) return 1; long longer = 0, all = 0, bad = 0; double km = 0, worst = 0;
    for (int a = 2; a < c; a++) { long n = 0, miss = 0; f = fopen(v[a], "r"); while (fgets(l, sizeof l, f)) { int q[7], at = 0; if (sscanf(l, "%d;%d;%d;%d;%d;%d;%d;%n", q, q + 1, q + 2, q + 3, q + 4, q + 5, q + 6, &at) < 7) continue; char *s = l + at; long pa = 0, po = 0; int h = 0; double best = -1, ma = 0, mo = 0, br = 0;
            while (*s > ' ') { long x = strtol(s, &s, 10), y = strtol(s, &s, 10); if (*s == ',') s++; if (h) { XY t = xy(x * 1e-7, y * 1e-7, pa * 1e-7, po * 1e-7); double d = hypot(t.a, t.o); km += d / 1000; if (d > best) { best = d; ma = (x + pa) * .5e-7; mo = (y + po) * .5e-7; br = atan2(t.o, t.a); } } pa = x; po = y; h = 1; }
            n++; for (int w = 0; w < 2; w++) for (int r = 0; r < (q[1] ? 1 : 2); r++) { int m = roads(&b, ma, mo, r ? br + M_PI : br, w, -1, k, 400), ok = 0; for (int i = 0; i < m; i++) if (k[i].d < 6 && k[i].v == q[2 + 2 * w + r] && (k[i].road == q[6] || k[i].road == 65535)) { ok = 1; if (k[i].d > worst) worst = k[i].d; break; } if (!ok) { double near_ = 99; m = roads(&b, ma, mo, r ? br + M_PI : br, w, -1, k, 400); for (int i = 0; i < m; i++) if (k[i].v == q[2 + 2 * w + r] && k[i].d < near_) near_ = k[i].d; miss++; if (best > 15) { longer++; printf("  %.5f %.5f class %d limit %d, its longest piece %.1f m, the nearest line %.1f m\n", ma, mo, q[0], q[2 + 2 * w + r], best, near_); } r = w = 2; } } }
        fclose(f); printf("%s: roads %ld, not found %ld\n", v[a], n, miss); all += n; bad += miss; }
    printf("longer than 15 m: %ld; ", longer); printf("all: %ld roads, %.0f km, not found %ld, farthest from its line %.1f m\n", all, km, bad, worst); return bad > 0; }
