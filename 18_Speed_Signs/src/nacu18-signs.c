/* nacu18-signs: stands between the phone's map (feature 06, or 14 after it) and the map program of 06 and draws the speed limit and the camera ahead
   into a copy of each picture. The limit comes from our own base and the position of the NAC, never out of the picture or the phone.
     nacu18-signs BASE CONFIG SRC SRC2 DST MAPLOG LOG     SRC when it is there (the picture of 14), otherwise SRC2 (the one of 06)
     nacu18-signs --check BASE                            is the base whole?
     nacu18-signs --draw OUT W H LIMIT METRES TYPE SCALE  the two signs alone, for the tests (raw NV12 over grey)
   CarPlay only: its pictures are in the file (layout version 2). Android Auto's file (version 1) has nothing but addresses of the video memory, which we leave
   alone: it goes on untouched under our name, without a sign.
   Only reads from the NAC: two questions a second to the positioning service (GetData of org.genivi.positioning.EnhancedPosition), never starts it.
   Writes DST and LOG, both in the memory. The log names roads and limits, never a position.
   Whatever goes wrong here - no base, no position, a road that is not sure - the map goes on as it is, only without a sign.
   Header of a picture file: see nacu14-view.c of feature 14 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <setjmp.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>
#include "letters.h"
#include "match.h"
enum { MAGIC = 893600078, NB = 4, MAXW = 1920, MAXH = 1088 };
static const char *logf_ = "/dev/null"; static volatile sig_atomic_t bye, armed; static sigjmp_buf jb;
static void sig(int n) { if (n == SIGBUS) { if (armed) { armed = 0; siglongjmp(jb, 1); } _exit(3); } bye = 1; }
static uint64_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000ull + t.tv_nsec; }
static void say(const char *f, ...) { va_list a; struct stat st; FILE *l; if (!stat(logf_, &st) && st.st_size > 200000 && truncate(logf_, 0)) return;
    l = fopen(logf_, "a"); if (!l) return; fprintf(l, "%.3f ", now() / 1e9); va_start(a, f); vfprintf(l, f, a); va_end(a); fputc('\n', l); fclose(l); }

/* ---- the settings */
static struct conf { int signs, cameras, size, left, bottom; char metre[4]; } cfg = {1, 1, 100, 100, 100, "ru"};
static void settings(const char *file) { static struct stat was; struct stat a; FILE *f; char l[200]; struct conf n = {1, 1, 100, 100, 100, "ru"}; if (stat(file, &a) || (a.st_mtime == was.st_mtime && a.st_ino == was.st_ino && a.st_size == was.st_size)) return;
    f = fopen(file, "r"); if (!f) return; was = a;
    while (fgets(l, sizeof l, f)) { int v; if (sscanf(l, "SHOW=%d", &v) == 1) n.signs = v != 0; else if (sscanf(l, "CAMERAS=%d", &v) == 1) n.cameras = v != 0; else if (sscanf(l, "SIZE=%d", &v) == 1 && v >= 50 && v <= 200) n.size = v; else if (sscanf(l, "LEFT=%d", &v) == 1 && v >= 0 && v <= 2000) n.left = v; else if (sscanf(l, "BOTTOM=%d", &v) == 1 && v >= 0 && v <= 1000) n.bottom = v; else if (sscanf(l, "METRES=%3[a-z]", n.metre) == 1) ; }
    fclose(f); cfg = n; say("the settings: signs %d, cameras %d, size %d", cfg.signs, cfg.cameras, cfg.size); }

/* switched off or removed while it runs: until the next start of the NAC 06 still takes its picture from here, so the map goes on without signs */
static int gone(const char *file) { char p[300]; const char *e = strrchr(file, '/'); if (access(file, F_OK)) return 1; snprintf(p, sizeof p, "%.*sDISABLED", e ? (int)(e - file + 1) : 0, file); return !access(p, F_OK); }

