// libnacu14area (own feature 14): Yandex Navigator puts its marker by the free part of the cluster's picture only when that part CHANGES. This library
// lies over the CarPlay library of feature 06: it gives the cluster's display a few more view areas (the same picture, the free part a little different)
// and changes to one of them and back now and then. Works on the cable, over the hotspot, and through a dongle that hands the command on.
// Known receiver only (NAC 44.06.44.22), and only where feature 06 has put its three hooks: ours goes on top of them, one word each.
#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <link.h>
#include <pthread.h>
#include <time.h>
#include <unistd.h>
#include <sys/mman.h>
#ifndef CONF
#define CONF "/opt/nac-unchained/features/14-far-map/config"
#endif
#ifndef LOG
#define LOG "/tmp/nacu14-area.log"
#endif
typedef void *O;
static uintptr_t N;
#define F(off, ret, ...) ((ret (*)(__VA_ARGS__))(N + (off)))
#define get(d, k) F(0x76474, O, O, O)(d, k)                         /* dictionary, key */
#define num(d, k, e) F(0x8f5e8, int64_t, O, O, int *)(d, k, e)
#define setnum(d, k, v) F(0x8fe00, int, O, O, int64_t)(d, k, v)
#define setobj(d, k, v) F(0x76498, void, O, O, O)(d, k, v)
#define settext(d, k, t) F(0x8e604, int, O, O, const char *, int)(d, k, t, -1)
#define count(a) F(0x75d98, int, O)(a)
#define at(a, i) F(0x75e88, O, O, int)(a, i)
#define append(a, v) F(0x79da0, int, O, O)(a, v)
#define keep(o) F(0x75c38, O, O)(o)
#define drop(o) F(0x75c3c, void, O)(o)
#define newdict() F(0x763fc, O, O, int, O, O)(0, 0, (O)(N + 0x10370c), (O)(N + 0x103724))
#define newlist() F(0x75d40, O, O, int, O)(0, 0, (O)(N + 0x1036f8))
#define bytes(o, n) F(0x7f3b8, void *, O, uint32_t *, int)(o, n, 0)
#define object(b, n, e) F(0x80ab0, O, void *, uint32_t, int *)(b, n, e)
#define command(s, d) F(0x5bdc0, int, O, O, O, O)(s, d, 0, 0)
/* the functions used, as this receiver has them; the last three as 06 leaves them (ldr pc, [pc, #-4]; the address) */
static const uint32_t KNOWN[][3] = {
    {0x76474, 0xe52de004, 0xe24dd00c}, {0x8f5e8, 0xe92d43f0, 0xe3500000}, {0x8fe00, 0xe92d4ff0, 0xe2926080}, {0x8e604, 0xe3520000, 0xe92d4070},
    {0x75d98, 0xe52de004, 0xe24dd00c}, {0x75e88, 0xe52de004, 0xe24dd00c}, {0x79da0, 0xe92d43f8, 0xe2508000}, {0x7f3b8, 0xe92d4ff0, 0xe24ddf7d},
    {0x80ab0, 0xe92d4ff0, 0xe0809001}, {0x5bdc0, 0xe92d4030, 0xe1a0c000}, {0x8e5fc, 0, 0} };
#define HOOKED 0xe51ff004u
/* x, y, w, h added to the free part, from the smallest change to the biggest. MARKER_STEP=0: three times the second one while the navigator starts,
   then only the first, two rows, which the other navigators do not show */
static const int STEP[][4] = {{0, 2, 0, -2}, {0, 40, 0, -40}, {0, 0, 0, -20}, {-100, 0, 200, 0}, {-400, -40, 800, 40}};
#define STEPS ((int)(sizeof STEP / sizeof *STEP))
static O K[16];
static const char *const KN[] = {"displays", "type", "uuid", "viewAreas", "adjacentViewAreas", "safeArea", "originXPixels", "originYPixels", "widthPixels", "heightPixels", "streams", "params", "viewAreaIndex", "animationDurationMillis"};
enum {DISPLAYS, TYPE, UUID, AREAS, NEXTTO, SAFE, X, Y, W, H, STREAMS, PARAMS, INDEX, DURATION, KEYS};
static struct { int on, step, every, back, first; } c;
static struct { O s, uuid; int areas, out, k, sent, errs; uint32_t t0, next, seen; } st;
static int bad;                                                     /* sessions one after another that ended soon after our command */
static O uuid; static int areas;
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;

