/* mkbase OUT DATE OFFICIAL.csv|- OFFCAMS.csv|- COUNTRY=DIR... : the base of nacu18-signs out of the tables of osmroads (DIR/ways.csv, cams.csv, sections.csv)
   COUNTRY: LT BY PL. OFFICIAL (Lithuania only): ref;dir(1 with the line, 2 against it, 3 both);summer;winter;LAT LON,...  OFFCAMS: LAT;LON;limit;type
   A limit is taken when OpenStreetMap and the official list agree or only one of them has it; where they differ there is none.
   Every road stays in it. What is left out: bends of less than 3 m, and the names and numbers of side roads whose limit nobody knows.
   File (little endian): u32 "NS18", version 2, date, cells' origin LAT0 LON0 (1e-5 degrees), step DLAT DLON, rows, columns, offsets of: index, pieces, road
   numbers, cameras, count of numbers, of cameras, size. index: rows*columns+1 u32 into the pieces. A piece: flags (class 0-3, one way 4, a limit 5, more limits 6,
   a road 7), points, [limit], [with 6: limit against the line, both in winter], [road u16], then the points in 2e-5 degrees, each as a difference (zigzag, 7 bits a
   byte): the first to the first one of the piece before (to the cell's corner), the others to the one before. Camera: i32 lat lon, u8 limit, type, country, 0, u16 road x2 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { int32_t a, o; } P;
typedef struct { uint64_t id; uint32_t at; int n; uint8_t cls, one, cc, f, b, fw, bw, keep; uint32_t name; uint16_t road; char ref[14]; } W;
static P *pt; static size_t np, cp; static W *w; static size_t nw, cw; static const char *CC[] = {"LT", "BY", "PL"};
static const char *CL[] = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street", "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link"};
#define GROW(v, n, c) if ((n) >= (c)) { c = (c) * 3 / 2 + 1024; v = realloc(v, (c) * sizeof *(v)); if (!(v)) { puts("!! no memory"); exit(9); } }
static double K(double lat) { return cos(lat * M_PI / 180); }
/* metres, flat around the first point */
static double dist(P x, P y) { double k = K(x.a * 1e-7); return hypot((x.a - y.a) * 0.0111319, (x.o - y.o) * 0.0111319 * k); }
static double segd(P p, P a, P b, double *t) { double k = K(p.a * 1e-7), ax = (a.o - p.o) * k, ay = a.a - p.a, bx = (b.o - p.o) * k, by = b.a - p.a, dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy, u = l > 0 ? -(ax * dx + ay * dy) / l : 0;
    u = u < 0 ? 0 : u > 1 ? 1 : u; if (t) *t = u; return hypot(ax + u * dx, ay + u * dy) * 0.0111319; }
static double bear(P a, P b) { return atan2((b.o - a.o) * K(a.a * 1e-7), b.a - a.a); }
static double adiff(double x, double y) { double d = fabs(fmod(fabs(x - y), 2 * M_PI)); return d > M_PI ? 2 * M_PI - d : d; }
static int limit(const char *s, int cc) { char *e; long v = strtol(s, &e, 10); if (e > s && !*e) return v >= 5 && v <= 150 ? (int)v : 0;
    static const struct { const char *n; int v; } T[] = {{"BY:urban", 60}, {"By:urban", 60}, {"BY:rural", 90}, {"BY:living_street", 20}, {"BY:motorway", 110}, {"RU:urban", 60}, {"RU:rural", 90}, {"LT:urban", 50}, {"LT:living_street", 20}, {"PL:urban", 50}, {"PL:rural", 90}, {"PL:living_street", 20}, {"PL:motorway", 140}, {0, 0}};
    (void)cc; for (int i = 0; T[i].n; i++) if (!strcmp(s, T[i].n)) return T[i].v; return 0; }