/* ---- the position: a small D-Bus client, never waits */
static int bus = -1, bstep; static uint8_t in[65536]; static size_t nin; static uint32_t serial, asked; static uint64_t tbus, task, tgot; static int told = -1;
static void pad(uint8_t *b, size_t *n, int a) { while (*n % a) b[(*n)++] = 0; }
static void u32(uint8_t *b, size_t *n, uint32_t v) { pad(b, n, 4); memcpy(b + *n, &v, 4); *n += 4; }
static void str(uint8_t *b, size_t *n, const char *s) { u32(b, n, strlen(s)); strcpy((char *)b + *n, s); *n += strlen(s) + 1; }
static void field(uint8_t *b, size_t *n, int code, const char *sg, const char *s) { pad(b, n, 8); b[(*n)++] = code; b[(*n)++] = 1; b[(*n)++] = sg[0]; b[(*n)++] = 0; if (sg[0] == 'g') { b[(*n)++] = strlen(s); strcpy((char *)b + *n, s); *n += strlen(s) + 1; } else str(b, n, s); }
static int call(const char *dest, const char *path, const char *ifc, const char *m, const uint16_t *q, int nq) { uint8_t b[700]; size_t n = 0, body = nq ? 4 + 2 * nq : 0; uint32_t z;
    b[n++] = 'l'; b[n++] = 1; b[n++] = 2; b[n++] = 1; u32(b, &n, body); u32(b, &n, ++serial); u32(b, &n, 0);        /* 2: do not start the service */
    field(b, &n, 1, "o", path); field(b, &n, 2, "s", ifc); field(b, &n, 3, "s", m); field(b, &n, 6, "s", dest); if (nq) field(b, &n, 8, "g", "aq"); z = n - 16; memcpy(b + 12, &z, 4); pad(b, &n, 8);
    if (nq) { u32(b, &n, 2 * nq); memcpy(b + n, q, 2 * nq); n += 2 * nq; } return send(bus, b, n, MSG_NOSIGNAL | MSG_DONTWAIT) == (ssize_t)n; }
static void hang(const char *why) { if (bus >= 0) close(bus); bus = -1; bstep = 0; nin = 0; tbus = now(); if (told != 0) say("no positions: %s", why); told = 0; }
static uint32_t g32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
/* the answer a{qv}: the numbers by their code. 32 and 33 are latitude and longitude, 48 the speed, 50 the heading (read in the firmware's PositioningApp) */
static int answer(const uint8_t *b, size_t n, double *la, double *lo) { size_t p, e; int got = 0; if (n < 4) return 0; e = g32(b); p = 8; if (e > n - (n < 8 ? n : 8)) return 0; e += 8;
    while ((p = (p + 7) & ~7ul) + 5 <= e) { uint16_t k; double v; memcpy(&k, b + p, 2); p += 2; if (b[p] != 1 || b[p + 2]) return got == 3; char t = b[p + 1]; p += 3; if (t == 'd' || t == 't' || t == 'x') { p = (p + 7) & ~7ul; if (p + 8 > e) break; memcpy(&v, b + p, 8); p += 8; if (t == 'd' && k == 32) { *la = v; got |= 1; } if (t == 'd' && k == 33) { *lo = v; got |= 2; } }
        else if (t == 'u' || t == 'i' || t == 'b') p = ((p + 3) & ~3ul) + 4; else if (t == 'q' || t == 'n') p = ((p + 1) & ~1ul) + 2; else if (t == 'y') p++; else return got == 3; }
    return got == 3; }