static uint32_t ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint32_t)t.tv_sec * 1000u + (uint32_t)(t.tv_nsec / 1000000); }
static int lines;
#define say(...) do { FILE *f_; if (lines < 600 && (f_ = fopen(LOG, lines++ ? "a" : "w"))) { uint32_t t_ = ms(); fprintf(f_, "%7u.%03u ", t_ / 1000, t_ % 1000); fprintf(f_, __VA_ARGS__); fputc('\n', f_); fclose(f_); } } while (0)
static int is(const char *l, const char *name, int lo, int hi, int *to) {       /* NAME=number, and nothing else than a blank after it */
    size_t n = strlen(name); int v = 0, k = 0;
    if (strncmp(l, name, n)) return 0;
    for (l += n; *l >= '0' && *l <= '9' && k < 6; l++, k++) v = v * 10 + *l - '0';
    if (!k || (*l && !strchr(" \t\r\n", *l)) || v < lo || v > hi) return 0;
    *to = v; return 1;
}
static void conf(void) {
    char l[256]; FILE *f = fopen(CONF, "r");
    c.on = 0; c.step = 0; c.every = 10; c.back = 700; c.first = 2000;
    if (!f) return;
    while (fgets(l, sizeof l, f)) {
        (void)(is(l, "MARKER=", 0, 1, &c.on) || is(l, "MARKER_STEP=", 0, STEPS, &c.step) || is(l, "MARKER_EVERY=", 3, 3600, &c.every));
    }
    fclose(f);
}
static int one(O a) { return a ? count(a) : 0; }
static O twin(O o) { uint32_t n = 0; int e = 0; O r = 0; void *b = bytes(o, &n); if (b) { r = object(b, n, &e); free(b); } return r; }
static O others(int me, int n) {        /* never empty: the iPhone ends the session at an empty list */
    int i; O l = newlist(), h = newdict();
    for (i = 0; l && h && i < n; i++) if (i != me) { setnum(h, K[INDEX], i); append(l, get(h, K[INDEX])); }
    if (h) drop(h);
    return l;
}
static void add(O info) {
    int i, j, e = 0, n; O ds = get(info, K[DISPLAYS]);
    for (i = 0, n = one(ds); i < n; i++) {
        O d = at(ds, i), l, was, v, near; int64_t x, y, w, h, vw, vh; int a = 1;
        if (!d || num(d, K[TYPE], &e) != 111) continue;
        was = get(d, K[AREAS]); if (one(was) != 1 || !get(d, K[UUID])) { say("info: the cluster has not the one view area we know, left as it is"); return; }
        v = get(at(was, 0), K[SAFE]); if (!v) { say("info: no free part, left as it is"); return; }
        x = num(v, K[X], &e); y = num(v, K[Y], &e); w = num(v, K[W], &e); h = num(v, K[H], &e); vw = num(at(was, 0), K[W], &e); vh = num(at(was, 0), K[H], &e);
        if (!(l = newlist())) return;
        append(l, at(was, 0));
        for (j = 0; j < STEPS; j++) {
            const int *s = STEP[j]; O t, u; int64_t nx = x + s[0], ny = y + s[1], nw = w + s[2], nh = h + s[3];
            if (nx < 0 || ny < 0 || nw < 2 || nh < 2 || nx + nw > vw || ny + nh > vh) { nx = x; ny = y + (h > 40 ? 2 : 0); nw = w; nh = h - (h > 40 ? 2 : 0); }
            if (!(t = twin(at(was, 0)))) break;
            u = get(t, K[SAFE]); setnum(u, K[X], nx); setnum(u, K[Y], ny); setnum(u, K[W], nw); setnum(u, K[H], nh);
            append(l, t); drop(t); a++;
        }
        near = others(0, a);
        if (a != STEPS + 1 || count(l) != a || !near || count(near) != a - 1) { say("info: !! the view areas could not be made, left as it is"); if (near) drop(near); drop(l); return; }
        setobj(d, K[AREAS], l); setobj(d, K[NEXTTO], near); drop(l); drop(near);
        uuid = keep(get(d, K[UUID])); areas = a;                    /* the one of before is left where it is: another thread may still read it */
        say("info: the cluster's free part %d,%d %dx%d has %d neighbours now", (int)x, (int)y, (int)w, (int)h, a - 1);
        return;
    }
}
static int area(O s, int to) {
    int e = -1; O m = newdict(), p = newdict(), l = others(to, st.areas), t = F(0x765b4, O, O, const void *, int, uint32_t, int)(0, "updateViewArea", 14, 0x08000100, 0), k = K[TYPE];
    if (m && p && l && t) {
        setobj(p, K[UUID], st.uuid); setnum(p, K[INDEX], to); setnum(p, K[DURATION], 0); setobj(p, K[NEXTTO], l);
        setobj(m, k, t); setobj(m, K[PARAMS], p); e = command(s, m);
    }
    if (t) drop(t);
    if (l) drop(l);
    if (p) drop(p);
    if (m) drop(m);
    return e;
}
typedef O (*info_f)(O, O, int *); typedef int (*setup_f)(O, O, O *); typedef void (*tick_f)(O);
static info_f info_was; static setup_f setup_was; static tick_f tick_was;
static O info_h(O a, O b, int *e) {
    O d = info_was(a, b, e);
    if (d) { pthread_mutex_lock(&mu); conf(); uuid = 0; areas = 0; if (c.on && bad < 3) add(d); else say(c.on ? "off until the next start: three sessions ended soon after our command" : "switched off"); pthread_mutex_unlock(&mu); }
    return d;
}
static int setup_h(O s, O q, O *r) {
    int i, n, x = 0, e = setup_was(s, q, r); O l = q ? get(q, K[STREAMS]) : 0;
    pthread_mutex_lock(&mu);
    if (!l) { if (st.s && st.sent && st.seen - st.t0 < 20000) { bad++; say("the session before ended %u ms after the cluster's stream began (%d in a row)", st.seen - st.t0, bad); } else if (st.s) bad = 0; st.s = 0; }
    else if (!e && uuid) for (i = 0, n = count(l); i < n; i++) if (num(at(l, i), K[TYPE], &x) == 111) {
        memset(&st, 0, sizeof st); st.s = s; st.uuid = uuid; st.areas = areas; st.t0 = st.seen = ms(); st.next = st.t0 + c.first; say("the cluster's stream begins"); }
    pthread_mutex_unlock(&mu);
    return e;
}
static void tick_h(O s) {
    if (s && s == st.s) {
        pthread_mutex_lock(&mu);
        if (s == st.s) {
            uint32_t t = st.seen = ms();
            if ((int32_t)(t - st.next) >= 0 && st.errs < 20) {
                int to = st.out ? 0 : c.step ? c.step : st.k < 3 ? 2 : 1, e = area(s, to);
                if (e) { st.errs++; st.next = t + 1000; say("the command was not taken: %d", e); }
                else { st.sent++; if (st.out) { st.out = 0; st.k++; st.next = t + c.every * 1000u; } else { st.out = 1; st.next = t + c.back; } if (st.sent < 200) say("area %d", to); }
            }
        }
        pthread_mutex_unlock(&mu);
    }
    tick_was(s);
}
static int look(struct dl_phdr_info *i, size_t n, void *d) { (void)n; (void)d; if (i->dlpi_name && strstr(i->dlpi_name, "libNmeCarPlay.so")) N = i->dlpi_addr; return N != 0; }
static int word(uint32_t off, void *to, void **was) {
    uint32_t *w = (uint32_t *)(N + off + 4), p = (uint32_t)w & ~4095u;
    if (mprotect((void *)p, 4096, PROT_READ | PROT_WRITE | PROT_EXEC)) return -1;
    *was = (void *)*w; __sync_synchronize(); *w = (uint32_t)to; __sync_synchronize();
    return 0;
}
static void *wait_for(void *u) {
    static const uint32_t H3[] = {0x51d38, 0x5cd44, 0x56aa4}; int i, n; unsigned k; (void)u;
    for (i = 0; i < 600; i++) {
        if (!N) dl_iterate_phdr(look, 0);
        if (N) { for (n = 0, k = 0; k < 3; k++) n += *(volatile uint32_t *)(N + H3[k]) == HOOKED; if (n == 3) break; }
        usleep(200000);
    }
    if (i == 600) { say("feature 06 has not hooked the CarPlay library: nothing done"); return 0; }
    sleep(1);
    for (k = 0; KNOWN[k][1]; k++) if (((uint32_t *)(N + KNOWN[k][0]))[0] != KNOWN[k][1] || ((uint32_t *)(N + KNOWN[k][0]))[1] != KNOWN[k][2]) { say("another CarPlay library (%x): nothing done", KNOWN[k][0]); return 0; }
    for (k = 0; k < KEYS; k++) if (!(K[k] = F(0x765b4, O, O, const void *, int, uint32_t, int)(0, KN[k], (int)strlen(KN[k]), 0x08000100, 0))) { say("no memory: nothing done"); return 0; }
    /* our functions must be ready to call the ones of before when the word changes */
    info_was = (info_f)((uint32_t *)(N + H3[0]))[1]; setup_was = (setup_f)((uint32_t *)(N + H3[1]))[1]; tick_was = (tick_f)((uint32_t *)(N + H3[2]))[1]; __sync_synchronize();
    { void *x; if (word(H3[2], tick_h, &x) || word(H3[1], setup_h, &x) || word(H3[0], info_h, &x)) say("!! not all three places could be written"); }
    conf(); say("libnacu14area 2: ready (MARKER=%d, step %d, every %d s)", c.on, c.step, c.every);
    return 0;
}
__attribute__((constructor)) static void begin(void) {
    char n[64]; int k = (int)readlink("/proc/self/exe", n, sizeof n - 1); pthread_t t; pthread_attr_t a;
    if (k < 0) k = 0;
    n[k] = 0;
#ifndef ANYPROG
    if (!strstr(n, "conn_DigitalIPodOut")) return;
#endif
    if (access(CONF, R_OK)) return;
    pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED); pthread_attr_setstacksize(&a, 65536);
    pthread_create(&t, &a, wait_for, 0); pthread_attr_destroy(&a);
}