static int coords(char *s) { int n = 0; while (*s) { char *e; long a = strtol(s, &e, 10), o; if (e == s) break; o = strtol(e, &s, 10); if (*s != ',' ) break; s++; GROW(pt, np, cp); pt[np].a = a; pt[np++].o = o; n++; } return n; }
/* a grid over pieces of lines, cells of 0.002 x 0.003 degrees */
typedef struct { uint32_t key; int32_t next; uint32_t a; int32_t o; } E; typedef struct { int32_t *h; E *e; size_t n, c; } G; enum { HB = 1 << 22 };
static uint32_t key(int32_t a, int32_t o) { return (uint32_t)(a / 20000) * 100003u + (uint32_t)(o / 30000); }
static void gadd(G *g, P x, P y, uint32_t i, int32_t own) { if (!g->h) { g->h = malloc(HB * 4); memset(g->h, 255, HB * 4); }
    for (int a = (x.a < y.a ? x.a : y.a) / 20000; a <= (x.a > y.a ? x.a : y.a) / 20000; a++) for (int o = (x.o < y.o ? x.o : y.o) / 30000; o <= (x.o > y.o ? x.o : y.o) / 30000; o++) {
        uint32_t k = key(a * 20000, o * 30000); GROW(g->e, g->n, g->c); g->e[g->n] = (E){k, g->h[k % HB], i, own}; g->h[k % HB] = (int32_t)g->n++; } }
#define NEAR(g, p, x) for (int a_ = -1; a_ < 2; a_++) for (int o_ = -1; o_ < 2; o_++) if ((g).h) for (int32_t x = (g).h[key((p).a + a_ * 20000, (p).o + o_ * 30000) % HB]; x >= 0; x = (g).e[x].next) if ((g).e[x].key == key((p).a + a_ * 20000, (p).o + o_ * 30000))
static struct off { char ref[14]; uint8_t dir, s, w; uint32_t at; int n; } *of; static size_t nof, cof; static G goff, gall; static long cnt[6];
static void unref(char *r) { char *d = r; for (; *r; r++) if (*r != ' ') *d++ = *r >= 'a' && *r <= 'z' ? *r - 32 : *r; *d = 0; }
static int hasref(const char *list, const char *one) { size_t n = strlen(one); for (const char *p = list; p && *p; p = strchr(p, ',') ? strchr(p, ',') + 1 : 0) if (!strncmp(p, one, n) && (!p[n] || p[n] == ',')) return 1; return 0; }
static void load(const char *dir, int cc) { char n[600]; static char l[700000]; FILE *f; snprintf(n, sizeof n, "gzip -dc '%s/ways.csv.gz'", dir); f = popen(n, "r"); if (!f) { printf("!! no %s\n", n); exit(2); } size_t was = nw;
    while (fgets(l, sizeof l, f)) { char *c[11], *p = l; int k = 0; for (c[k++] = p; k < 11 && (p = strchr(p, ';')); ) { *p++ = 0; c[k++] = p; } if (k < 11) continue;
        int cls = -1; for (int i = 0; i < 13; i++) if (!strcmp(c[1], CL[i])) cls = i; if (cls < 0) continue;
        W x = {0}; x.id = strtoull(c[0], 0, 10); x.cls = cls; x.cc = cc; x.at = np; unref(c[2]); if (strcmp(c[2], "-")) { char *q = c[2]; size_t m = strcspn(q, ","); if (m < sizeof x.ref) { memcpy(x.ref, q, m); } }
        int m = limit(c[3], cc); x.f = limit(c[4], cc); x.b = limit(c[5], cc); if (!x.f) x.f = m; if (!x.b) x.b = m;
        x.one = !strcmp(c[6], "yes") || !strcmp(c[6], "1") || !strcmp(c[6], "true") || !strcmp(c[9], "roundabout") || !strcmp(c[9], "circular") || (cls == 0 && strcmp(c[6], "no")); int rev = !strcmp(c[6], "-1") || !strcmp(c[6], "reverse");
        x.name = strtoul(c[8], 0, 10); x.n = coords(c[10]); if (x.n < 2) { np = x.at; continue; }
        if (rev) { for (int i = 0; i < x.n / 2; i++) { P t = pt[x.at + i]; pt[x.at + i] = pt[x.at + x.n - 1 - i]; pt[x.at + x.n - 1 - i] = t; } uint8_t t = x.f; x.f = x.b; x.b = t; x.one = 1; }
        if (x.one) x.b = 0; 
        x.fw = x.f; x.bw = x.b;
        /* Lithuania: the official list, step by step along the road; cut where the limit changes */
        if (cc == 0 && nof && strcmp(c[2], "-")) { P *src = malloc(x.n * sizeof *src); int sn = x.n; memcpy(src, pt + x.at, sn * sizeof *src); np = x.at; W cur = x; cur.n = 0; cur.at = np; int have = 0;
            for (int i = 0; i + 1 < sn; i++) { double d = dist(src[i], src[i + 1]), b = bear(src[i], src[i + 1]); int st = d > 70 ? (int)(d / 40) : 1;
                for (int j = 0; j < st; j++) { P a = {src[i].a + (int64_t)(src[i + 1].a - src[i].a) * j / st, src[i].o + (int64_t)(src[i + 1].o - src[i].o) * j / st}, e = {src[i].a + (int64_t)(src[i + 1].a - src[i].a) * (j + 1) / st, src[i].o + (int64_t)(src[i + 1].o - src[i].o) * (j + 1) / st}, mid = {(a.a + e.a) / 2, (a.o + e.o) / 2};
                    double best[2] = {30, 30}; int v[2] = {0, 0}, z[2] = {0, 0};
                    NEAR(goff, mid, q) { struct off *u = &of[goff.e[q].o]; P A = pt[goff.e[q].a], B = pt[goff.e[q].a + 1]; double dd = segd(mid, A, B, 0), da; if (dd >= 30 || !hasref(c[2], u->ref)) continue; da = adiff(b, bear(A, B)); int same = da < 0.8, opp = da > M_PI - 0.8; if (!same && !opp) continue;
                        for (int s = 0; s < 2; s++) { int need = (s == 0) == same ? 1 : 2; if ((u->dir & need) && dd < best[s]) { best[s] = dd; v[s] = u->s; z[s] = u->w; } } }
                    uint8_t r[4]; for (int s = 0; s < 2; s++) { int o = s ? x.b : x.f; if (s && x.one) { r[1] = r[3] = 0; continue; } if (!v[s]) { r[s] = r[s + 2] = o; cnt[0] += (int)(d / st); } else if (!o) { r[s] = v[s]; r[s + 2] = z[s] ? z[s] : v[s]; cnt[1] += (int)(d / st); } else if (o == v[s]) { r[s] = v[s]; r[s + 2] = z[s] ? z[s] : v[s]; cnt[2] += (int)(d / st); } else { r[s] = r[s + 2] = 0; cnt[3] += (int)(d / st); } }
                    if (have && (r[0] != cur.f || r[1] != cur.b || r[2] != cur.fw || r[3] != cur.bw)) { GROW(w, nw, cw); w[nw++] = cur; have = 0; }
                    if (!have) { cur = x; cur.f = r[0]; cur.b = r[1]; cur.fw = r[2]; cur.bw = r[3]; cur.at = np; cur.n = 0; GROW(pt, np, cp); pt[np++] = a; cur.n = 1; have = 1; }
                    if (j == st - 1 || 1) { GROW(pt, np, cp); pt[np++] = e; cur.n++; } } }
            if (have) { GROW(w, nw, cw); w[nw++] = cur; } free(src); continue; }
        GROW(w, nw, cw); w[nw++] = x; }
    if (pclose(f) || nw == was) { printf("!! %s: not read\n", dir); exit(2); } printf("%s %s: %zu roads\n", CC[cc], dir, nw - was); }
