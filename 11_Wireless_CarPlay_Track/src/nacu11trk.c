// libnacu11trk (NAC UNCHAINED 11): joins the iAP2 channel of the iPhone inside a wireless CarPlay session with a terminal for our own
// ipod-player (/tmp/nacu11-trk.pts), so that the NAC gets the track. Only passes bytes. Log: /tmp/nacu11-trk.log
// Known receiver only: libNmeCarPlay.so md5 e57a4f9d929fcae6952f7523e10549dc (NAC 44.06.44.22).
#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdarg.h>
#include <link.h>
#include <pthread.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <sys/mman.h>
#include <stdlib.h>
#include <termios.h>
#include <poll.h>
#define LOGF "/tmp/nacu11-trk.log"
#define NEW 0x8198u   /* session created: f(server, session, ctx) */
#define RCV 0x161b4u  /* from the iPhone: f(ctx, data, len) */
#define TYP 0x646dcu  /* bne: only Ethernet (2), Wi-Fi (32), 64 may send */
#define SND 0x11c88u  /* to the iPhone: int f(ctx, session, data, len) */
static const uint32_t NEW_W[2] = {0xe92d4ff0, 0xe24dd034}, RCV_W[2] = {0xe59008a8, 0xe92d4030}, SND_W[2] = {0xe92d43f0, 0xe2804e85};
typedef int (*new_f)(void *, void *, void *); typedef int (*rcv_f)(void *, const uint8_t *, uint32_t); typedef int (*snd_f)(void *, void *, const uint8_t *, uint32_t);
static new_f new_o; static rcv_f rcv_o; static uintptr_t base; static int fd = -1; static uint32_t lines; static int dbg;
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static void *ctx, *ses; static unsigned born, gen;          /* the newest session */
static unsigned now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000u + t.tv_nsec / 1000000; }
static void say(const char *f, ...) {
    char b[1400]; va_list a; int n = snprintf(b, sizeof b, "%u.%03u ", now() / 1000, now() % 1000);
    if (fd < 0 || lines++ > 2000) return;
    va_start(a, f); n += vsnprintf(b + n, sizeof b - n - 1, f, a); va_end(a);
    if (n > (int)sizeof b - 2) n = sizeof b - 2;
    b[n++] = '\n'; if (write(fd, b, n) < 0) return;
}
static void hex(const char *w, const uint8_t *d, uint32_t n) {
    char h[1100]; uint32_t i, k = n > 512 ? 512 : n; h[0] = 0;
    if (!dbg) return; /* titles are private: the bytes only with /tmp/nacu11-trk.debug */
    for (i = 0; i < k; i++) sprintf(h + 2 * i, "%02x", d[i]);
    say("%s %u bytes: %s%s", w, n, h, n > k ? " ..." : "");
}
static volatile int hello; /* the iPhone has answered a greeting in this session */
static volatile uint8_t ph_seq, ph_sid = 10, pl_seq; static volatile int ph_ctl; /* for the farewell packet to the player */
static int pm_write(const uint8_t *d, uint32_t n); static void pm_clear(void);
static int rcv_h(void *c, const uint8_t *d, uint32_t n) { hex("from the iPhone,", d, n); if (c == ctx) {
        if (n >= 6 && d[0] == 0xff && d[1] == 0x55) hello = 1;
        else if (n > 9 && d[0] == 0xff && d[1] == 0x5a) { ph_seq = d[5]; if (n > 15 && d[9] == 0x40 && d[10] == 0x40) { ph_sid = d[7]; ph_ctl = 1; } }
        pm_write(d, n); }
    return rcv_o(c, d, n); }
