/* where the car is on the base: the road, its limit, the camera ahead. Pure arithmetic, no files but the base; the same code runs in the tests */
typedef struct { const uint8_t *p; const uint32_t *h, *ix; const char *refs; size_t len; } BASE;
typedef struct { int32_t a, o; uint8_t v, type, cc, z; uint16_t r[2]; } CAM;
typedef struct { double t, lat, lon; } FIX;
typedef struct { double a, o; } XY;          /* metres north and east of a point */
typedef struct { int have, road, cls, cc; double cost, d; int v, same; double raw; } CAND;      /* raw = the cost without the habit of staying on the road */
typedef struct {
    FIX last, turn; int fixes;              /* the last position, the one the course is taken from */
    double course, speed; int moving;       /* radians from north to east, m/s */
    int limit, road, cls, cc;               /* what is shown: 0 = no sign */
    int newv, newroad, newn; double lost, away;   /* a change waiting for its second sight, metres without a sure road, metres nearer to another one */
    int cam, camv; double camd, campass; char why[40];
} CAR;
static double rad(double x) { return x * M_PI / 180; }
static XY xy(double la, double lo, double la0, double lo0) { XY r = {(la - la0) * 111319.5, (lo - lo0) * 111319.5 * cos(rad(la0))}; return r; }
static double turn_(double x, double y) { double d = fmod(fabs(x - y), 2 * M_PI); return d > M_PI ? 2 * M_PI - d : d; }
static int base_ok(const uint8_t *p, size_t n, BASE *b) { const uint32_t *h = (const void *)p; memset(b, 0, sizeof *b); if (n < 64 || h[0] != 0x3831534e || h[1] != 2 || h[15] != n || h[9] != 64) return 0;
    if (!h[5] || !h[6] || h[7] > 5000 || h[8] > 5000 || h[10] != 64 + 4 * (h[7] * h[8] + 1) || h[11] < h[10] || h[12] < h[11] || h[11] + (uint64_t)h[13] * 14 > h[12] || h[12] + (uint64_t)h[14] * sizeof(CAM) > n) return 0;
    b->p = p; b->h = h; b->ix = (const void *)(p + 64); b->refs = (const char *)p + h[11]; b->len = n; for (uint32_t i = 0; i < h[7] * h[8]; i++) if (b->ix[i] > b->ix[i + 1] || b->ix[i + 1] > h[11] - h[10]) { b->p = 0; return 0; } return 1; }