/* Douglas-Peucker in place, 3 m */
static void thin(W *x) { P *p = pt + x->at; int n = x->n; if (n < 3) return; char *k = calloc(n, 1); int *st = malloc(n * 2 * sizeof *st), t = 0; k[0] = k[n - 1] = 1; st[t++] = 0; st[t++] = n - 1;
    while (t) { int b = st[--t], a = st[--t], m = -1; double g = 3; for (int i = a + 1; i < b; i++) { double d = segd(p[i], p[a], p[b], 0); if (d > g) { g = d; m = i; } } if (m > 0) { k[m] = 1; st[t++] = a; st[t++] = m; st[t++] = m; st[t++] = b; } }
    int j = 0; for (int i = 0; i < n; i++) if (k[i]) p[j++] = p[i]; x->n = j; free(k); free(st); }
static int cmpid(const void *x, const void *y) { const W *a = x, *b = y; return a->id < b->id ? -1 : a->id > b->id ? 1 : a->at < b->at ? -1 : a->at > b->at; }
static char (*refs)[14]; static size_t nref, cref; static int32_t rh[65536]; static int32_t *rn; static size_t crn;
static int road(const W *x) { if (x->ref[0]) { uint32_t h = x->cc; for (const char *p = x->ref; *p; p++) h = h * 131 + (uint8_t)*p; h &= 65535; for (int32_t i = rh[h]; i >= 0; i = rn[i]) if (!strcmp(refs[i], x->ref)) return i;
        if (nref < 40000) { GROW(refs, nref, cref); GROW(rn, nref, crn); memset(refs[nref], 0, 14); strcpy(refs[nref], x->ref); rn[nref] = rh[h]; rh[h] = (int32_t)nref; return (int)nref++; } }
    return x->name ? 40000 + (x->name ^ x->name >> 16) % 25000 : 65535; }