static int new_h(void *a, void *s, void *c) {
    int r = new_o(a, s, c);
    pthread_mutex_lock(&mu); ctx = c; ses = s; born = now(); gen++; pthread_mutex_unlock(&mu);
    say("a CarPlay session was made (%u)", gen);
    return r;
}
static int live(void *c, void *s) { void **b = *(void ***)((char *)c + 0x870), **e = *(void ***)((char *)c + 0x874); return b && b != e && *b == s; }
static uint8_t sum(const uint8_t *d, int n) { uint8_t s = 0; while (n--) s += *d++; return (uint8_t)(0 - s); }
static int pm = -1, ps = -1; static volatile int on; /* the terminal to our player; on = the player has spoken in this session */
static unsigned dropped;
static void state(const char *w) { int f = open("/tmp/nacu11-trk.state", O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600); if (f < 0) return; if (write(f, w, strlen(w)) < 0) say("state"); close(f); }
static int term(void) {
    struct termios t; char n[64];
    pm = open("/dev/ptmx", O_RDWR | O_NOCTTY | O_CLOEXEC | O_NONBLOCK); if (pm < 0) return -1;
    if (grantpt(pm) || unlockpt(pm) || ptsname_r(pm, n, sizeof n)) return -1;
    ps = open(n, O_RDWR | O_NOCTTY | O_CLOEXEC); if (ps < 0 || tcgetattr(ps, &t)) return -1;
    t.c_iflag = 0; t.c_oflag = 0; t.c_lflag = 0; t.c_cflag |= CS8; t.c_cc[VMIN] = 1; t.c_cc[VTIME] = 0;
    if (tcsetattr(ps, TCSANOW, &t)) return -1;
    unlink("/tmp/nacu11-trk.pts"); if (symlink(n, "/tmp/nacu11-trk.pts")) return -1;
    say("terminal %s", n); return 0;
}
/* the CarPlay session is over: "nothing plays" to the player, so that no old track stays on the screens */
static void farewell(void) {
    uint8_t p[96]; uint32_t n = 6, a, t;
#define PUT(id, len) do { p[9 + n] = ((len) + 4) >> 8; p[10 + n] = (len) + 4; p[11 + n] = (id) >> 8; p[12 + n] = (id); memset(p + 13 + n, 0, (len)); n += (len) + 4; } while (0)
    if (!on || !ph_ctl) return;
    a = n; n += 4; PUT(0, 8); PUT(1, 1); PUT(4, 4); PUT(6, 1); PUT(12, 1); p[9 + a] = 0; p[10 + a] = n - a; p[11 + a] = 0; p[12 + a] = 0;
    a = n; n += 4; PUT(0, 1); PUT(1, 4); p[9 + a] = 0; p[10 + a] = n - a; p[11 + a] = 0; p[12 + a] = 1;
    p[9] = p[10] = 0x40; p[11] = n >> 8; p[12] = n; p[13] = 0x50; p[14] = 1; t = n + 10;
    p[0] = 0xff; p[1] = 0x5a; p[2] = t >> 8; p[3] = t; p[4] = 0x40; p[5] = ++ph_seq; p[6] = pl_seq; p[7] = ph_sid; p[8] = 0; p[8] = sum(p, 8); p[9 + n] = sum(p + 9, n);
    hex("farewell to the player,", p, t); pm_write(p, t); on = 0; usleep(1500000);
}
static void pump(void) {
    static uint8_t b[8192]; uint32_t have = 0; unsigned g = 0, at = 0; int up = 0; static const uint8_t HELLO[6] = {0xff, 0x55, 2, 0, 0xee, 0x10};
    for (;;) {
        void *c, *s; unsigned bn; int n, ok; struct pollfd w = {pm, POLLIN, 0};
        pthread_mutex_lock(&mu); c = ctx; s = ses; bn = born; { int nw = g != gen; g = gen; pthread_mutex_unlock(&mu); if (nw) { if (up) { farewell(); up = 0; state("0\n"); } on = 0; have = 0; hello = 0; ph_ctl = 0; at = 0; } }
        ok = c && live(c, s);
        if (up && !ok) { say("the session is gone"); farewell(); up = 0; on = 0; state("0\n"); }
        if (!up && ok && !hello && !access("/tmp/nacu11-trk.on", F_OK) && now() - bn > 2500 && now() - at > 1500) { at = now(); say("greeting: result %d", ((snd_f)(base + SND))(c, s, HELLO, 6)); }
        if (!up && ok && hello && now() - bn > 3500) { up = 1; state("1\n"); say("the session is there, a player may start"); }
        if (poll(&w, 1, 300) <= 0) continue;
        n = read(pm, b + have, sizeof b - have); if (n <= 0) { usleep(50000); continue; }
        have += n;
        while (have >= 6) {
            uint32_t l; int e;
            if (b[0] == 0xff && b[1] == 0x55) { l = 6; pm_clear(); tcflush(ps, TCIFLUSH); on = 1; say("the player greets"); }
            else if (b[0] == 0xff && b[1] == 0x5a) { l = b[2] << 8 | b[3]; if (l < 9 || l > sizeof b) { have = 0; break; } if (l > have) break; if (l > 9) pl_seq = b[5]; }
            else { have--; memmove(b, b + 1, have); continue; }
            if (up && live(c, s)) { hex("to the iPhone,", b, l); e = ((snd_f)(base + SND))(c, s, b, l); if (e) say("sending: result %d", e); }
            have -= l; memmove(b, b + l, have);
        }
        if (have == sizeof b) have = 0;
    }
}
/* a cover comes in packets of 64 KB, the terminal holds only a few: a queue and a thread that feeds the player */
#define QN (1u << 20)
static uint8_t *qb; static uint32_t qh, qt; static pthread_mutex_t qm = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t qc = PTHREAD_COND_INITIALIZER;
static void pm_clear(void) { pthread_mutex_lock(&qm); qt = qh; pthread_mutex_unlock(&qm); }
static int pm_write(const uint8_t *d, uint32_t n) {
    uint32_t a; if (!on || !qb) return 0;
    pthread_mutex_lock(&qm);
    if (QN - (qh - qt) < n) { pthread_mutex_unlock(&qm); if (!(dropped++ % 50)) say("the player does not read: %u packets dropped", dropped); return -1; }
    a = QN - (qh & (QN - 1)); if (a > n) a = n; memcpy(qb + (qh & (QN - 1)), d, a); memcpy(qb, d + a, n - a); qh += n;
    pthread_cond_signal(&qc); pthread_mutex_unlock(&qm); return n;
}
static void *feed(void *u) {
    static uint8_t b[2048]; (void)u;
    for (;;) {
        uint32_t k, i, at; int r; struct pollfd w = {pm, POLLOUT, 0};
        pthread_mutex_lock(&qm); while (qh == qt) pthread_cond_wait(&qc, &qm);
        at = qt; k = qh - qt; if (k > sizeof b) k = sizeof b; for (i = 0; i < k; i++) b[i] = qb[(qt + i) & (QN - 1)];
        pthread_mutex_unlock(&qm);
        if (poll(&w, 1, 500) <= 0) continue;
        r = write(pm, b, k); if (r <= 0) { usleep(5000); continue; }
        pthread_mutex_lock(&qm); if (qt == at) qt += r; pthread_mutex_unlock(&qm);
    }
    return 0;
}
static int hook(uintptr_t at, const uint32_t *want, void *to, void **orig) {
    uint32_t *p = (uint32_t *)at; long pg = sysconf(_SC_PAGESIZE);
    uint32_t *t = mmap(0, pg, PROT_READ | PROT_WRITE | PROT_EXEC, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    uintptr_t a = at & ~(pg - 1); uint64_t jmp;
    if (t == MAP_FAILED) return -1;
    t[0] = want[0]; t[1] = want[1]; t[2] = 0xe51ff004; t[3] = at + 8;
    __builtin___clear_cache((char *)t, (char *)(t + 4));
    *orig = t;
    if (mprotect((void *)a, 2 * pg, PROT_READ | PROT_WRITE | PROT_EXEC)) return -1;
    jmp = 0xe51ff004u | (uint64_t)(uint32_t)(uintptr_t)to << 32;
    if (at & 7) { p[1] = jmp >> 32; p[0] = (uint32_t)jmp; } else __atomic_store_n((uint64_t *)p, jmp, __ATOMIC_SEQ_CST);
    __builtin___clear_cache((char *)p, (char *)(p + 2));
    mprotect((void *)a, 2 * pg, PROT_READ | PROT_EXEC);
    return 0;
}
static int look(struct dl_phdr_info *i, size_t n, void *d) {
    (void)n;
    if (i->dlpi_name && strstr(i->dlpi_name, "libNmeCarPlay.so")) { *(uintptr_t *)d = i->dlpi_addr; return 1; }
    return 0;
}
static void *work(void *u) {
    int k; (void)u;
    for (k = 0; k < 600 && !base; k++) { dl_iterate_phdr(look, &base); if (!base) usleep(50000); }
    if (!base) { say("receiver not seen"); return 0; }
    if (memcmp((void *)(base + NEW), NEW_W, 8) || memcmp((void *)(base + RCV), RCV_W, 8) || memcmp((void *)(base + SND), SND_W, 8)) { say("another receiver, nothing done"); return 0; }
    if (hook(base + RCV, RCV_W, rcv_h, (void **)&rcv_o) || hook(base + NEW, NEW_W, new_h, (void **)&new_o)) { say("a hook failed"); return 0; }
    { uint32_t *q = (uint32_t *)(base + TYP); uintptr_t a = (uintptr_t)q & ~4095u;
      if (*q != 0x1a000032 || q[-4] != 0xe3500040u - 0 - 0x0) say("type check: %08x %08x", *q, q[-4]);
      if (*q == 0x1a000032 && !mprotect((void *)a, 8192, 7)) { __atomic_store_n(q, 0xe320f000u, __ATOMIC_SEQ_CST); __builtin___clear_cache((char *)q, (char *)(q + 1)); mprotect((void *)a, 8192, 5); say("type check skipped"); } }
    if (term()) { say("no terminal"); return 0; }
    { pthread_t t; pthread_attr_t a; qb = malloc(QN); pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED); if (!qb || pthread_create(&t, &a, feed, 0)) { say("no queue"); return 0; } }
    state("0\n"); say("ready"); pump();
    return 0;
}
__attribute__((constructor)) static void start(void) {
    char c[32] = ""; pthread_t t; pthread_attr_t a; int f = open("/proc/self/comm", O_RDONLY);
    if (f >= 0) { if (read(f, c, 31) < 0) c[0] = 0; close(f); }
    if (strncmp(c, "conn_DigitalIPo", 15)) return;
    dbg = !access("/tmp/nacu11-trk.debug", F_OK);
    fd = open(LOGF, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
    pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
    pthread_create(&t, &a, work, 0);
}