static const char *road_name(const BASE *b, int r) { return r >= 0 && r < (int)b->h[13] ? b->refs + 14 * r : r == 65535 || r < 0 ? "a road" : "a street"; }
static int num_(const uint8_t **p, const uint8_t *e) { uint32_t u = 0; int s = 0; while (*p < e && s < 29) { uint8_t c = *(*p)++; u |= (uint32_t)(c & 127) << s; if (!(c & 128)) break; s += 7; } return (int)(u >> 1) ^ -(int)(u & 1); }
/* all roads within 40 m that go the way of the car; the best place of each pair of road and limit */
static int roads(const BASE *b, double la, double lo, double course, int winter, int now, CAND *c, int max) { int n = 0, la5 = (int)lround(la * 1e5), lo5 = (int)lround(lo * 1e5), LA0 = b->h[3], LO0 = b->h[4], DA = b->h[5], DO = b->h[6], R = b->h[7], C = b->h[8]; double k = cos(rad(la));
    if (la5 < LA0 || lo5 < LO0) return 0;
    for (int r = (la5 - 40 - LA0) / DA; r <= (la5 + 40 - LA0) / DA; r++) for (int q = (lo5 - 70 - LO0) / DO; q <= (lo5 + 70 - LO0) / DO; q++) { if (r < 0 || q < 0 || r >= R || q >= C) continue;
        const uint8_t *p = b->p + b->h[10] + b->ix[r * C + q], *e = b->p + b->h[10] + b->ix[r * C + q + 1]; int fa = r * (DA / 2), fo = q * (DO / 2);
        while (p + 2 <= e) { int f = p[0], pts = p[1], v = 0, w = 0, road = 65535, A = fa, O = fo; p += 2; if (p + (f >> 5 & 1) + 3 * (f >> 6 & 1) + 2 * (f >> 7) > e) return n; if (f & 32) v = w = *p++; if (f & 64) { w = p[0]; if (winter) { v = p[1]; w = p[2]; } p += 3; } if (f & 128) { road = p[0] | p[1] << 8; p += 2; }
            double x0 = 0, y0 = 0; for (int i = 0; i < pts; i++) { A += num_(&p, e); O += num_(&p, e); if (!i) { fa = A; fo = O; } double y = (LA0 + 2. * A - la * 1e5) * 1.113195, x = (LO0 + 2. * O - lo * 1e5) * 1.113195 * k; if (i) { double dx = x - x0, dy = y - y0, l = dx * dx + dy * dy, u = l > 0 ? -(x0 * dx + y0 * dy) / l : 0, d; u = u < 0 ? 0 : u > 1 ? 1 : u; d = hypot(x0 + u * dx, y0 + u * dy);
                    if (d < 40 && l > 0) { double t = turn_(atan2(dx, dy), course); int lim = v, ok = t < 0.75; if (!ok && M_PI - t < 0.75 && !(f & 16)) { ok = 1; t = M_PI - t; lim = w; }
                        if (ok) { double cost = d + t * 28 + ((f & 15) >= 8 ? 3 : 0) - (road == now && road != 65535 ? 9 : 0); int j; for (j = 0; j < n; j++) if (c[j].road == road && c[j].v == lim) break; if (j == n) { if (n == max) continue; n++; c[j].cost = 1e9; } if (cost < c[j].cost) c[j] = (CAND){1, road, f & 15, 0, cost, d, lim, road == now, d + t * 28}; } } }
                x0 = x; y0 = y; } } }
    return n; }