typedef struct { int32_t a, o; uint8_t v, type, cc, z; uint16_t r[2]; } C; static C *cam; static size_t nc, cc_;
static void addcam(P p, int v, int type, int cc) { C x = {p.a, p.o, v, type, cc, 0, {65535, 65535}}; double bd = 30; int b = -1;
    NEAR(gall, p, q) { const W *u = &w[gall.e[q].o]; double d = segd(p, pt[gall.e[q].a], pt[gall.e[q].a + 1], 0) + (u->cls == 6 || u->cls == 7 ? 8 : 0); if (d < bd) { bd = d; b = gall.e[q].o; } }
    if (b < 0) { cnt[4]++; return; } x.r[0] = w[b].road; bd = 30;
    NEAR(gall, p, q) { const W *u = &w[gall.e[q].o]; double d = segd(p, pt[gall.e[q].a], pt[gall.e[q].a + 1], 0); if (u->road != x.r[0] && u->cls < 5 && d < bd) { bd = d; x.r[1] = u->road; } }
    for (size_t i = 0; i < nc; i++) if (abs(cam[i].a - p.a) < 4000 && dist(p, (P){cam[i].a, cam[i].o}) < 25) { if (!cam[i].v) cam[i].v = v; if (type > cam[i].type) cam[i].type = type; cnt[5]++; return; }
    GROW(cam, nc, cc_); cam[nc++] = x; }
static uint8_t *out; static size_t no, co; static void put(const void *p, size_t n) { while (no + n > co) { co = co * 2 + 65536; out = realloc(out, co); } memcpy(out + no, p, n); no += n; }
/* a difference, small ones in one byte */
static void num(int v) { uint32_t u = (uint32_t)v << 1 ^ (uint32_t)(v >> 31); do { uint8_t x = (u & 127) | (u > 127 ? 128 : 0); put(&x, 1); u >>= 7; } while (u); }
enum { LAT0 = 4850000, LON0 = 1400000, DLAT = 4000, DLON = 6000, ROWS = 215, COLS = 325 };
typedef struct { uint32_t cell, way; uint32_t from; int n; uint64_t z; } S; static int cmps(const void *x, const void *y) { const S *a = x, *b = y; return a->cell != b->cell ? a->cell < b->cell ? -1 : 1 : a->way != b->way ? a->way < b->way ? -1 : 1 : a->from < b->from ? -1 : a->from > b->from; }
static int cmpz(const void *x, const void *y) { const S *a = x, *b = y; return a->cell != b->cell ? a->cell < b->cell ? -1 : 1 : a->z != b->z ? a->z < b->z ? -1 : 1 : a->way < b->way ? -1 : a->way > b->way; }
static long outside; static int unit(int32_t v, int from) { return (int)lround((v / 100.0 - from) / 2); }
static S *sg; static size_t nsg, csg;
/* roads of one kind that go on from end to end become one line; no point is lost */
static int kin(const W *x, const W *y, int turned) { return x->cls == y->cls && x->one == y->one && x->road == y->road && (turned ? !x->one && x->f == y->b && x->b == y->f && x->fw == y->bw && x->bw == y->fw : x->f == y->f && x->b == y->b && x->fw == y->fw && x->bw == y->bw); }
static void swap8(uint8_t *a, uint8_t *b) { uint8_t t = *a; *a = *b; *b = t; }
static void join(void) { enum { H = 1 << 22 }; int32_t *h = malloc(H * 4ul), *nx = malloc(nw * 8 + 8); memset(h, 255, H * 4ul); char *gone = calloc(nw + 1, 1); size_t k = 0, was = nw;
    #define EH(p) (((uint32_t)(p).a * 2654435761u ^ (uint32_t)(p).o * 2246822519u) >> 10)
    for (size_t i = 0; i < nw; i++) for (int e = 0; e < 2; e++) { P p = pt[w[i].at + (e ? w[i].n - 1 : 0)]; uint32_t q = EH(p); nx[2 * i + e] = h[q]; h[q] = (int32_t)(2 * i + e); }
    W *nv = malloc((nw + 1) * sizeof *nv); for (size_t i = 0; i < nw; i++) { if (gone[i]) continue; gone[i] = 1; W x = w[i]; int grown = 0;
        for (int side = 0; side < 2; side++) { for (;;) { P t = pt[x.at + x.n - 1]; int f = -1, rev = 0; for (int32_t q = h[EH(t)]; q >= 0; q = nx[q]) { int j = q >> 1, e = q & 1; P z = pt[w[j].at + (e ? w[j].n - 1 : 0)]; if (gone[j] || z.a != t.a || z.o != t.o || !kin(&x, &w[j], e)) continue; f = j; rev = e; break; }
                if (f < 0) break; gone[f] = 1; if (!grown) { uint32_t at = np; for (int j = 0; j < x.n; j++) { GROW(pt, np, cp); pt[np] = pt[x.at + j]; np++; } x.at = at; grown = 1; }
                for (int j = 1; j < w[f].n; j++) { GROW(pt, np, cp); pt[np] = pt[w[f].at + (rev ? w[f].n - 1 - j : j)]; np++; } x.n += w[f].n - 1; }
            if (x.one || side) break; for (int j = 0; j < x.n / 2; j++) { P q = pt[x.at + j]; pt[x.at + j] = pt[x.at + x.n - 1 - j]; pt[x.at + x.n - 1 - j] = q; } swap8(&x.f, &x.b); swap8(&x.fw, &x.bw); }
        nv[k++] = x; }
    memcpy(w, nv, k * sizeof *w); nw = k; free(nv); free(gone); free(nx); free(h); printf("%zu roads joined end to end: %zu lines\n", was, nw); }
