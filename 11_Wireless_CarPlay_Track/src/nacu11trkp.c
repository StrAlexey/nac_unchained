// libnacu11trkp (NAC UNCHAINED 11): loaded only into OUR second ipod-player (never into the NAC's own). It lets libiap ask for the track:
// the player sees a "Bluetooth" line (a terminal), libiap sees another kind of line, where it keeps that request.
// Known player only: /usr/bin/ipod-player of NAC 44.06.44.22 (the start script checks its md5).
#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#define FEAT (*(volatile uint16_t *)0x3b0ec) /* what the player asks libiap for */
#define HOST (*(volatile uint32_t *)0x3b0f8) /* 1 = the way of a CarPlay cable */
#define CARP (*(volatile uint8_t *)0x3b0f6)   /* 1 = this is a CarPlay device: the Music app then does not take the sound */
#define KIND (*(volatile uint32_t *)0x3ad00) /* 2050 Bluetooth, 1025 cable: told to the media service */
static int fd = -1; static void (*log_o)(int, const char *); static uint32_t ops[8];
static void out(const char *w, const char *s) { char b[700]; struct timespec t; int n; clock_gettime(CLOCK_MONOTONIC, &t);
    n = snprintf(b, sizeof b - 1, "%ld.%03ld %s%s", (long)t.tv_sec, t.tv_nsec / 1000000, w, s); if (n > 698) n = 698;
    while (n && b[n - 1] == '\n') n--;
    b[n++] = '\n'; fd = open("/tmp/nacu11-trkp.log", O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0600); if (fd < 0) return; if (write(fd, b, n) < 0) n = 0; close(fd); }
static void log_h(int l, const char *s) { static int dbg = -1; if (dbg < 0) dbg = !access("/tmp/nacu11-trk.debug", F_OK);
    if (dbg || strstr(s, "Unable to authenticate") || strstr(s, "FT SUCCESS")) out("libiap ", s); /* titles are private */ if (log_o) log_o(l, s); }
static unsigned env(const char *n, unsigned d) { const char *e = getenv(n); unsigned v = 0; if (!e || !*e) return d; while (*e >= 48 && *e <= 57) v = v * 10 + *e++ - 48; return v; }
static uint8_t sum(const uint8_t *d, uint32_t n) { uint8_t c = 0; while (n--) c += *d++; return (uint8_t)(0 - c); }
static int no(unsigned id) { /* what an iPhone does not take on a wireless line: power, and (second try) keys */
    static unsigned tries; if (id == ~0u) { tries++; return tries; }
    return (id >> 8) == 0xae || (tries > 1 && (id >> 8) == 0x68); }
/* the introduction of the NAC: our line is a wireless CarPlay one (24), no power messages */
static uint32_t intro(uint8_t *o, const uint8_t *p, uint32_t n) {
    static const uint8_t W[] = {0, 29, 0, 24, 0, 6, 0, 0, 0, 1, 0, 15, 0, 1, 'C', 'o', 'n', 't', 'i', ' ', 'I', 'A', 'P', '2', 0, 0, 4, 0, 2};
    uint32_t i = 15, e = n - 1, k = 15, a, l; int t = no(~0u); char b[80];
    memcpy(o, p, 15);
    for (; i + 4 <= e; i += l) { unsigned id = p[i + 2] << 8 | p[i + 3]; l = p[i] << 8 | p[i + 1]; if (l < 4 || i + l > e) return 0;
        if (id == 16 || id == 24 || (id == 18 && t > 1)) continue;
        if (id == 6 || id == 7) { uint32_t s = k; memcpy(o + k, p + i, 4); k += 4;
            for (a = i + 4; a + 2 <= i + l; a += 2) if (!no(p[a] << 8 | p[a + 1])) { o[k++] = p[a]; o[k++] = p[a + 1]; }
            o[s] = (k - s) >> 8; o[s + 1] = k - s; continue; }
        memcpy(o + k, p + i, l); k += l; }
    memcpy(o + k, W, sizeof W); k += sizeof W;
    o[11] = (k - 9) >> 8; o[12] = k - 9; o[k] = sum(o + 9, k - 9); k++; o[2] = k >> 8; o[3] = k; o[8] = 0; o[8] = sum(o, 8);
    snprintf(b, sizeof b, "introduction, try %d: %u -> %u bytes", t, n, k); out("", b); return k;
}
static int (*snd_o)(uint8_t *, uint32_t);
static int snd_h(uint8_t *p, uint32_t n) {
    if (n > 17 && n < 1900 && p[0] == 0xff && p[1] == 0x5a && p[9] == 0x40 && p[10] == 0x40 && p[13] == 0x1d && p[14] == 1) {
        static uint8_t o[2048]; uint32_t k = intro(o, p, n); if (k) { int r = snd_o(o, k); return r; } }
    return snd_o(p, n); }
void iAP_register_comm_ops(uint32_t *o) {
    void (*r)(uint32_t *) = (void (*)(uint32_t *))dlsym(RTLD_NEXT, "iAP_register_comm_ops"); char b[90];
    memcpy(ops, o, 20); log_o = (void (*)(int, const char *))ops[3]; ops[3] = (uint32_t)log_h; ops[0] = env("TRK_LINE", 2); snd_o = (int (*)(uint8_t *, uint32_t))ops[1]; ops[1] = (uint32_t)snd_h;
    KIND = env("TRK_KIND", 1025);
    snprintf(b, sizeof b, "line kind %u -> %u, device kind %u", o[0], ops[0], KIND); out("", b); r(ops);
}
int iAP_core_start(int m) {
    int (*r)(int) = (int (*)(int))dlsym(RTLD_NEXT, "iAP_core_start"); char b[120]; uint16_t was = FEAT; int e;
    FEAT = (was & ~env("TRK_OFF", 114)) | env("TRK_ON", 13); HOST = env("TRK_HOST", 1); CARP = env("TRK_CP", 0);
    snprintf(b, sizeof b, "asks for 0x%x -> 0x%x, host %u, mode %d", was, FEAT, HOST, m); out("", b);
    e = r(m); snprintf(b, sizeof b, "core start: %d", e); out("", b); return e;
}
__attribute__((constructor)) static void start(void) { if (!dlsym(RTLD_DEFAULT, "iap_ftns")) return; unsetenv("LD_PRELOAD"); out("", "player loaded"); }
