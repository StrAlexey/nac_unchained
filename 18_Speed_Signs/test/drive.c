/* drive BASE ROADS(dump of mkbase) ROUTES SEED NOISE [WINTER] [CITY lat lon km] [-v]: drives over the real roads with an error of the position and compares
   the sign that is shown with the limit of the road that is really driven */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/match.h"
typedef struct { int32_t a, o; } P; typedef struct { int to, way; float len; int next; uint8_t back; int from; } ED; typedef struct { uint8_t cls, one, v[4]; int road; } WA;
static P *nd; static int nn, cn, *hd; static ED *ed; static int ne, ce; static WA *wa; static int nw, cw; static int *ht; enum { HS = 1 << 24 };
static int node(P p) { uint32_t h = ((uint32_t)p.a * 2654435761u ^ (uint32_t)p.o * 40503u) >> 8; for (;; h++) { int i = ht[h % HS]; if (i < 0) break; if (nd[i].a == p.a && nd[i].o == p.o) return i; } if (nn == cn) { cn = cn * 2 + 1024; nd = realloc(nd, cn * sizeof *nd); hd = realloc(hd, cn * 4); } nd[nn] = p; hd[nn] = -1; ht[h % HS] = nn; return nn++; }
static void edge(int a, int b, int w, int back, double l) { if (ne == ce) { ce = ce * 2 + 1024; ed = realloc(ed, ce * sizeof *ed); } ed[ne] = (ED){b, w, (float)l, hd[a], back, a}; hd[a] = ne++; }
static double mm(P x, P y) { XY t = xy(x.a * 1e-7, x.o * 1e-7, y.a * 1e-7, y.o * 1e-7); return hypot(t.a, t.o); }
static const double SP[] = {120, 90, 85, 75, 65, 50, 38, 18, 60, 50, 50, 45, 40};
static float *ds; static int *fr; static struct { float d; int n; } *hp; static int nh;
static void push(float d, int n) { int i = ++nh; while (i > 1 && hp[i / 2].d > d) { hp[i] = hp[i / 2]; i /= 2; } hp[i].d = d; hp[i].n = n; }
static int pop(float *d) { int r = hp[1].n; *d = hp[1].d; float ld = hp[nh].d; int ln = hp[nh--].n, i = 1; for (;;) { int k = 2 * i; if (k > nh) break; if (k < nh && hp[k + 1].d < hp[k].d) k++; if (hp[k].d >= ld) break; hp[i] = hp[k]; i = k; } hp[i].d = ld; hp[i].n = ln; return r; }
static double rnd(void) { return rand() / (RAND_MAX + 1.0); } static double gs(void) { return sqrt(-2 * log(rnd() + 1e-12)) * cos(2 * M_PI * rnd()); }
int main(int c, char **v) { static char l[800000]; FILE *f = fopen(v[1], "rb"); fseek(f, 0, 2); long z = ftell(f); rewind(f); uint8_t *bf = malloc(z); if (fread(bf, 1, z, f) != (size_t)z) return 1; fclose(f); BASE b; if (!base_ok(bf, z, &b)) { puts("!! the base is not accepted"); return 1; }
    int routes = atoi(v[3]), winter = c > 6 ? atoi(v[6]) : 0, verb = 0; double noise = atof(v[5]), cla = 0, clo = 0, ckm = 0; srand(atoi(v[4])); for (int i = 7; i < c; i++) if (!strcmp(v[i], "-v")) verb = 1; else if (i + 2 < c && !cla) { cla = atof(v[i]); clo = atof(v[i + 1]); ckm = atof(v[i + 2]); i += 2; }
    ht = malloc(HS * 4ul); memset(ht, 255, HS * 4ul); f = fopen(v[2], "r"); while (fgets(l, sizeof l, f)) { int k[7], at = 0; if (sscanf(l, "%d;%d;%d;%d;%d;%d;%d;%n", k, k + 1, k + 2, k + 3, k + 4, k + 5, k + 6, &at) < 7) continue; if (nw == cw) { cw = cw * 2 + 1024; wa = realloc(wa, cw * sizeof *wa); } wa[nw] = (WA){k[0], k[1], {k[2], k[3], k[4], k[5]}, k[6]};
        char *s = l + at; int pr = -1; while (*s > ' ') { P p; p.a = strtol(s, &s, 10); p.o = strtol(s, &s, 10); if (*s == ',') s++; int i = node(p); if (pr >= 0 && pr != i) { double d = mm(nd[pr], nd[i]); edge(pr, i, nw, 0, d); if (!k[1]) edge(i, pr, nw, 1, d); } pr = i; } nw++; } fclose(f);
    ds = malloc(nn * 4ul); fr = malloc(nn * 4ul); hp = malloc((ne + 10) * sizeof *hp); printf("crossings and bends %d, pieces %d\n", nn, ne);
    long good = 0, wrong = 0, miss = 0, fals = 0, empty = 0, fix = 0, near_ = 0, cls_w[13] = {0}, cls_n[13] = {0}; double km = 0; long conf[152][2] = {{0}}; int done = 0, tries = 0; long cb = 0, cs = 0, cf = 0, cf2 = 0, late = 0; double cd = 0;  int *pathe = malloc(nn * 4ul);
    while (done < routes && tries++ < routes * 30) { int s = rand() % nn, t; if (ckm > 0) { P q = {cla * 1e7, clo * 1e7}; int g = 0; while (mm(nd[s], q) > ckm * 1000 && g++ < 2000000) s = ((unsigned)rand() * 32768u + rand()) % nn; } else s = ((unsigned)rand() * 32768u + rand()) % nn;
        for (int i = 0; i < nn; i++) ds[i] = 1e30f; nh = 0; ds[s] = 0; fr[s] = -1; push(0, s); t = -1; double goal = ckm > 0 ? 60 * (6 + 14 * rnd()) : 60 * (25 + 60 * rnd());
        while (nh) { float d; int n = pop(&d); if (d > ds[n]) continue; if (d > goal) { t = n; break; } for (int e = hd[n]; e >= 0; e = ed[e].next) { float q = d + ed[e].len / (SP[wa[ed[e].way].cls] / 3.6) + (ed[e].way != (fr[n] >= 0 ? ed[fr[n]].way : -1) ? 0.3f : 0); if (q < ds[ed[e].to]) { ds[ed[e].to] = q; fr[ed[e].to] = e; push(q, ed[e].to); } } }
        if (t < 0) continue;
        int np = 0; for (int n = t; fr[n] >= 0; ) { int e = fr[n]; pathe[np++] = e; n = ed[e].from; }
        if (np < 50) continue; done++;
        CAR car; memset(&car, 0, sizeof car);
        /* the cameras: seen[i] = metres at the first warning, pass = the road really goes by it (its own road within 25 m) */
        int nca = b.h[14]; const CAM *ca = (const void *)(b.p + b.h[12]); double *seen = calloc(nca, 8), *near2 = malloc(nca * 8); int *own = calloc(nca, 4); double *onit = calloc(nca, 8), odo = 0, tk = 0, plate = 0, dark = 0, *lit = calloc(nca, 8);  for (int i = 0; i < nca; i++) near2[i] = 1e9; double tm = 0, nx = 0, ny = 0, left = 0; P at = nd[t]; int lastv = -1, lastw = -1; double since = 1e9; (void)at;
        /* from the start on */
        P cur = nd[s];
        for (int i = np - 1; i >= 0; i--) { ED *e = &ed[pathe[i]]; WA *q = &wa[e->way]; P to = nd[e->to]; double L = mm(cur, to); int tr = q->v[(winter ? 2 : 0) + e->back]; if (tr != lastv || (q->road != (lastw >= 0 ? wa[lastw].road : -1))) { since = 0; lastv = tr; } lastw = e->way; double sp = SP[q->cls] / 3.6, pos = left;
            while (pos < L) { double u = pos / L; FIX g; tm += 1; nx = nx * 0.97 + gs() * noise * 0.243; ny = ny * 0.97 + gs() * noise * 0.243; double la = (cur.a + (to.a - cur.a) * u) * 1e-7, lo = (cur.o + (to.o - cur.o) * u) * 1e-7; g.t = tm; g.lat = la + (ny + gs() * 0.5) / 111319.5; g.lon = lo + (nx + gs() * 0.5) / 111319.5 / cos(rad(la)); car_at(&b, &car, g, winter); if (car.cam >= 0) { plate += sp; dark = 0; } else if ((dark += sp) > 80) plate = 0; odo += sp; if (q->road != tk) { tk = q->road; odo = 0; } fix++; if (car.cam >= 0 && !seen[car.cam]) seen[car.cam] = car.camd;
                for (int i = 0; i < nca; i++) if (abs(ca[i].a - (int)(la * 1e7)) < 9000 && abs(ca[i].o - (int)(lo * 1e7)) < 15000) { XY z = xy(ca[i].a * 1e-7, ca[i].o * 1e-7, la, lo); double d = hypot(z.a, z.o); if (d < near2[i]) { near2[i] = d; onit[i] = odo; lit[i] = plate; } if (ca[i].r[0] == q->road || ca[i].r[1] == q->road) own[i] = 1; } km += sp / 1000;
                if (since + pos < sp * 2.5 + 40) near_++; else { cls_n[q->cls]++; if (car.limit == tr) { if (tr) good++; else empty++; } else if (!car.limit) miss++; else if (!tr) { fals++; cls_w[q->cls]++; } else { wrong++; cls_w[q->cls]++; conf[tr][0]++; conf[car.limit][1]++; if (verb && wrong % 40 == 1) printf("  wrong: %.5f %.5f class %d, the road %d has %d, shown %d of %d\n", la, lo, q->cls, q->road, tr, car.limit, car.road); } }
                pos += sp; }
            since += L; left = pos - L; cur = to; }
        for (int i = 0; i < nca; i++) { int by = near2[i] < 30 && own[i]; if (by) { cb++; if (lit[i] > 20) cs++; cd += lit[i]; if (lit[i] < 150 && onit[i] > 250) { late++; if (verb) printf("  the plate was lit only %.0f m before %.5f %.5f: first seen at %.0f m, %.0f m on its road, past it at %.0f m, cam road %d/%d\n", lit[i], ca[i].a * 1e-7, ca[i].o * 1e-7, seen[i], onit[i], near2[i], ca[i].r[0], ca[i].r[1]); } } else if (seen[i]) { cf++; if (near2[i] < 60) cf2++; } }
        free(seen); free(near2); free(own); free(onit); free(lit); }
    long n = good + wrong + miss + fals + empty; printf("routes %d, %.0f km, positions %ld (%ld of them beside a change of the limit)\n", done, km, fix, near_);
    printf("the limit is known: shown right %.2f%%, wrong %.2f%%, no sign %.2f%%\nno limit is known: no sign %.2f%%, a sign all the same %.2f%% (of these positions)\n", 100.0 * good / (good + wrong + miss + 1e-9), 100.0 * wrong / (good + wrong + miss + 1e-9), 100.0 * miss / (good + wrong + miss + 1e-9), 100.0 * empty / (empty + fals + 1e-9), 100.0 * fals / (empty + fals + 1e-9));
    printf("of all signs shown %.2f%% are right; wrong by class:", 100.0 * good / (good + wrong + fals + 1e-9)); for (int i = 0; i < 13; i++) if (cls_n[i]) printf(" %d:%.2f%%", i, 100.0 * cls_w[i] / cls_n[i]); printf("\ncameras passed %ld, the plate was lit before %ld, for %.0f m on average; less than 150 m though longer on that road: %ld; a plate for one that was not passed %ld (%ld of them within 60 m)\n", cb, cs, cb ? cd / cb : 0, late, cf, cf2); (void)n; return 0; }