static void no_sign(CAR *c, const char *why) { c->limit = 0; c->road = -1; c->newn = 0; snprintf(c->why, sizeof c->why, "%s", why); }
/* a position; 1 = something to show has changed */
static int car_at(const BASE *b, CAR *c, FIX f, int winter) { int was = c->limit, wasc = c->cam, wasd = (int)(c->camd / 10), wasr = c->road; XY m; double step, far;
    if (!c->fixes || f.t - c->last.t > 8 || f.t < c->last.t) { memset(c, 0, sizeof *c); c->road = -1; c->cam = -1; c->last = c->turn = f; c->fixes = 1; no_sign(c, "the first position"); return was != 0 || wasc > 0; }
    m = xy(f.lat, f.lon, c->last.lat, c->last.lon); step = hypot(m.a, m.o); if (step > 90 * (f.t - c->last.t) + 60) { c->fixes = 0; return car_at(b, c, f, winter) | (was != 0); }       /* a leap */
    if (f.t > c->last.t) c->speed += (step / (f.t - c->last.t) - c->speed) * 0.5; c->last = f; c->fixes++;
    m = xy(f.lat, f.lon, c->turn.lat, c->turn.lon); far = hypot(m.a, m.o); if (far >= 8) { c->course = atan2(m.o, m.a); c->moving = 1; c->turn = f; } else return 0;       /* standing: everything stays as it is */
    { CAND k[40]; int n = roads(b, f.lat, f.lon, c->course, winter, c->road, k, 40), x = -1, held = 0; for (int i = 0; i < n; i++) if (x < 0 || k[i].cost < k[x].cost) x = i;
      if (x >= 0 && k[x].d > (k[x].cls < 2 ? 25 : 20)) x = -1;
      /* a slip road or a lane beside the road of before: the car is clearly nearer to it, for some time already, then it is there */
      if (x >= 0 && c->road >= 0 && c->road != 65535) { int y = -1, z = -1; for (int i = 0; i < n; i++) { if (k[i].road == c->road && (z < 0 || k[i].raw < k[z].raw)) z = i; if (k[i].road != c->road && (y < 0 || k[i].raw < k[y].raw)) y = i; }
          if (y >= 0 && k[y].d <= 15 && z >= 0 && k[y].raw + 3 < k[z].raw) { c->away += far; if (c->away > 70) { if (k[y].raw + 9 < k[z].raw) x = y; else if (k[y].v != k[z].v) { x = -1; c->lost += 200; } } } else c->away = c->away > far ? c->away - far : 0; } else c->away = 0;
      if (x >= 0) { int doubt = 0, sure = c->away > 70; for (int i = 0; i < n; i++) if (i != x && (sure ? k[i].raw < k[x].raw + 3 : k[i].cost < k[x].cost + 9) && k[i].v != k[x].v && (k[i].road != k[x].road || k[x].road == 65535)) { doubt = 1; if (k[i].road == c->road && k[i].v == c->limit) held = 1; }
          if (doubt && k[x].road == c->road && k[x].v == c->limit) doubt = 0;
          if (doubt) x = held ? -2 : -1; }
      if (x == -2) c->lost = c->lost > 0 ? c->lost : 0;       /* two roads, and the one of before is still one of them */
      else if (x < 0) { c->lost += far; if (c->limit && c->lost > 120) no_sign(c, "no sure road"); c->newn = 0; if (!c->limit) snprintf(c->why, sizeof c->why, n ? "no sure road" : "no road here"); }
      else { c->lost = 0; if (k[x].road == c->road && c->road >= 0 && c->road != 65535) { c->limit = k[x].v; c->cls = k[x].cls; c->newn = 0; }
          else if (c->newn && c->newroad == k[x].road && c->newv == k[x].v) { c->road = k[x].road; c->limit = k[x].v; c->cls = k[x].cls; c->cc = k[x].cc; c->newn = 0; }
          else { c->newn = 1; c->newroad = k[x].road; c->newv = k[x].v; }
          if (!c->limit) snprintf(c->why, sizeof c->why, "no limit known here"); } }
    /* the camera: on the road of the car, ahead, and nearer with each position */
    { const CAM *cs = (const void *)(b->p + b->h[12]); int best = -1; double bd, range = c->speed * 18; range = range < 250 ? 250 : range > 900 ? 900 : range; bd = range;
      if (c->cam >= 0 && c->cam < (int)b->h[14]) bd = range + 60;
      int la7 = (int)lround(f.lat * 1e7), lo7 = (int)lround(f.lon * 1e7);
      for (int i = 0; i < (int)b->h[14]; i++) { if (abs(cs[i].a - la7) > 90000 || abs(cs[i].o - lo7) > 160000) continue; XY t = xy(cs[i].a * 1e-7, cs[i].o * 1e-7, f.lat, f.lon); double d = hypot(t.a, t.o), side, ahead, ang = turn_(atan2(t.o, t.a), c->course); ahead = d * cos(ang); side = fabs(d * sin(ang));
          if (ahead < 4 || d > range + (i == c->cam ? 60 : 0) || d >= bd + (i == c->cam ? 1 : 0)) continue;
          int mine = c->road >= 0 && c->road != 65535 && (cs[i].r[0] == c->road || cs[i].r[1] == c->road); if (mine ? ang > (d > 120 ? 0.75 : 1.1) && side > 25 : side > 18) continue;
          if (!mine && c->road >= 0 && c->road != 65535 && cs[i].r[0] != 65535 && d > 300) continue;
          best = i; bd = d; }
      c->cam = best; c->camd = best >= 0 ? bd : 0; c->camv = best >= 0 ? cs[best].v : 0; }
    return c->limit != was || c->cam != wasc || (c->cam >= 0 && (int)(c->camd / 10) != wasd) || c->road != wasr; }
