/* nacu14-view (nacu06-view before release 2.1): stands between the picture decoders of feature 06 and its map program. A picture of up to 800x480 goes through untouched (the
   same file under a second name, no copy). A bigger one of the iPhone is cut and made smaller into 800x480, moved so that the car marker comes
   to the same place of the cluster's map with every navigator, with a route and without one, on the full map and on the small one.
     nacu14-view SRC DST TURNS NAV LOG NUMBERS MAPLOG            (all but NUMBERS in /tmp, only memory; writes DST and LOG)
   NUMBERS (the file numbers of the feature, read again when it changes):
     width W                          so many columns of the iPhone's picture are made 800
     full TOP HEIGHT PLACE            the cut CARPLAY_CROP_FULL (its row and height) and where in it the marker has to be, in thousandths from above
     window ... / popup ...           the same for CARPLAY_CROP_WINDOW and _POPUP
     app X Y XR YR NAME               the marker in the iPhone's picture without a route (X Y) and with one (XR YR); NAME as the iPhone gives it,
                                      * = any other app
     after X Y NAME                   the same after a route has ended, until the iPhone connects anew, for an app that then stands elsewhere
   NAV: which app the iPhone navigates with (libnacu06cpname, libnacu02trkp). It tells that only with a route, so without one it is taken to be the
   last one that had a route; its name is kept over a restart in NUMBERS.last. The picture itself is never looked at for the marker.
   MAPLOG: the map program's log, for the view the cluster shows now.
   Header of a frame file (u32): 0 magic, 1 version 2, 2 sequence (odd while written), 3 w, 4 h, 5 stride, 6 chroma stride, 7 8 9 Y U V of the
   picture, 10 its buffer, 11 buffers, 12 number, 13 pid, 14 15 time in ns, 16.. 48.. 80.. the same of each buffer (the colours are NV12: U and V
   side by side from U on), 112 a session, 113 range */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <setjmp.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#ifdef __ARM_NEON
#include <arm_neon.h>
#endif
enum { MAGIC = 893600078, OW = 800, OH = 480, NB = 4, BUF = 577536, OSIZE = 4096 + NB * BUF };
static const char *src, *dst, *turns, *navf, *logf, *numf, *mapf; static char own[200], tmp[200], lastf[220], lastn[64];
static volatile uint32_t *s, *o; static size_t smap; static struct stat sst; static int CW, NW;     /* columns made 800 now, and by the numbers */
static struct { int top, h, at; } views[3]; static struct { int x[3], y[3]; char name[64]; } apps[24]; static int napps; static const char *VN[3] = { "full", "window", "popup" };
static sigjmp_buf jb; static volatile sig_atomic_t armed; static volatile sig_atomic_t bye;
static uint8_t row[2 * 1920 + 32];
static void sig(int n) { if (n == SIGBUS) { if (armed) { armed = 0; siglongjmp(jb, 1); } _exit(3); } bye = 1; }
static uint64_t busy(void) { struct timespec t; clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t); return t.tv_sec * 1000000000ull + t.tv_nsec; }
static uint64_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000ull + t.tv_nsec; }
static void say(const char *f, ...) { static int lines; va_list a; struct stat st; FILE *l; if (!stat(logf, &st) && st.st_size > 200000) { if (truncate(logf, 0)) return; }
    l = fopen(logf, "a"); if (!l) return; fprintf(l, "%.3f ", now() / 1e9); va_start(a, f); vfprintf(l, f, a); va_end(a); fputc('\n', l); fclose(l); lines++; }
