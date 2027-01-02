// osmroads FILE.osm.pbf OUTDIR: the roads with their limits, the cameras and the average speed sections out of a map of OpenStreetMap, as tables for mkbase (gzip ways.csv afterwards)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>
#include <zlib.h>
typedef struct { const uint8_t *p, *e; } B;
static uint64_t vi(B *b) { uint64_t r = 0; int s = 0; while (b->p < b->e) { uint8_t c = *b->p++; r |= (uint64_t)(c & 127) << s; if (!(c & 128)) break; s += 7; } return r; }
static int64_t zz(uint64_t v) { return (int64_t)(v >> 1) ^ -(int64_t)(v & 1); }
static int fld(B *b, int *f, uint64_t *v, B *s) {        // one field; 0 = the end
    if (b->p >= b->e) return 0;
    uint64_t k = vi(b); *f = (int)(k >> 3);
    switch (k & 7) { case 0: *v = vi(b); return 1; case 2: { uint64_t n = vi(b); s->p = b->p; if (n > (uint64_t)(b->e - b->p)) n = b->e - b->p; b->p += n; s->e = b->p; return 2; } case 1: b->p += 8; return 3; case 5: b->p += 4; return 3; }
    return 0;
}
static int64_t *ID; static int32_t *LA, *LO; static size_t N, CAP;
static B *S; static size_t ns, cs;
static int is(uint32_t i, const char *t) { size_t n = strlen(t); return i < ns && (size_t)(S[i].e - S[i].p) == n && !memcmp(S[i].p, t, n); }
static int pre(uint32_t i, const char *t) { size_t n = strlen(t); return i < ns && (size_t)(S[i].e - S[i].p) >= n && !memcmp(S[i].p, t, n); }
static char *str(uint32_t i, char *o, int m) { int n = i < ns ? (int)(S[i].e - S[i].p) : 0; if (n > m - 1) n = m - 1; if (n > 0) memcpy(o, S[i].p, n); o[n < 0 ? 0 : n] = 0; for (char *c = o; *c; c++) if (*c == ';' || *c == '\n') *c = ','; return o; }
static const char *CL[] = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street", "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link"};
#define NC 13
static double km[NC], has[NC], num[NC], cond[NC], rule[NC], yr[NC][30], unp[NC], unpno[NC]; static long ways[NC], segs, pts;
static long cams, camlim, enf, enfavg; static FILE *cf, *lf, *wf, *sf;
static int find(int64_t id, int32_t *a, int32_t *o) { size_t l = 0, h = N; while (l < h) { size_t m = (l + h) / 2; if (ID[m] < id) l = m + 1; else h = m; } if (l < N && ID[l] == id) { *a = LA[l]; *o = LO[l]; return 1; } return 0; }
static void block(B b) {
    int f, t; uint64_t v; B s, g[4096]; int ng = 0; int64_t gran = 100, la0 = 0, lo0 = 0, dg = 1000; B c = b; ns = 0;
    while ((t = fld(&c, &f, &v, &s))) { if (f == 1 && t == 2) { B u = s, x; int ff; while ((t = fld(&u, &ff, &v, &x))) if (ff == 1) { if (ns == cs) S = realloc(S, (cs = cs * 2 + 1024) * sizeof *S); S[ns++] = x; } } else if (f == 2 && t == 2 && ng < 4096) g[ng++] = s; else if (f == 17) gran = v; else if (f == 18) dg = v; else if (f == 19) la0 = (int64_t)v; else if (f == 20) lo0 = (int64_t)v; }
    for (int k = 0; k < ng; k++) { B q = g[k];
        while ((t = fld(&q, &f, &v, &s))) {
            if (t != 2) continue;
            if (f == 2) { B d = s, i = {0, 0}, a = i, o = i, kv = i, x; int ff; while ((t = fld(&d, &ff, &v, &x))) { if (ff == 1) i = x; else if (ff == 8) a = x; else if (ff == 9) o = x; else if (ff == 10) kv = x; }
                int64_t id = 0, la = 0, lo = 0;
                while (i.p < i.e) { id += zz(vi(&i)); la += zz(vi(&a)); lo += zz(vi(&o)); if (N == CAP) { CAP = CAP * 3 / 2 + 1000000; ID = realloc(ID, CAP * 8); LA = realloc(LA, CAP * 4); LO = realloc(LO, CAP * 4); }
                    double A = 1e-9 * (la0 + gran * la), O = 1e-9 * (lo0 + gran * lo); ID[N] = id; LA[N] = (int32_t)lround(A * 1e7); LO[N++] = (int32_t)lround(O * 1e7);
                    if (kv.p) { int cam = 0; char ms[40] = "", di[40] = ""; while (kv.p < kv.e) { uint32_t ky = (uint32_t)vi(&kv), vl; if (!ky) break; vl = (uint32_t)vi(&kv); if (is(ky, "highway") && is(vl, "speed_camera")) cam = 1; else if (is(ky, "maxspeed")) str(vl, ms, 40); else if (is(ky, "direction") || is(ky, "camera:direction")) str(vl, di, 40); }
                        if (cam) { cams++; camlim += *ms != 0; fprintf(cf, "%lld;%.6f;%.6f;%s;%s\n", (long long)id, A, O, ms, di); } } }
            } else if (f == 3) { B w = s, ky = {0, 0}, vl = ky, in = ky, rf = ky, x; int ff; int64_t ts = 0; uint64_t wid = 0; while ((t = fld(&w, &ff, &v, &x))) { if (ff == 1) wid = v; else if (ff == 2) ky = x; else if (ff == 3) vl = x; else if (ff == 4) in = x; else if (ff == 8) rf = x; }
                int c0 = -1, sp = 0, nu = 0, co = 0, ru = 0, un = 0; char ms[40] = "", mf[40] = "", mb[40] = "", rn[40] = "-", ow[12] = "", jn[12] = ""; uint32_t nh = 0; static char gb[400000]; int gl = 0;
                while (ky.p < ky.e) { uint32_t a = (uint32_t)vi(&ky), o = (uint32_t)vi(&vl); if (is(a, "highway")) { for (int i = 0; i < NC; i++) if (is(o, CL[i])) c0 = i; } else if (is(a, "maxspeed") || is(a, "maxspeed:forward") || is(a, "maxspeed:backward")) { char z[40]; str(o, z, 40); sp = 1; nu |= z[0] >= '0' && z[0] <= '9'; if (is(a, "maxspeed")) strcpy(ms, z); else if (is(a, "maxspeed:forward")) strcpy(mf, z); else strcpy(mb, z); } else if (is(a, "ref")) str(o, rn, 40); else if (is(a, "oneway")) str(o, ow, 12); else if (is(a, "junction")) str(o, jn, 12); else if (is(a, "name") && o < ns) { nh = 2166136261u; for (const uint8_t *q = S[o].p; q < S[o].e; q++) nh = (nh ^ *q) * 16777619u; } else if (pre(a, "maxspeed:conditional") || pre(a, "maxspeed:variable")) co = 1; else if (is(a, "maxspeed:type") || is(a, "source:maxspeed") || is(a, "zone:traffic") || is(a, "zone:maxspeed")) ru = 1; else if (is(a, "surface") && (is(o, "unpaved") || is(o, "gravel") || is(o, "fine_gravel") || is(o, "ground") || is(o, "compacted") || is(o, "dirt") || is(o, "sand"))) un = 1; }
                if (c0 < 0) continue;
                while (in.p && (t = fld(&in, &ff, &v, &x))) if (ff == 2) ts = (int64_t)v * dg / 1000;
                int64_t id = 0; int32_t pa = 0, po = 0, a, o; int first = 1, n = 0; double L = 0;
                while (rf.p < rf.e) { id += zz(vi(&rf)); if (!find(id, &a, &o)) { first = 1; continue; } if (!first) { double x1 = (o - po) * 1e-7 * cos(a * 1e-7 * M_PI / 180), y1 = (a - pa) * 1e-7; L += hypot(x1, y1) * 111.32; n++; } if (gl < (int)sizeof gb - 40) gl += snprintf(gb + gl, 40, "%d %d,", a, o); pa = a; po = o; first = 0; }
                if (wf) fprintf(wf, "%llu;%s;%s;%s;%s;%s;%s;%lld;%u;%s;%s\n", (unsigned long long)wid, CL[c0], rn, ms, mf, mb, ow, (long long)ts, nh, jn, gb);
                ways[c0]++; km[c0] += L; if (sp) { has[c0] += L; pts += n + 1; segs++; } if (nu) num[c0] += L; if (co) cond[c0] += L; if (!sp && ru) rule[c0] += L; if (un) { unp[c0] += L; if (!sp) unpno[c0] += L; }
                int y = (int)((ts / 31556952.0) + 1970) - 2005; if (y < 0) y = 0; if (y > 29) y = 29; if (sp) yr[c0][y] += L;
                if (!sp && c0 < 4 && L > .2) fprintf(lf, "%llu;%s;%.2f\n", (unsigned long long)wid, CL[c0], L); (void)ms;
            } else if (f == 4) { B r = s, ky = {0, 0}, vl = ky, x; int ff, e = 0, av = 0; B ro = {0, 0}, me = ro; char ms[40] = ""; while ((t = fld(&r, &ff, &v, &x))) { if (ff == 2) ky = x; else if (ff == 3) vl = x; else if (ff == 8) ro = x; else if (ff == 9) me = x; } while (ky.p < ky.e) { uint32_t a = (uint32_t)vi(&ky), o = (uint32_t)vi(&vl); if (is(a, "type") && is(o, "enforcement")) e = 1; if (is(a, "enforcement") && is(o, "average_speed")) av = 1; if (is(a, "maxspeed")) str(o, ms, 40); } enf += e; enfavg += e && av; if (e && av) { int64_t id = 0; while (ro.p < ro.e) { uint32_t q = (uint32_t)vi(&ro); int32_t a, o; char z[20]; id += zz(vi(&me)); if (find(id, &a, &o)) fprintf(sf, "%ld;%s;%d;%d;%s\n", enfavg, str(q, z, 20), a, o, ms); } } }
        } }
}
int main(int c, char **v) {
    FILE *f = fopen(v[1], "rb"); char n[600]; uint8_t h[4]; if (c < 3 || !f) return 1;
    snprintf(n, sizeof n, "%s/cams.csv", v[2]); cf = fopen(n, "w"); snprintf(n, sizeof n, "%s/nolimit.csv", v[2]); lf = fopen(n, "w"); snprintf(n, sizeof n, "%s/ways.csv", v[2]); wf = fopen(n, "w"); snprintf(n, sizeof n, "%s/sections.csv", v[2]); sf = fopen(n, "w");
    while (fread(h, 1, 4, f) == 4) {
        uint32_t k = h[0] << 24 | h[1] << 16 | h[2] << 8 | h[3]; uint8_t *d = malloc(k); if (fread(d, 1, k, f) != k) break;
        B b = {d, d + k}, s, ty = {0, 0}; int t, ff; uint64_t x, size = 0; while ((t = fld(&b, &ff, &x, &s))) { if (ff == 1) ty = s; else if (ff == 3) size = x; }
        uint8_t *z = malloc(size); if (fread(z, 1, size, f) != size) { puts("!! the file is cut short"); return 2; }
        B bb = {z, z + size}, zd = {0, 0}, raw = zd; uint64_t rs = 0; while ((t = fld(&bb, &ff, &x, &s))) { if (ff == 1) raw = s; else if (ff == 2) rs = x; else if (ff == 3) zd = s; else if (t == 2) { printf("!! packing %d is not known\n", ff); return 3; } }
        if (ty.e - ty.p == 7) { uint8_t *u = 0; if (zd.p) { uLongf l = rs; u = malloc(rs); if (uncompress(u, &l, zd.p, zd.e - zd.p) != Z_OK) { puts("!! a damaged block"); return 4; } raw.p = u; raw.e = u + l; } block(raw); free(u); }
        free(z); free(d);
    }
    fclose(cf); fclose(lf); fclose(wf); fclose(sf); printf("points %zu\n%-15s %8s %7s %7s %7s %8s | limits: edited 2025-27, 2022-24, before\n", N, "road", "km", "has%", "number%", "cond.%", "none, km");
    for (int i = 0; i < NC; i++) { double a = 0, b = 0, e = 0; for (int y = 0; y < 30; y++) if (y >= 20) a += yr[i][y]; else if (y >= 17) b += yr[i][y]; else e += yr[i][y];
        printf("%-15s %8.0f %6.1f%% %6.1f%% %6.1f%% %8.0f | %3.0f%% %3.0f%% %3.0f%%  of the none: unpaved %.0f, by type %.0f\n", CL[i], km[i], 100 * has[i] / (km[i] + 1e-9), 100 * num[i] / (km[i] + 1e-9), 100 * cond[i] / (km[i] + 1e-9), km[i] - has[i], 100 * a / (has[i] + 1e-9), 100 * b / (has[i] + 1e-9), 100 * e / (has[i] + 1e-9), unpno[i], rule[i]); }
    printf("cameras %ld, with a number %ld; enforcement relations %ld, average speed %ld\nroads with a limit %ld, points in them %ld\n", cams, camlim, enf, enfavg, segs, pts);
    return 0;
}