int main(int c, char **v) { char l[65536 * 8]; FILE *f; memset(rh, 255, sizeof rh); if (c < 6) { puts("usage: see the head of mkbase.c"); return 2; }
    if (strcmp(v[3], "-")) { f = fopen(v[3], "r"); if (!f) return 2; while (fgets(l, sizeof l, f)) { char *p = l, *q[5]; int k = 0; for (q[k++] = p; k < 5 && (p = strchr(p, ';')); ) { *p++ = 0; q[k++] = p; } if (k < 5) continue; GROW(of, nof, cof); struct off *u = &of[nof]; memset(u, 0, sizeof *u); unref(q[0]); snprintf(u->ref, sizeof u->ref, "%.13s", q[0]); u->dir = atoi(q[1]); u->s = atoi(q[2]); u->w = atoi(q[3]); u->at = np; u->n = coords(q[4]); for (int i = 0; i + 1 < u->n; i++) gadd(&goff, pt[u->at + i], pt[u->at + i + 1], u->at + i, (int32_t)nof); nof++; } fclose(f); printf("official: %zu sections\n", nof); }
    for (int i = 5; i < c; i++) { char *e = strchr(v[i], '='); int k = -1; if (e) { *e = 0; for (int j = 0; j < 3; j++) if (!strcmp(v[i], CC[j])) k = j; } if (k < 0) { printf("!! %s?\n", v[i]); return 2; } load(e + 1, k); *e = '='; }
    if (nof) printf("Lithuania, km of one direction: OSM only %ld, official only %ld, both agree %ld, they differ (no sign) %ld\n", cnt[0] / 1000, cnt[1] / 1000, cnt[2] / 1000, cnt[3] / 1000);
    /* the same road out of two neighbouring files: once */
    { qsort(w, nw, sizeof *w, cmpid); size_t j = 0, twice = 0; for (size_t i = 0; i < nw; ) { size_t e = i; while (e < nw && w[e].id == w[i].id && w[e].cc == w[i].cc && !(e > i && pt[w[e].at].a == pt[w[i].at].a && pt[w[e].at].o == pt[w[i].at].o)) w[j++] = w[e++]; size_t k = e; while (k < nw && w[k].id == w[i].id) k++; twice += k - e; i = k; } nw = j; printf("%zu roads, %zu left out: in two files\n", nw, twice); }
    if (getenv("MKBASE_DUMP")) { FILE *g[3]; char n[600]; for (int k = 0; k < 3; k++) { snprintf(n, sizeof n, "%s.%s", getenv("MKBASE_DUMP"), CC[k]); g[k] = fopen(n, "w"); if (!g[k]) return 4; } for (size_t i = 0; i < nw; i++) { f = g[w[i].cc]; fprintf(f, "%d;%d;%d;%d;%d;%d;%d;", w[i].cls, w[i].one, w[i].f, w[i].b, w[i].fw, w[i].bw, road(&w[i])); for (int j = 0; j < w[i].n; j++) fprintf(f, "%d %d,", pt[w[i].at + j].a, pt[w[i].at + j].o); fputc('\n', f); } for (int k = 0; k < 3; k++) fclose(g[k]); }      /* for the tests: the roads as they are */
    for (size_t i = 0; i < nw; i++) { thin(&w[i]); w[i].road = road(&w[i]); w[i].keep = w[i].f || w[i].b || w[i].fw || w[i].bw; for (int j = 0; j + 1 < w[i].n; j++) { P *p = pt + w[i].at + j; gadd(&gall, p[0], p[1], w[i].at + j, (int32_t)i); } }
    /* every road stays, the ones without a number too: a sign must not show on them because a road beside them has one */
    { long known = 0; for (size_t i = 0; i < nw; i++) { known += w[i].keep; w[i].keep = 1; } printf("roads with a number %ld, without one %ld; road numbers %zu\n", known, (long)nw - known, nref); }
    for (int i = 5; i < c; i++) { char *e = strchr(v[i], '='), n[600]; int k = 0; *e = 0; for (int j = 0; j < 3; j++) if (!strcmp(v[i], CC[j])) k = j;
        snprintf(n, sizeof n, "%s/cams.csv", e + 1); if ((f = fopen(n, "r"))) { while (fgets(l, sizeof l, f)) { double a, o; char m[60] = ""; if (sscanf(l, "%*[^;];%lf;%lf;%59[^;]", &a, &o, m) >= 2) addcam((P){lround(a * 1e7), lround(o * 1e7)}, limit(m, k), 1, k); } fclose(f); }
        snprintf(n, sizeof n, "%s/sections.csv", e + 1); if ((f = fopen(n, "r"))) { while (fgets(l, sizeof l, f)) { char r[30] = "", m[60] = ""; int a, o; l[strcspn(l, "\n")] = 0; if (sscanf(l, "%*[^;];%29[^;];%d;%d;%59s", r, &a, &o, m) >= 3 && (!strcmp(r, "from") || !strcmp(r, "to") || !strcmp(r, "device"))) addcam((P){a, o}, limit(m, k), 2, k); } fclose(f); } *e = '='; }
    if (strcmp(v[4], "-") && (f = fopen(v[4], "r"))) { while (fgets(l, sizeof l, f)) { double a, o; int m, t; if (sscanf(l, "%lf;%lf;%d;%d", &a, &o, &m, &t) == 4) addcam((P){lround(a * 1e7), lround(o * 1e7)}, m, t, 0); } fclose(f); }
    long per[3][3] = {{0}}; for (size_t i = 0; i < nc; i++) per[cam[i].cc][cam[i].type]++; for (int i = 0; i < 3; i++) printf("%s: cameras %ld, ends of average speed sections %ld\n", CC[i], per[i][1], per[i][2]); printf("cameras without a road %ld, named twice %ld\n", cnt[4], cnt[5]);
    /* a side road without a limit needs no name, unless a camera stands on it; between its kinds (5 to 7) nothing differs either */
    { char *need = calloc(65536, 1); for (size_t i = 0; i < nc; i++) need[cam[i].r[0]] = need[cam[i].r[1]] = 1; for (size_t i = 0; i < nw; i++) if (!w[i].f && !w[i].b && !w[i].fw && !w[i].bw && w[i].cls > 4) { if (w[i].cls < 8) w[i].cls = 6; if (!need[w[i].road]) w[i].road = 65535; } free(need); }
    join();
    for (size_t i = 0; i < nw; i++) { P *p = pt + w[i].at; int k = 0; for (int j = 0; j < w[i].n; j++) { P q = {unit(p[j].a, LAT0), unit(p[j].o, LON0)}; if (!k || q.a != p[k - 1].a || q.o != p[k - 1].o) p[k++] = q; } if (k < 2) { p[1] = p[0]; k = 2; } w[i].n = k; }
    /* the pieces of each cell */
    for (size_t i = 0; i < nw; i++) for (int j = 0; j + 1 < w[i].n; j++) { P a = pt[w[i].at + j], b = pt[w[i].at + j + 1]; int a0 = (a.a < b.a ? a.a : b.a) * 2, a1 = (a.a > b.a ? a.a : b.a) * 2, o0 = (a.o < b.o ? a.o : b.o) * 2, o1 = (a.o > b.o ? a.o : b.o) * 2; if (a0 < 0 || o0 < 0) { outside++; continue; }
        for (int r = a0 / DLAT; r <= a1 / DLAT; r++) for (int q = o0 / DLON; q <= o1 / DLON; q++) { if (r >= ROWS || q >= COLS) { outside++; continue; } GROW(sg, nsg, csg); sg[nsg++] = (S){r * COLS + q, (uint32_t)i, (uint32_t)j, 2, 0}; } }
    qsort(sg, nsg, sizeof *sg, cmps); { size_t j = 0; for (size_t i = 0; i < nsg; i++) { if (j && sg[j - 1].cell == sg[i].cell && sg[j - 1].way == sg[i].way && sg[j - 1].from + sg[j - 1].n - 1 == sg[i].from && sg[j - 1].n < 250) sg[j - 1].n++; else sg[j++] = sg[i]; } nsg = j; }
    for (size_t i = 0; i < nsg; i++) { P p = pt[w[sg[i].way].at + sg[i].from]; uint32_t a = (uint32_t)(p.a + 65536), b = (uint32_t)(p.o + 65536); sg[i].z = 0; for (int k = 0; k < 20; k++) sg[i].z |= (uint64_t)(a >> k & 1) << (2 * k + 1) | (uint64_t)(b >> k & 1) << (2 * k); } qsort(sg, nsg, sizeof *sg, cmpz);
    uint32_t head[16] = {0x3831534e, 2, (uint32_t)atoi(v[2]), LAT0, LON0, DLAT, DLON, ROWS, COLS}; put(head, 64); head[9] = no; uint32_t *ix = calloc(ROWS * COLS + 1, 4); put(ix, 4 * (ROWS * COLS + 1)); head[10] = no; size_t at = 0;
    for (uint32_t q = 0; q < ROWS * COLS; q++) { int fa = (int)(q / COLS) * (DLAT / 2), fo = (int)(q % COLS) * (DLON / 2); ix[q] = no - head[10];
        for (; at < nsg && sg[at].cell == q; at++) { W *x = &w[sg[at].way]; int lim = x->f || x->b || x->fw || x->bw, more = lim && ((!x->one && x->b != x->f) || x->fw != x->f || (!x->one && x->bw != x->f)); uint8_t h[8] = {x->cls | x->one << 4 | lim << 5 | more << 6 | (x->road != 65535) << 7, sg[at].n}; int n = 2;
            if (lim) h[n++] = x->f; if (more) { h[n++] = x->b; h[n++] = x->fw; h[n++] = x->bw; } if (x->road != 65535) { h[n++] = x->road & 255; h[n++] = x->road >> 8; } put(h, n);
            int la = fa, lo = fo; for (int i = 0; i < sg[at].n; i++) { P p = pt[x->at + sg[at].from + i]; num(p.a - la); num(p.o - lo); la = p.a; lo = p.o; if (!i) { fa = la; fo = lo; } } } }
    ix[ROWS * COLS] = no - head[10]; while (no & 3) put("", 1); head[11] = no; head[13] = nref; put(refs, nref * 14); while (no & 3) put("", 1); head[12] = no; head[14] = nc; put(cam, nc * sizeof *cam); head[15] = no;
    memcpy(out, head, 64); memcpy(out + head[9], ix, 4 * (ROWS * COLS + 1)); f = fopen(v[1], "wb"); if (!f || fwrite(out, 1, no, f) != no || fclose(f)) { puts("!! not written"); return 3; }
    printf("%s: %.1f MB, %zu pieces, %zu cameras, lines outside the map %ld\n", v[1], no / 1e6, nsg, nc, outside); return 0; }