/* the phone's route, as the map program reads it: "status 0" with a living pid (0: ipod-player's own file); the end counts after 3 s */
static int route_now(int on) { static int shown; static uint64_t gone; char b[1500], *p; int f = open(turns, O_RDONLY | O_CLOEXEC), n, r = 0; long pid = -1; char q[40];
    if (f >= 0) { n = read(f, b, sizeof b - 1); close(f); if (n > 0) { b[n] = 0;
        p = strstr(b, "\npid "); if (p) pid = atol(p + 5); p = strstr(b, "\nstatus "); r = p && p[8] == '0' && (p[9] == '\n' || p[9] == 0);
        if (r && pid > 0) { snprintf(q, sizeof q, "/proc/%ld", pid); r = !access(q, F_OK); } } }
    if (r || on) { shown = 1; gone = 0; } else if (shown) { uint64_t t = now(); if (!gone) gone = t; else if (t - gone > 3000000000ull) { shown = 0; gone = 0; } }
    return shown; }
/* the app the iPhone navigates with, or the last one that had a route: its line of the numbers. *on = it has a route and the marker stands where it
   stands with one: from the first count of manoeuvres on (a route only looked at has none), at once with an app that tells no manoeuvres.
   *after = its route has ended since the iPhone connected */
static int app_now(int *on, int *after) { static long rode; static char rodeapp[64]; char b[260], *p, *nm = lastn; int f = open(navf, O_RDONLY | O_CLOEXEC), n = 0, any = 0, st = 0, gd = -1, cnt = 1; long pid = 0; char q[40]; *on = *after = 0;
    if (f >= 0) { n = read(f, b, sizeof b - 1); close(f); }
    if (n > 4 && !memcmp(b, "app ", 4)) { b[n] = 0;
        p = strstr(b, "\npid "); if (p) pid = atol(p + 5);
        p = strstr(b, "\nstate "); if (p) st = atoi(p + 7);
        p = strstr(b, "\nguides "); if (p) gd = atoi(p + 8);
        p = strstr(b, "\nturns "); if (p) cnt = atoi(p + 7);
        if (st > 0 && pid > 0 && (gd == 0 || cnt > 0)) { snprintf(q, sizeof q, "/proc/%ld", pid); *on = !access(q, F_OK); }
        p = strchr(b, '\n'); if (p) *p = 0;
        if (b[4]) { nm = b + 4; if (strlen(nm) < sizeof lastn && strcmp(nm, lastn)) { char t[230]; strcpy(lastn, nm); snprintf(t, sizeof t, "%s.n", lastf); f = open(t, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
            if (f >= 0) { n = write(f, lastn, strlen(lastn)); close(f); if (n == (int)strlen(lastn)) rename(t, lastf); else unlink(t); } say("the navigator with a route: %s", lastn); } }
        if (*on) { rode = pid; snprintf(rodeapp, sizeof rodeapp, "%s", nm); } else *after = pid > 0 && rode == pid && !strcmp(rodeapp, nm); }
    for (int i = 0; i < napps; i++) if (!strcmp(apps[i].name, "*")) any = i;
    for (int i = 0; i < napps; i++) if (!strcmp(apps[i].name, nm)) return i;
    return any; }
/* the numbers; a line we do not understand is left out and told of; 0 = nothing usable, the old ones stay */
static int numbers(void) { static struct stat was; struct stat a; FILE *f; char l[300]; int w = 0, vs = 0, n = 0, star = 0; __typeof__(views) v2; __typeof__(apps) a2;
    if (stat(numf, &a) || (a.st_mtime == was.st_mtime && a.st_ino == was.st_ino && a.st_size == was.st_size)) return 0;
    was = a; f = fopen(numf, "r"); if (!f) return 0;
    memset(v2, 0, sizeof v2); memset(a2, 0, sizeof a2);
    while (fgets(l, sizeof l, f)) { int t, h, at, x, y, xr, yr, k = 0, ok = 0; char nm[8]; l[strcspn(l, "\r\n")] = 0; if (!l[0] || l[0] == '#') continue;
        if (sscanf(l, "width %d", &t) == 1 && t >= OW && t <= 1440) { w = t & ~15; ok = 1; }
        else if (sscanf(l, "app %d %d %d %d %n", &x, &y, &xr, &yr, &k) == 4 && k && l[k] && strlen(l + k) < sizeof a2[0].name && n < 24) { a2[n].x[0] = x; a2[n].y[0] = y; a2[n].x[1] = xr; a2[n].y[1] = yr; a2[n].x[2] = x; a2[n].y[2] = y; strcpy(a2[n].name, l + k); star |= !strcmp(l + k, "*"); n++; ok = 1; }
        else if (sscanf(l, "after %d %d %n", &x, &y, &k) == 2 && k && l[k]) { for (int i = 0; i < n; i++) if (!strcmp(a2[i].name, l + k)) { a2[i].x[2] = x; a2[i].y[2] = y; ok = 1; } }
        else if (sscanf(l, "%7s %d %d %d", nm, &t, &h, &at) == 4 && t >= 0 && h > 0 && t + h <= OH && at >= 0 && at <= 1000) for (int i = 0; i < 3; i++) if (!strcmp(nm, VN[i])) { v2[i].top = t; v2[i].h = h; v2[i].at = at; vs |= 1 << i; ok = 1; }
        if (!ok) say("!! the numbers: a line left out: %s", l); }
    fclose(f); if (!w || vs != 7 || !star) { say("!! the numbers: width, full, window, popup and app ... * are needed - not taken"); return 0; }
    NW = CW = w; memcpy(views, v2, sizeof views); memcpy(apps, a2, sizeof apps); napps = n; say("the numbers: %d columns, %d apps", NW, n); return 1; }
/* the view of the cluster's map now, from the map program's log (only its new lines are read) */
static int view_now(void) { static int view; static off_t at; static ino_t ino; struct stat a; char b[4097]; int f = open(mapf, O_RDONLY | O_CLOEXEC); ssize_t n; if (f < 0) return view;
    if (!fstat(f, &a)) { if (a.st_ino != ino || a.st_size < at) { ino = a.st_ino; at = 0; }
        while (at < a.st_size && (n = pread(f, b, 4096, at)) > 0) { char *p = b, *e; b[n] = 0; for (ssize_t i = 0; i < n; i++) if (!b[i]) b[i] = ' ';
            e = strrchr(b, '\n'); if (e) { *e = 0; n = e + 1 - b; } else if (n < 4096) break;     /* the last line is not whole yet */
            while ((p = strstr(p, "view now: "))) { p += 10; for (int i = 0; i < 3; i++) if (!strncmp(p, VN[i], strlen(VN[i]))) view = i; }
            at += n; } }
    close(f); return view; }
static int own_file(void) { int f; if (o) return 1; unlink(own); f = open(own, O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC, 0644); if (f < 0) return 0;
    if (ftruncate(f, OSIZE)) { close(f); unlink(own); return 0; }
    o = mmap(0, OSIZE, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0); close(f); if (o == MAP_FAILED) { o = 0; unlink(own); return 0; }
    for (int i = 0; i < NB; i++) { uint32_t y = 4096 + i * BUF; o[16 + i] = y; o[48 + i] = y + OW * OH; o[80 + i] = y + OW * OH * 5 / 4;
        memset((char *)o + y, 16, OW * OH); memset((char *)o + y + OW * OH, 128, OW * OH / 2); }
    o[1] = 2; o[3] = OW; o[4] = OH; o[5] = OW; o[6] = OW / 2; o[7] = o[16]; o[8] = o[48]; o[9] = o[80]; o[11] = NB; o[13] = getpid(); return 1; }
/* the second name DST onto FILE */
static int name(const char *file) { struct stat a, b; if (stat(file, &a)) return 0; if (!stat(dst, &b) && a.st_ino == b.st_ino && a.st_dev == b.st_dev) return 1;
    unlink(tmp); if (link(file, tmp)) return 0; if (rename(tmp, dst)) { unlink(tmp); return 0; } return 1; }
/* where the columns come from: for each 8 of the result the first source column and the places and weights in the 16 bytes from there */
static struct { uint16_t from; uint8_t a[8], b[8], g[8]; } cy[OW / 8], cc[OW / 8]; static int cfor;
static void columns(void) { if (cfor == CW) return; cfor = CW;
    for (int c = 0; c < 2; c++) { int cw = CW >> c, dw = OW >> c, per = 8 >> c; uint32_t step = ((uint32_t)cw << 16) / dw; int32_t p = (int32_t)(step >> 1) - 32768;
        for (int x = 0; x < dw; x++, p += step) { int32_t q = p < 0 ? 0 : p; int k = q >> 16, g = (q >> 8) & 255, i = x / per, j = x % per; __typeof__(cy[0]) *t = c ? &cc[i] : &cy[i]; if (k > cw - 2) { k = cw - 2; g = 255; }
            if (!j) t->from = k < cw - (16 >> c) ? k : cw - (16 >> c);     /* 16 bytes are read from there */
            k -= t->from; if (!c) { t->a[j] = k; t->b[j] = k + 1; t->g[j] = g; } else for (int z = 0; z < 2; z++) { t->a[2 * j + z] = 2 * k + z; t->b[2 * j + z] = 2 * k + 2 + z; t->g[2 * j + z] = g; } } } }
/* one plane: N bytes of a row blended from two rows, then 800 bytes of the result from them. The rows above and below the picture are black */
static void plane(const uint8_t *in, int st, int sh, int n, int32_t p, int chroma, uint8_t *out, int dh, int black) { uint32_t step = ((uint32_t)CW << 16) / OW; const __typeof__(cy[0]) *t = chroma ? cc : cy;
    for (int y = 0; y < dh; y++, p += step, out += OW) { int r = p >> 16, f = (p >> 8) & 255; const uint8_t *a, *b, *w = row; if (r < -1 || r > sh - 1) { memset(out, black, OW); continue; }
        a = in + (size_t)(r < 0 ? 0 : r) * st; b = in + (size_t)(r + 1 < sh ? r + 1 : sh - 1) * st;
#ifdef __ARM_NEON
        { uint8x8_t g = vdup_n_u8(f ? 256 - f : 255), h = vdup_n_u8(f); if (f < 2) w = a; else for (int x = 0; x < n; x += 16) { uint8x16_t u = vld1q_u8(a + x), v = vld1q_u8(b + x);
            __builtin_prefetch(a + x + 128); vst1q_u8(row + x, vcombine_u8(vrshrn_n_u16(vmlal_u8(vmull_u8(vget_low_u8(u), g), vget_low_u8(v), h), 8), vrshrn_n_u16(vmlal_u8(vmull_u8(vget_high_u8(u), g), vget_high_u8(v), h), 8))); }
          for (int x = 0; x < OW / 8; x++) { uint8x16_t q = vld1q_u8(w + (t[x].from << chroma)); uint8x8x2_t k = {{ vget_low_u8(q), vget_high_u8(q) }}; uint8x8_t e = vld1_u8(t[x].g); uint16x8_t z;
            uint8x8_t l = vtbl2_u8(k, vld1_u8(t[x].a)), m = vtbl2_u8(k, vld1_u8(t[x].b)); z = vaddq_u16(vshll_n_u8(l, 8), vmull_u8(m, e)); z = vsubq_u16(z, vmull_u8(l, e)); vst1_u8(out + 8 * x, vqrshrn_n_u16(z, 8)); } }
#else
        for (int x = 0; x < n; x++) row[x] = (a[x] * (256 - f) + b[x] * f + 128) >> 8;
        for (int x = 0; x < OW; x++) { const uint8_t *k = w + (t[x / 8].from << chroma); int g = t[x / 8].g[x % 8], z = (k[t[x / 8].a[x % 8]] * (256 - g) + k[t[x / 8].b[x % 8]] * g + 128) >> 8; out[x] = z > 255 ? 255 : z; }
#endif
    } }
/* the picture from the column X0 and the row Y0 on (Y0 may lie above it) */
static int shrink(uint32_t seq, int x0, int y0) { uint32_t w = s[3], h = s[4], st = s[5], cs = s[6], y = s[7], u = s[8]; uint32_t b = (o[10] + 1) % NB; uint8_t *base = (uint8_t *)o; int32_t half = (int32_t)((((uint32_t)CW << 16) / OW) >> 1) - 32768;
    if (w > 1920 || h > 1080 || st < w || cs != st / 2 || (uint64_t)y + (uint64_t)st * h > smap || u != y + st * h || (uint64_t)u + (uint64_t)st * (h / 2) > smap) return 0;
    columns(); plane((uint8_t *)s + y + x0, st, h, CW, half + y0 * 65536, 0, base + o[16 + b], OH, 16); plane((uint8_t *)s + u + x0, st, h / 2, CW, half + y0 / 2 * 65536, 1, base + o[48 + b], OH / 2, 128);
    __sync_synchronize(); if (s[2] != seq && (s[10] == b || s[2] - seq > 2 * (NB - 2))) return 0;     /* the decoder was already back at this picture */
    o[2]++; __sync_synchronize(); o[7] = o[16 + b]; o[8] = o[48 + b]; o[9] = o[80 + b]; o[10] = b; o[12]++; o[14] = s[14]; o[15] = s[15]; o[112] = s[112]; o[113] = s[113]; o[0] = MAGIC;
    __sync_synchronize(); o[2]++; return 1; }
/* the first column and row, so that the marker of the app comes to its place in the view; never beyond the picture as far as the view shows it */
static void place(int mx, int my, int view, int *x0, int *y0) { int w = s[3], h = s[4], a, b;
    CW = NW; if (2 * mx < NW) { CW = 2 * mx & ~15; if (CW < OW) CW = OW; }     /* a marker with too little map to its left: a little closer, so that it is in the middle */
    *x0 = mx - CW / 2; if (*x0 > w - CW) *x0 = w - CW; if (*x0 < 0) *x0 = 0;
    *y0 = my - (views[view].top + views[view].h * views[view].at / 1000) * CW / OW; a = -(views[view].top * CW / OW); b = h - ((views[view].top + views[view].h) * CW + OW - 1) / OW;
    if (*y0 > b) *y0 = b; if (*y0 < a) *y0 = a; *x0 &= ~1; *y0 &= ~1; }
static void map_src(void) { struct stat a; int f; if (s) { munmap((void *)s, smap); s = 0; } memset(&sst, 0, sizeof sst); f = open(src, O_RDONLY | O_CLOEXEC); if (f < 0) return;
    if (!fstat(f, &a) && a.st_size >= 4096) { smap = a.st_size; s = mmap(0, smap, PROT_READ, MAP_SHARED, f, 0); if (s == MAP_FAILED) s = 0; else sst = a; } close(f); }
int main(int c, char **v) { uint32_t last = 0, n = 0; int mode = 0, x0 = -1, y0 = -1, route = 0, app = 0, view = 0, fresh = 0, cw = 0; uint64_t tr = 0, tn = 0, tl = 0, spent = 0, cpu = 0; struct stat a; struct sigaction sa;
    if (c < 8) { fprintf(stderr, "usage: %s SRC DST TURNS NAV LOG NUMBERS MAPLOG\n", v[0]); return 2; }
    src = v[1]; dst = v[2]; turns = v[3]; navf = v[4]; logf = v[5]; numf = v[6]; mapf = v[7]; if (strlen(dst) > 180) return 2;
    snprintf(own, sizeof own, "%s.own", dst); snprintf(lastf, sizeof lastf, "%.200s.last", numf); { int f = open(lastf, O_RDONLY | O_CLOEXEC), k = f < 0 ? 0 : read(f, lastn, sizeof lastn - 1); if (f >= 0) close(f); lastn[k > 0 ? k : 0] = 0; } snprintf(tmp, sizeof tmp, "%s.n", dst);
    memset(&sa, 0, sizeof sa); sa.sa_handler = sig; sigaction(SIGTERM, &sa, 0); sigaction(SIGINT, &sa, 0); sa.sa_flags = SA_NODEFER; sigaction(SIGBUS, &sa, 0);
    say("started"); if (!numbers()) { say("!! no numbers in %s: the built-in ones, one place for every app", numf);
        NW = CW = 1024; views[0].top = 94; views[0].h = 314; views[0].at = 760; views[1].top = views[2].top = 24; views[1].h = views[2].h = 370; views[1].at = views[2].at = 835;
        apps[0].x[0] = apps[0].x[2] = 600; apps[0].x[1] = 777; apps[0].y[0] = apps[0].y[1] = apps[0].y[2] = 450; strcpy(apps[0].name, "*"); napps = 1; }
    if (sigsetjmp(jb, 1)) { say("the decoder's file was cut short while read"); if (s) munmap((void *)s, smap); s = 0; last = 0; }
    while (!bye) { int big; uint32_t q; armed = 0;
        if (stat(src, &a)) { if (s || mode != 3) { if (s) munmap((void *)s, smap); s = 0; unlink(dst); mode = 3; last = 0; } usleep(100000); continue; }
        if (!s || a.st_ino != sst.st_ino || a.st_dev != sst.st_dev || a.st_size != sst.st_size) { map_src(); last = 0; if (!s) { usleep(50000); continue; } }
        armed = 1; q = s[2]; big = s[0] == MAGIC && s[1] == 2 && (s[3] > OW || s[4] > OH) && s[3] >= (uint32_t)CW && !(q & 1);
        if (s[0] == MAGIC && (q & 1)) { usleep(500); continue; }        /* being written just now */
        if (!big) { if (name(src)) { if (mode != 1) say("the picture %ux%u goes through as it is", s[3], s[4]); mode = 1; } last = 0; usleep(100000); continue; }
        if (!own_file()) { say("!! no file of our own: %s", strerror(errno)); usleep(1000000); continue; }
        if (now() - tr > 100000000ull) { int on, r, p, w, k, after, nx, ny; tr = now(); if (tr - tn > 2000000000ull) { tn = tr; numbers(); } p = app_now(&on, &after); r = route_now(on); k = r ? 1 : after ? 2 : 0; w = view_now();
            place(apps[p].x[k], apps[p].y[k], w, &nx, &ny);
            if (nx != x0 || ny != y0 || CW != cw) { x0 = nx; y0 = ny; cw = CW; fresh = 1; }
            if (p != app || k != route || w != view || fresh == 1) { say("%s, %s, %s: the part from column %d, row %d", apps[p].name, k == 1 ? "a route" : k ? "after a route" : "no route", VN[w], x0, y0); app = p; route = k; view = w; fresh = 2; } }
        q = s[2]; if (q & 1) continue;
        if (q != last || fresh) { uint64_t t0 = now(), c0 = busy();
            if (shrink(q, x0, y0)) { fresh = 0; last = q; spent += now() - t0; cpu += busy() - c0; n++;
                if (mode != 2 && name(own)) { say("the picture %ux%u is made smaller", s[3], s[4]); mode = 2; } } else { last = q; fresh = 0; } }
        else if (o[112] != s[112]) { o[2]++; __sync_synchronize(); o[112] = s[112]; __sync_synchronize(); o[2]++; }
        if (now() - tl > 60000000000ull) { if (tl) say("%u pictures, %.1f ms each, of them at work %.1f", n, n ? spent / 1e6 / n : 0.0, n ? cpu / 1e6 / n : 0.0); tl = now(); n = 0; spent = cpu = 0; }
        usleep(6000); }
    say("stopped"); if (mode != 2 && !stat(src, &a)) name(src); unlink(own); return 0; }
/* after a stop with a big picture DST stays our last, silent file: the map program lets go of a file only when it is silent for 2 s, the
   decoder's living big one under this name would hold it for good (seen in the car 28.12: a corner of the picture without the marker) */