/* 1 = a new position */
static int position(const char *sock, double *la, double *lo) { uint64_t t = now(); struct pollfd pf; ssize_t r; int fresh = 0;
    if (bus < 0) { struct sockaddr_un a = {AF_UNIX}; char h[80], id[20]; int n = 0; if (tbus && t - tbus < 5000000000ull) return 0; tbus = t; bus = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0); if (bus < 0) return 0;
        snprintf(a.sun_path, sizeof a.sun_path, "%s", sock); if (connect(bus, (void *)&a, sizeof a)) { hang("the bus does not answer"); return 0; }
        snprintf(id, sizeof id, "%u", getuid()); h[n++] = 0; n += sprintf(h + n, "AUTH EXTERNAL "); for (char *q = id; *q; q++) n += sprintf(h + n, "%02x", *q); n += sprintf(h + n, "\r\n"); if (send(bus, h, n, MSG_NOSIGNAL) != n) { hang("the bus does not listen"); return 0; } bstep = 1; nin = 0; }
    pf.fd = bus; pf.events = POLLIN; while (poll(&pf, 1, 0) > 0) { r = recv(bus, in + nin, sizeof in - nin, MSG_DONTWAIT); if (r <= 0) { if (r < 0 && (errno == EAGAIN || errno == EINTR)) break; hang("the bus has closed"); return 0; } nin += r; if (nin == sizeof in) break; }
    if (bstep == 1) { char *e = memmem(in, nin, "\r\n", 2); if (!e) { if (t - tbus > 5000000000ull) hang("the bus says nothing"); return 0; } if (memcmp(in, "OK ", 3)) { hang("the bus does not let us in"); return 0; }
        nin = 0; if (send(bus, "BEGIN\r\n", 7, MSG_NOSIGNAL) != 7 || !call("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "Hello", 0, 0)) { hang("the bus does not listen"); return 0; } bstep = 2; asked = 0; task = t; return 0; }
    while (nin >= 16) { uint32_t body = g32(in + 4), fl = g32(in + 12); uint64_t hd = 16 + (((uint64_t)fl + 7) & ~7ull), all = hd + body; uint32_t re = 0; if (in[0] != 'l' || all > sizeof in) { hang("words we do not understand"); return 0; } if (nin < all) break;
        for (size_t p = 16; p + 4 <= 16 + fl; ) { p = (p + 7) & ~7ul; if (p + 4 > 16 + fl) break; int code = in[p], sl = in[p + 1]; char y = in[p + 2]; p += 2 + sl + 1; if (y == 'u') { p = (p + 3) & ~3ul; if (p + 4 > 16 + fl) break; if (code == 5) re = g32(in + p); p += 4; } else if (y == 's' || y == 'o') { p = (p + 3) & ~3ul; if (p + 4 > 16 + fl) break; p += 5 + (uint64_t)g32(in + p); } else if (y == 'g') p += in[p] + 2; else break; }
        if (re && re == asked) { asked = 0; if (in[1] == 2) { double a = 0, o = 0; if (answer(in + hd, body, &a, &o)) { if (a >= 13 && a < 35 && o >= 47 && o < 60) { double z = a; a = o; o = z; }        /* in our countries the two cannot be taken for one another */
                    if (a > -90 && a < 90 && o > -180 && o < 180 && (a != 0 || o != 0)) { *la = a; *lo = o; fresh = 1; tgot = t; if (told != 1) say("positions come"); told = 1; } } }
            else if (told != 2) { say("the positioning service gives no answer yet"); told = 2; } }
        memmove(in, in + all, nin - all); nin -= all; }
    if (bstep == 2 && t - task > (asked ? 4000000000ull : 500000000ull)) { static const uint16_t q[] = {32, 33, 48, 50}; task = t; if (!call("org.genivi.positioning.EnhancedPosition", "/org/genivi/enhancedpositionservice", "org.genivi.positioning.EnhancedPosition", "GetData", q, 4)) { hang("the bus is full"); return 0; } asked = serial; }
    return fresh; }

/* ---- drawing: everything is made once in Y, U, V and how much it covers, and only laid over each picture */
enum { LW = 420, LH = 420 }; static uint8_t ly[LH][LW], la_[LH][LW], lu[LH / 2][LW / 2], lv[LH / 2][LW / 2], lc[LH / 2][LW / 2]; static int lw, lh;
static float fr[LH][LW], fg[LH][LW], fb[LH][LW], fa[LH][LW];
static void dot(int x, int y, float a, const int *c) { if (x < 0 || y < 0 || x >= LW || y >= LH || a <= 0) return; if (a > 1) a = 1; float o = fa[y][x], n = a + o * (1 - a); if (n <= 0) return; fr[y][x] = (c[0] * a + fr[y][x] * o * (1 - a)) / n; fg[y][x] = (c[1] * a + fg[y][x] * o * (1 - a)) / n; fb[y][x] = (c[2] * a + fb[y][x] * o * (1 - a)) / n; fa[y][x] = n; }
static float cl(float v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
static void disc(float cx, float cy, float r, const int *c, float a) { for (int y = (int)(cy - r - 2); y <= cy + r + 2; y++) for (int x = (int)(cx - r - 2); x <= cx + r + 2; x++) dot(x, y, a * cl(r + .5f - hypotf(x + .5f - cx, y + .5f - cy)), c); }
static void box(float x0, float y0, float x1, float y1, float r, const int *c, float a) { float mx = (x0 + x1) / 2, my = (y0 + y1) / 2, hx = (x1 - x0) / 2 - r, hy = (y1 - y0) / 2 - r; for (int y = (int)y0 - 1; y <= y1 + 1; y++) for (int x = (int)x0 - 1; x <= x1 + 1; x++) { float dx = fabsf(x + .5f - mx) - hx, dy = fabsf(y + .5f - my) - hy, d = hypotf(dx > 0 ? dx : 0, dy > 0 ? dy : 0) + ((dx > dy ? dx : dy) < 0 ? (dx > dy ? dx : dy) : 0) - r; dot(x, y, a * cl(.5f - d), c); } }
static int letter(int c) { for (unsigned i = 0; i < sizeof GL / sizeof *GL; i++) if (GL[i].c == c) return i; return -1; }
/* a line of text in the middle of CX, CY, its figures CAP high */
static float text(float cx, float cy, float cap, const uint16_t *t, const int *c, int draw) { float k = cap / GCAP, w = 0, x = cx; for (const uint16_t *p = t; *p; p++) { int g = letter(*p); w += *p == ' ' ? 40 * k : g < 0 ? 0 : GL[g].w * k; } if (!draw) return w; x -= w / 2;
    for (const uint16_t *p = t; *p; p++) { int g = letter(*p); if (*p == ' ') { x += 40 * k; continue; } if (g < 0) continue; int W = GL[g].w; const uint8_t *m = GM + GL[g].at; float top = cy + cap / 2 - GBASE * k;
        for (int y = (int)floorf(top); y < top + GH * k; y++) for (int q = (int)floorf(x); q < x + W * k; q++) { float s = 0; int n = 0; for (float v = (y - top) / k + .5f / k / 4; v < (y + 1 - top) / k; v += 1 / k / 4) for (float u = (q - x) / k + .5f / k / 4; u < (q + 1 - x) / k; u += 1 / k / 4) { int a = (int)floorf(u), b = (int)floorf(v); n++; if (a >= 0 && b >= 0 && a < W && b < GH) { int i = b * W + a; s += (i & 1 ? m[i / 2] >> 4 : m[i / 2] & 15) / 15.f; } } if (n) dot(q, y, s / n, c); }
        x += W * k; }
    return w; }
/* the sign, above it the camera; Z = points of the picture for one point of the cluster. The lower left corner is the one of the layer */
static void compose(int limit, int metres, int type, float full, float z) { static const int RED[] = {200, 20, 30}, WHITE[] = {255, 255, 255}, BLACK[] = {15, 15, 15}, DARK[] = {18, 20, 26}, AMBER[] = {255, 176, 0}, GREY[] = {70, 74, 84}; float r = 34 * z, pw = 118 * z, ph = 50 * z, W = (limit ? 2 * r : 0) + 8 * z, H = W;
    if (metres) { if (pw + 4 * z > W) W = pw + 4 * z; H += ph + 6 * z; } lw = ((int)ceilf(W) + 1) & ~1; lh = ((int)ceilf(H) + 1) & ~1; if (lw > LW) lw = LW; if (lh > LH) lh = LH; memset(fa, 0, sizeof fa); memset(la_, 0, sizeof la_); memset(lc, 0, sizeof lc);
    if (limit) { uint16_t t[4] = {0}; int n = 0; float cx = r + 4 * z, cy = lh - r - 4 * z; if (limit > 99) t[n++] = '0' + limit / 100; if (limit > 9) t[n++] = '0' + limit / 10 % 10; t[n++] = '0' + limit % 10; disc(cx, cy, r + 2 * z, DARK, .45f); disc(cx, cy, r, RED, 1); disc(cx, cy, r * .78f, WHITE, 1); text(cx, cy, r * (n < 3 ? .74f : .5f), t, BLACK, 1); }
    if (metres) { float x = 2 * z, y = 2 * z, q = z; uint16_t t[12]; char b[12]; int n = 0, show = metres >= 300 ? (metres + 25) / 50 * 50 : (metres + 5) / 10 * 10; snprintf(b, sizeof b, "%d", show); for (char *p = b; *p; p++) t[n++] = *p; t[n++] = ' '; t[n++] = strcmp(cfg.metre, "ru") ? 'm' : 1084; t[n] = 0;
        box(x, y, x + pw - 1, y + ph - 1, 9 * q, AMBER, 1); box(x + 2 * q, y + 2 * q, x + pw - 1 - 2 * q, y + ph - 1 - 2 * q, 7 * q, DARK, 1);
        box(x + 10 * q, y + 13 * q, x + 34 * q, y + 29 * q, 3 * q, WHITE, 1); for (int i = 0; i < 8 * q; i++) { float h = (2.5f + 4.5f * i / (8 * q)) * q; box((int)(x + 34 * q) + i, y + 21 * q - h, (int)(x + 34 * q) + i + 1, y + 21 * q + h, 0, WHITE, 1); } disc(x + 21 * q, y + 21 * q, 5 * q, DARK, 1); box(x + 20 * q, y + 29 * q, x + 24 * q, y + 35 * q, 0, WHITE, 1); if (type == 2) box(x + 12 * q, y + 37 * q, x + 32 * q, y + 40 * q, 1 * q, AMBER, 1);      /* a line below: average speed */
        { float s = 15 * q; while (s > 8 * q && text(0, 0, s, t, WHITE, 0) > 66 * q) s -= .5f * q; text(x + 79 * q, y + 21 * q, s, t, WHITE, 1); } box(x + 50 * q, y + 36 * q, x + 108 * q, y + 40 * q, 2 * q, GREY, 1); { float p = full > 0 ? metres / full : 0; p = p > 1 ? 1 : p; if (p > .07f) box(x + 50 * q, y + 36 * q, x + (50 + 58 * p) * q, y + 40 * q, 2 * q, AMBER, 1); } }
    for (int y = 0; y < lh; y++) for (int x = 0; x < lw; x++) { float R = fr[y][x], G = fg[y][x], B = fb[y][x]; la_[y][x] = (uint8_t)lroundf(fa[y][x] * 255); ly[y][x] = (uint8_t)lroundf(16 + (65.481f * R + 128.553f * G + 24.966f * B) / 255); }
    for (int y = 0; y < lh / 2; y++) for (int x = 0; x < lw / 2; x++) { float a = 0, R = 0, G = 0, B = 0; for (int i = 0; i < 4; i++) { int Y = 2 * y + i / 2, X = 2 * x + i % 2; float q = fa[Y][X]; a += q; R += fr[Y][X] * q; G += fg[Y][X] * q; B += fb[Y][X] * q; } if (a <= 0) continue; R /= a; G /= a; B /= a; lc[y][x] = (uint8_t)lroundf(a / 4 * 255); lu[y][x] = (uint8_t)lroundf(128 + (-37.797f * R - 74.203f * G + 112 * B) / 255); lv[y][x] = (uint8_t)lroundf(128 + (112 * R - 93.786f * G - 18.214f * B) / 255); } }
static uint8_t mix(uint8_t o, uint8_t n, int a) { return (o * (255 - a) + n * a + 127) / 255; }
static void lay(uint8_t *py, uint8_t *pc, int st, int w, int h, int x0, int y0) { x0 &= ~1; y0 &= ~1;
    for (int y = 0; y < lh; y++) { int Y = y0 + y; if (Y < 0 || Y >= h) continue; for (int x = 0; x < lw; x++) { int X = x0 + x, a = la_[y][x]; if (a && X >= 0 && X < w) py[Y * st + X] = mix(py[Y * st + X], ly[y][x], a); } }
    for (int y = 0; y < lh / 2; y++) { int Y = y0 / 2 + y; if (Y < 0 || Y >= h / 2) continue; for (int x = 0; x < lw / 2; x++) { int X = x0 / 2 + x, a = lc[y][x]; if (a && X >= 0 && X < w / 2) { uint8_t *q = pc + Y * st + 2 * X; q[0] = mix(q[0], lu[y][x], a); q[1] = mix(q[1], lv[y][x], a); } } } }

/* ---- which part of the picture the cluster shows now: the map program of 06 says it in its log */
static const char *VN[3] = {"full", "window", "popup"}; typedef struct { int x, y, w, h, dw; } CUT; static CUT cut[2][3], cur; static int view, curok;        /* cut[1 = CarPlay] */
static int cut4(const char *p, CUT *c) { CUT n = {0}; if (!p || sscanf(p, "%d,%d,%d,%d", &n.x, &n.y, &n.w, &n.h) != 4 || n.w < 50 || n.h < 50 || n.w > MAXW || n.h > MAXH) return 0; n.dw = 0; *c = n; return 1; }
static void mapline(const char *l) { const char *p; int v = -1; if ((p = strstr(l, "the map: "))) { char n[10] = ""; sscanf(p + 9, "%9[a-z]", n); for (int i = 0; i < 3; i++) if (!strcmp(n, VN[i])) v = i; if (v < 0 || strstr(l, "with a route")) return; const char *e = strstr(p, "CROP_"); CUT c; if (!e || !(e = strchr(e, '=')) || !cut4(e + 1, &c)) return; if ((e = strstr(l, "drawn "))) sscanf(e + 6, "%dx", &c.dw); cut[strstr(p, "CARPLAY_CROP") != 0][v] = c; return; }
    if ((p = strstr(l, "the cut for the view "))) { p += 21; for (int i = 0; i < 3; i++) if (!strncmp(p, VN[i], strlen(VN[i]))) v = i; if (v == view && (p = strchr(p, ':'))) { CUT c; if (cut4(p + 2, &c)) { c.dw = curok ? cur.dw : 0; cur = c; curok = 1; } } return; }
    p = strstr(l, "view now: "); if (p) p += 10; else if ((p = strstr(l, "(cluster view "))) p += 14; else if ((p = strstr(l, " cluster view: "))) p += 15; else return;
    for (int i = 0; i < 3; i++) if (!strncmp(p, VN[i], strlen(VN[i]))) v = i; if (v < 0) return; if (v != view) curok = 0; view = v; if ((p = strstr(p, "the cut "))) { CUT c; if (cut4(p + 8, &c)) { const char *e = strstr(p, "-> "); if (e) sscanf(e + 3, "%dx", &c.dw); cur = c; curok = 1; } } }
static void maplog(const char *file) { static off_t at; static ino_t ino; struct stat a; char b[8193]; int f = open(file, O_RDONLY | O_CLOEXEC); ssize_t n; if (f < 0) return; if (!fstat(f, &a)) { if (a.st_ino != ino || a.st_size < at) { ino = a.st_ino; at = 0; curok = 0; }
        while (at < a.st_size && (n = pread(f, b, 8192, at)) > 0) { char *e, *p = b; b[n] = 0; for (ssize_t i = 0; i < n; i++) if (!b[i]) b[i] = ' '; e = strrchr(b, '\n'); if (!e) { if (n < 8192) break; at += n; continue; } *e = 0; at += e + 1 - b; for (char *q; p; p = q) { q = strchr(p, '\n'); if (q) *q++ = 0; mapline(p); } } } close(f); }

/* ---- the pictures */
static volatile uint32_t *s, *o; static size_t smap, omap; static struct stat sst; static char own[200], tmp[200]; static const char *dst; static uint32_t ow, oh, ost;
static void map_src(const char *src) { struct stat a; int f; if (s) { munmap((void *)s, smap); s = 0; } memset(&sst, 0, sizeof sst); f = open(src, O_RDONLY | O_CLOEXEC); if (f < 0) return; if (!fstat(f, &a) && a.st_size >= 4096) { smap = a.st_size; s = mmap(0, smap, PROT_READ, MAP_SHARED, f, 0); if (s == MAP_FAILED) s = 0; else sst = a; } close(f); }
static int own_file(uint32_t w, uint32_t h) { uint32_t st = (w + 15) & ~15u, buf = (st * h * 3 / 2 + 4095) & ~4095u; int f; if (o && ow == w && oh == h) return 1; if (o) { munmap((void *)o, omap); o = 0; } unlink(own); omap = 4096 + (size_t)NB * buf; f = open(own, O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC, 0644); if (f < 0) return 0;
    if (ftruncate(f, omap)) { close(f); unlink(own); return 0; } o = mmap(0, omap, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0); close(f); if (o == MAP_FAILED) { o = 0; unlink(own); return 0; }
    for (int i = 0; i < NB; i++) { uint32_t y = 4096 + i * buf; o[16 + i] = y; o[48 + i] = y + st * h; o[80 + i] = y + st * h * 5 / 4; }
    ow = w; oh = h; ost = st; o[1] = 2; o[3] = w; o[4] = h; o[5] = st; o[6] = st / 2; o[7] = o[16]; o[8] = o[48]; o[9] = o[80]; o[11] = NB; o[13] = getpid(); return 1; }
static int name(void) { struct stat a, b; if (stat(own, &a)) return 0; if (!stat(dst, &b) && a.st_ino == b.st_ino && a.st_dev == b.st_dev) return 1; unlink(tmp); if (link(own, tmp)) return 0; if (rename(tmp, dst)) { unlink(tmp); return 0; } return 1; }
static int whole(void) { uint32_t w = s[3], h = s[4], st = s[5], y = s[7], u = s[8]; return w >= 64 && h >= 64 && !(w & 1) && !(h & 1) && w <= MAXW && h <= MAXH && st >= w && st <= 4096 && (uint64_t)y + (uint64_t)st * h <= smap && (uint64_t)u + (uint64_t)st * (h / 2) <= smap && y >= 512 && u >= 512; }
static int picture(uint32_t seq, int sign, int x0, int y0) { uint32_t w = s[3], h = s[4], st = s[5], b, y = s[7], u = s[8], from = s[10]; if (!whole() || !own_file(w, h)) return 0; b = (o[10] + 1) % NB; uint8_t *py = (uint8_t *)o + o[16 + b], *pc = (uint8_t *)o + o[48 + b];
    for (uint32_t i = 0; i < h; i++) memcpy(py + i * ost, (uint8_t *)s + y + i * st, w); for (uint32_t i = 0; i < h / 2; i++) memcpy(pc + i * ost, (uint8_t *)s + u + i * st, w);
    __sync_synchronize(); if (s[2] != seq && (s[10] == from || s[2] - seq > 4)) return 0;      /* the writer was already back at this picture */
    if (sign) lay(py, pc, ost, w, h, x0, y0);
    o[2]++; __sync_synchronize(); o[7] = o[16 + b]; o[8] = o[48 + b]; o[9] = o[80 + b]; o[10] = b; o[12]++; o[14] = s[14]; o[15] = s[15]; o[112] = s[112]; o[113] = s[113]; o[0] = MAGIC; __sync_synchronize(); o[2]++; return 1; }
/* Android Auto: the same file under our name */
static int pass(const char *src) { struct stat b; if (!stat(dst, &b) && b.st_ino == sst.st_ino && b.st_dev == sst.st_dev) return 1; unlink(tmp); if (link(src, tmp)) return 0; if (rename(tmp, dst)) { unlink(tmp); return 0; } return 1; }
static int winter_now(void) { time_t t = time(0); struct tm m; localtime_r(&t, &m); return m.tm_year > 120 && (m.tm_mon < 3 || m.tm_mon > 9); }
static uint8_t *load(const char *file, size_t *n) { struct stat a; uint8_t *p; int f = open(file, O_RDONLY | O_CLOEXEC); if (f < 0) return 0; if (fstat(f, &a) || a.st_size < 64) { close(f); return 0; } p = mmap(0, a.st_size, PROT_READ, MAP_PRIVATE, f, 0); close(f); *n = a.st_size; return p == MAP_FAILED ? 0 : p; }
int main(int c, char **v) { BASE b; int haveb = 0; size_t bn = 0; uint8_t *bp; struct sigaction sa; CAR car; double la = 0, lo = 0; uint32_t last = 0, n = 0; int off = 0, fresh = 1, cp = 0, x0 = 0, y0 = 0, sign = 0, sl = -1, sm = -1, st_ = -1, wasl = -1, wasc = -2, lost = 1; float sz = 0; uint64_t tcfg = 0, tlog = 0, tsay = 0, spent = 0; const char *src; const char *sock = getenv("NACU_BUS") ? getenv("NACU_BUS") : "/run/dbus/system_bus_socket";
    if (c == 3 && !strcmp(v[1], "--check")) { bp = load(v[2], &bn); if (!bp || !base_ok(bp, bn, &b)) { puts("!! the base is not whole"); return 1; } printf("base of %u: %u roads' numbers, %u cameras, %zu KB\n", b.h[2], b.h[13], b.h[14], bn / 1024); return 0; }
    if (c == 9 && !strcmp(v[1], "--draw")) { int W = atoi(v[3]) & ~1, H = atoi(v[4]) & ~1; if (W < 64 || H < 64 || W > MAXW || H > MAXH) return 2; uint8_t *q = malloc(W * H * 3 / 2); FILE *f; memset(q, 90, W * H); memset(q + W * H, 128, W * H / 2); compose(atoi(v[5]), atoi(v[6]), atoi(v[7]), 500, atof(v[8])); lay(q, q + W * H, W, W, H, 10, H - lh - 10); f = fopen(v[2], "wb"); if (!f) return 2; fwrite(q, 1, W * H * 3 / 2, f); fclose(f); return 0; }
    if (c != 8) { fprintf(stderr, "usage: %s BASE CONFIG SRC SRC2 DST MAPLOG LOG\n", v[0]); return 2; }
    logf_ = v[7]; dst = v[5]; if (strlen(dst) > 180) return 2; snprintf(own, sizeof own, "%s.own", dst); snprintf(tmp, sizeof tmp, "%s.n", dst); memset(&sa, 0, sizeof sa); sa.sa_handler = sig; sigaction(SIGTERM, &sa, 0); sigaction(SIGINT, &sa, 0); sa.sa_flags = SA_NODEFER; sigaction(SIGBUS, &sa, 0); memset(&car, 0, sizeof car); car.road = car.cam = -1;
    say("started"); bp = load(v[1], &bn); haveb = bp && base_ok(bp, bn, &b); if (haveb) say("the base of %u: %u cameras", b.h[2], b.h[14]); else say("!! no usable base: the map goes on without signs");
    if (sigsetjmp(jb, 1)) { say("a picture file was cut short while read"); if (s) munmap((void *)s, smap); s = 0; last = 0; }
    while (!bye) { uint64_t t = now(); struct stat a; uint32_t q; armed = 0;
        if (t - tcfg > 2000000000ull) { int g = gone(v[2]); tcfg = t; settings(v[2]); if (g != off) { off = g; if (off) say("switched off: the map goes on without signs"); } }
        src = v[3]; if (stat(src, &a)) { src = v[4]; if (stat(src, &a)) src = 0; }
        if (!src) { if (s || !access(dst, F_OK)) { if (s) munmap((void *)s, smap); s = 0; unlink(dst); last = 0; say("no map of a phone"); } if (bus >= 0) { close(bus); bus = -1; bstep = 0; nin = 0; tbus = 0; told = -1; } car.fixes = 0; usleep(150000); continue; }        /* without a map nothing is asked either */
        if (!s || a.st_ino != sst.st_ino || a.st_dev != sst.st_dev || a.st_size != sst.st_size) { map_src(src); last = 0; if (!s) { usleep(50000); continue; } armed = 1; cp = s[1] == 2; armed = 0; fresh = 1; say("a picture of %s", cp ? "CarPlay" : "Android Auto: it goes on as it is"); }
        armed = 1; cp = s[1] == 2; armed = 0;
        if (!cp) { if (!pass(src)) say("!! the picture cannot be given on: %s", strerror(errno)); if (bus >= 0) { close(bus); bus = -1; bstep = 0; nin = 0; tbus = 0; told = -1; } car.fixes = 0; fresh = 1; usleep(50000); continue; }
        if (t - tlog > 200000000ull) { tlog = t; maplog(v[6]); }
        if (haveb && cfg.signs && !off) { if (position(sock, &la, &lo)) { FIX f = {t / 1e9, la, lo}; lost = 0; car_at(&b, &car, f, winter_now()); if (car.limit != wasl || car.cam != wasc) { say("%s: %d%s", car.road >= 0 ? road_name(&b, car.road) : car.why, car.limit, car.cam >= 0 ? ", a camera ahead" : ""); wasl = car.limit; wasc = car.cam; } }
            else if (!lost && t - tgot > 6000000000ull) { lost = 1; memset(&car, 0, sizeof car); car.road = car.cam = -1; say("no position for 6 s: no sign"); } }
        armed = 1; if (s[0] != MAGIC || s[1] != 2 || !whole()) { armed = 0; usleep(50000); continue; }
        { int l = lost || off || !cfg.signs ? 0 : car.limit, m = lost || off || !cfg.signs || !cfg.cameras || car.cam < 0 ? 0 : (int)car.camd, ty = 0; CUT k = curok ? cur : cut[1][view]; float z; if (m && !l && car.camv) l = car.camv; if (m) { m = m >= 300 ? (m + 25) / 50 * 50 : (m + 5) / 10 * 10; ty = ((const CAM *)(b.p + b.h[12]))[car.cam].type; if (m < 10) m = 10; }
          sign = (l || m) && k.w > 0 && k.x + k.w <= (int)s[3] + 8 && k.y + k.h <= (int)s[4] + 8;
          if (sign) { z = (k.dw > 0 ? (float)k.w / k.dw : 1) * cfg.size / 100 * (view == 0 ? 1 : .72f); if (z > 3) z = 3; if (l != sl || m != sm || ty != st_ || z != sz) { float range = car.speed * 18; range = range < 250 ? 250 : range > 900 ? 900 : range; compose(l, m, ty, range, z); sl = l; sm = m; st_ = ty; sz = z; fresh = 1; }
              int nx = k.x + (int)(24 * z * cfg.left / 100), ny = k.y + k.h - lh - (int)(14 * z * cfg.bottom / 100); if (ny < k.y) ny = k.y; if (nx + lw > k.x + k.w) nx = k.x + k.w - lw; if (nx != x0 || ny != y0) { x0 = nx; y0 = ny; fresh = 1; } }
          { static int wsign = -1; if (sign != wsign) { wsign = sign; fresh = 1; } } }
        q = s[2]; if (q & 1) { usleep(500); continue; }
        if (q != last || fresh) { uint64_t t0 = now(); if (picture(q, sign, x0, y0)) { last = q; fresh = 0; n++; spent += now() - t0; if (!name()) say("!! the picture cannot be given on: %s", strerror(errno)); } else { last = q; if (fresh > 0 && ++fresh > 20) fresh = 0; } }
        else if (o && o[112] != s[112]) { o[2]++; __sync_synchronize(); o[112] = s[112]; __sync_synchronize(); o[2]++; }
        if (t - tsay > 60000000000ull) { if (tsay) say("%u pictures, %.1f ms each", n, n ? spent / 1e6 / n : 0.0); tsay = t; n = 0; spent = 0; }
        usleep(5000); }
    say("stopped"); unlink(own); return 0; }
