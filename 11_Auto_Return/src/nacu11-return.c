/* NAC UNCHAINED - 11 Auto return: back to CarPlay after some seconds without a touch.
 *
 * nacu11-return SECONDS "climate radio media menu apps"
 *
 * It only looks: the table of screens of the user interface (shared memory, read through /proc/PID/mem of a program
 * that has it mapped - as nacu-projection-watch of feature 03 does) and the touch screen's event device, beside the
 * compositor (nothing is grabbed, nothing is written). It acts in one way: the stock D-Bus call the NAC's own CarPlay
 * tile makes, requestShowCPMainScreen, sent with the NAC's dbus-send.
 *
 * Once for each time CarPlay was left:
 *   CarPlay was in front, and now a screen of the list is, with nothing else over it (a camera, a warning, a call,
 *   the volume - any other zone in use), no finger down, and for SECONDS no touch and no change of the table; then
 *   the iPhone is asked for (still connected?), everything is looked at once more, and the call goes out. Whatever
 *   comes of it: no second try until CarPlay has been in front again.
 *
 * The table: a count at +0, then records of 424 bytes from +8: zone at +0x14, the name at +0x9c; the first record of a
 * zone is its top-most screen. NACU_* below: only for tests on a PC. */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define REC 424
#define MAXREC 36
#define MAXLOG 49152
#define STEP 250                       /* ms between two looks at the table */

static const char *tmp = "/tmp", *proc = "/proc", *keydir = "/tmp", *touchdev = "/dev/input/handwriting0", *dbus = "/usr/bin/dbus-send";
static char logname[256];
static volatile sig_atomic_t stop;
static void onstop(int s) { (void)s; stop = 1; }

static long long now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000LL + t.tv_nsec / 1000000; }

static void say(const char *f, ...)
{
    struct stat s; char old[270]; FILE *o; va_list a; time_t t = time(NULL); struct tm m;
    if (stat(logname, &s) == 0 && s.st_size > MAXLOG) { snprintf(old, sizeof old, "%s.1", logname); rename(logname, old); }
    if (!(o = fopen(logname, "a"))) return;
    localtime_r(&t, &m);
    fprintf(o, "%04d-%02d-%02d %02d:%02d:%02d +%llds ", m.tm_year + 1900, m.tm_mon + 1, m.tm_mday, m.tm_hour, m.tm_min, m.tm_sec, now() / 1000);
    va_start(a, f); vfprintf(o, f, a); va_end(a); fputc('\n', o); fclose(o);
}

/* ---- the table of screens ---- */
static int mem = -1;
static uint64_t at; static size_t len;

static void closetable(void) { if (mem >= 0) close(mem); mem = -1; }

static int findtable(void)
{
    struct dirent *e; struct stat s; char p[600], want[16], line[600]; DIR *d; FILE *f; int got = 0;
    if (!(d = opendir(keydir))) return -1;
    while ((e = readdir(d)) != NULL)
        if (!strncmp(e->d_name, "qipc_sharedmemory_shmitemszonesuifwkovip", 40)) {
            snprintf(p, sizeof p, "%s/%s", keydir, e->d_name);
            if (stat(p, &s) == 0) { snprintf(want, sizeof want, "%04x ", (unsigned)(s.st_ino & 65535)); got = 1; break; }
        }
    closedir(d);
    if (!got || !(d = opendir(proc))) return -1;
    while (mem < 0 && (e = readdir(d)) != NULL) {
        if (e->d_name[0] < '1' || e->d_name[0] > '9') continue;
        snprintf(p, sizeof p, "%s/%s/maps", proc, e->d_name);
        if (!(f = fopen(p, "r"))) continue;
        while (fgets(line, sizeof line, f)) {
            char *k = strstr(line, "/SYSV51"); unsigned long long a, b;
            if (!k || strlen(k) < 16 || strncmp(k + 9, want, 5)) continue;
            if (sscanf(line, "%llx-%llx", &a, &b) != 2 || b - a < 4096) continue;
            snprintf(p, sizeof p, "%s/%s/mem", proc, e->d_name);
            if ((mem = open(p, O_RDONLY | O_CLOEXEC)) >= 0) { at = a; len = b - a; say("screen table found in process %s, %lu bytes", e->d_name, (unsigned long)len); }
            break;
        }
        fclose(f);
    }
    closedir(d);
    return mem >= 0 ? 0 : -1;
}

struct table { int n; struct { int zone; char name[68]; } r[MAXREC]; };

static int readtable(struct table *t)
{
    static unsigned char b[8 + MAXREC * REC]; size_t want = sizeof b < len ? sizeof b : len; ssize_t g; uint32_t n; int i;
    memset(t, 0, sizeof *t);
    if (mem < 0) return -1;
    g = pread64(mem, b, want, (off64_t)at);
    if (g < 8) { closetable(); return -1; }
    memcpy(&n, b, 4);
    if (n > MAXREC || 8 + (size_t)n * REC > (size_t)g) return -2;   /* not a table this program knows: do nothing */
    t->n = (int)n;
    for (i = 0; i < t->n; i++) {
        const unsigned char *r = b + 8 + i * REC; int32_t z;
        memcpy(&z, r + 0x14, 4); t->r[i].zone = z;
        memcpy(t->r[i].name, r + 0x9c, sizeof t->r[i].name - 1);
    }
    return 0;
}

/* ---- what is in front ---- */
static struct { const char *word, *name; int zone, on; } list[] = {
    { "climate", "CLIMATE_", 0, 0 },
    { "radio", "RADIO_0001", 0, 0 },
    { "media", "MEDIA_0001", 0, 0 },
    { "apps", "INTERNET_0006", 0, 0 },          /* the page of the applications */
    { "menu", "HMI_2115", 1, 0 },               /* the menu of the three-finger touch */
};
#define NLIST (int)(sizeof list / sizeof *list)

enum { OTHER, CARPLAY, LISTED };

static int starts(const char *s, const char *p) { return !strncmp(s, p, strlen(p)); }

static int front(const struct table *t, char *why, size_t w)
{
    const char *top = "", *menu = "", *other = ""; int i, k, oz = 0, cp = 0;
    for (i = 0; i < t->n; i++) {
        int z = t->r[i].zone; const char *n = t->r[i].name;
        if (z == 0) { if (!*top) top = *n ? n : "?"; }
        else if (z < 0 || z == 5) continue;              /* zone 5: the side panels; below 0: the background */
        else if (z == 7 && starts(n, "INTERNET_6003")) cp = 1;                        /* CarPlay over a screen of the NAC */
        else {
            for (k = 0; k < NLIST; k++) if (list[k].on && list[k].zone == z && starts(n, list[k].name)) break;
            if (k < NLIST) menu = n;
            else if (!*other) { other = *n ? n : "?"; oz = z; }
        }
    }
    if (starts(top, "INTERNET_0008")) cp = 1;
    if (*other) { snprintf(why, w, "%s%s, over it in zone %d %s", *top ? top : "nothing", cp ? " + CarPlay" : "", oz, other); return OTHER; }
    snprintf(why, w, "%s%s%s%s", *top ? top : "nothing", cp ? " + CarPlay" : "", *menu ? ", over it " : "", menu);
    if (*menu) return LISTED;
    if (cp) return CARPLAY;
    for (k = 0; k < NLIST; k++) if (list[k].on && list[k].zone == 0 && starts(top, list[k].name)) return LISTED;
    return OTHER;
}

/* ---- the touch screen ---- */
static int tfd = -1, slot, nslots; static signed char down[32]; static int key; static long long triedtouch = -100000;

static void slots(void)                                  /* what is down now, asked from the driver (a reading ioctl) */
{
    struct { uint32_t code; int32_t v[32]; } q; struct input_absinfo a; unsigned char k[KEY_MAX / 8 + 1]; int i;
    memset(down, 0, sizeof down); slot = 0; key = 0; nslots = 0;
    if (ioctl(tfd, EVIOCGABS(ABS_MT_SLOT), &a) == 0) {
        slot = a.value; nslots = a.maximum + 1; if (nslots > 32) nslots = 32;
        q.code = ABS_MT_TRACKING_ID; for (i = 0; i < 32; i++) q.v[i] = -1;
        if (ioctl(tfd, EVIOCGMTSLOTS(sizeof q), &q) >= 0) for (i = 0; i < nslots; i++) down[i] = q.v[i] >= 0;
    }
    memset(k, 0, sizeof k);
    if (ioctl(tfd, EVIOCGKEY(sizeof k), k) >= 0) key = (k[BTN_TOUCH / 8] >> (BTN_TOUCH % 8)) & 1;
}

static int fingers(void) { int i, n = key; for (i = 0; i < 32; i++) n += down[i]; return n; }

static void opentouch(void)
{
    char n[80] = "?";
    if (tfd >= 0 || now() - triedtouch < 5000) return;
    triedtouch = now();
    if ((tfd = open(touchdev, O_RDONLY | O_NONBLOCK | O_CLOEXEC)) < 0) return;
    if (ioctl(tfd, EVIOCGNAME(sizeof n - 1), n) < 0) strcpy(n, "?");
    slots(); say("touch screen %s \"%s\", %d slots", touchdev, n, nslots);
}

static int touched(void)                                 /* 1: something came from the touch screen */
{
    struct input_event e[64]; ssize_t g; int i, any = 0;
    while (tfd >= 0 && (g = read(tfd, e, sizeof e)) != 0) {
        if (g < 0) { if (errno == EAGAIN || errno == EINTR) break; say("the touch screen is gone (%s)", strerror(errno)); close(tfd); tfd = -1; any = 1; break; }
        for (i = 0; i < (int)(g / (ssize_t)sizeof *e); i++) {
            any = 1;
            if (e[i].type == EV_SYN && e[i].code == SYN_DROPPED) slots();
            else if (e[i].type == EV_KEY && e[i].code == BTN_TOUCH) key = e[i].value != 0;
            else if (e[i].type == EV_ABS && e[i].code == ABS_MT_SLOT) slot = e[i].value;
            else if (e[i].type == EV_ABS && e[i].code == ABS_MT_TRACKING_ID && slot >= 0 && slot < 32) down[slot] = e[i].value >= 0;
        }
        if (g < (ssize_t)sizeof e) break;
    }
    if (tfd >= 0 && g == 0) { close(tfd); tfd = -1; }
    return any;
}

/* ---- D-Bus, through the NAC's own dbus-send ---- */
static int ask(const char *args, char *out, size_t n)
{
    char c[700]; FILE *f; size_t g;
    snprintf(c, sizeof c, "%s --system --print-reply --reply-timeout=2000 %s 2>&1", dbus, args);
    out[0] = 0;
    if (!(f = popen(c, "r"))) return -1;
    g = fread(out, 1, n - 1, f); out[g] = 0;
    return pclose(f);
}

#define CEDC "--dest=com.contiautomotive.cedc /com/contiautomotive/cedc com.contiautomotive.cedc."
#define CPQT "com.ovip.carplay.CarPlayQtService"

static int connected(void)                               /* 1 an iPhone is connected, 0 none, -1 no answer */
{
    char o[4096], q[600], *p, *e, *s; int k;
    if (ask("--dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.NameHasOwner string:" CPQT, o, sizeof o) || !strstr(o, "boolean true")) return -1;
    if (ask(CEDC "ServiceControl.getCEDeviceList", o, sizeof o)) return -1;
    for (p = o; (p = strstr(p, "string \"")) != NULL; p = e + 1) {
        p += 8; if (!(e = strchr(p, '"'))) break;
        *e = 0;
        if (!*p || strspn(p, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:._/@+-") != strlen(p)) continue;   /* it goes into a shell command */
        { char r[1024]; snprintf(q, sizeof q, CEDC "CEDevice.getConnectionState string:'%.200s'", p);
          if (ask(q, r, sizeof r)) continue;
          for (s = r, k = 0; (s = strstr(s, "int32 ")) != NULL; s += 6) if (++k == 3 && atoi(s + 6) == 2) return 1; }
    }
    return 0;
}

int main(int ac, char **av)
{
    struct table t, was; char why[200], last[200] = ""; long long quiet, nextlook = 0, sent = 0, since = 0; int sec, i, armed = 0, r, st, old = -1, nolog = 0; const char *e;
    memset(&was, 0, sizeof was);
    if ((e = getenv("NACU_TMP"))) tmp = e;
    if ((e = getenv("NACU_PROC"))) proc = e;
    if ((e = getenv("NACU_KEYDIR"))) keydir = e;
    if ((e = getenv("NACU_TOUCH"))) touchdev = e;
    if ((e = getenv("NACU_DBUS"))) dbus = e;
    sec = ac > 1 ? atoi(av[1]) : 10; if (sec < 3 || sec > 120) sec = 10;
    snprintf(logname, sizeof logname, "%s/nacu11-return.log", tmp);
    for (i = 0; i < NLIST; i++) { char w[600], k[24]; snprintf(w, sizeof w, " %s ", ac > 2 ? av[2] : "climate radio media menu apps"); snprintf(k, sizeof k, " %s ", list[i].word); list[i].on = strstr(w, k) != NULL; }
    signal(SIGTERM, onstop); signal(SIGINT, onstop);
    say("started: back to CarPlay after %d s without a touch; screens:%s%s%s%s%s", sec, list[0].on ? " climate" : "", list[1].on ? " radio" : "", list[2].on ? " media" : "", list[3].on ? " apps" : "", list[4].on ? " menu" : "");
    quiet = now();
    while (!stop) {
        struct pollfd p = { tfd, POLLIN, 0 }; long long n = now(); int wait = (int)(nextlook - n);
        if (wait < 0) wait = 0;
        if (wait > STEP) wait = STEP;
        if (tfd < 0) poll(NULL, 0, wait); else if (poll(&p, 1, wait) > 0 && touched()) { quiet = now(); poll(NULL, 0, 50); }
        if ((n = now()) < nextlook) continue;
        nextlook = n + STEP;
        opentouch();
        if (mem < 0 && findtable()) { nextlook = n + 2000; if (!nolog) { nolog = 1; say("no table of screens yet"); } armed = 0; continue; }
        nolog = 0;
        r = readtable(&t);
        if (r) { if (r == -2) { say("the table of screens is not as known - nothing is done"); closetable(); nextlook = n + 30000; } armed = 0; continue; }
        if (memcmp(&t, &was, sizeof t)) { was = t; quiet = n; }
        st = front(&t, why, sizeof why);
        if (st != old || strcmp(why, last)) { say("in front: %s%s", why, st == CARPLAY ? " (CarPlay)" : st == LISTED ? " (on the list)" : ""); old = st; snprintf(last, sizeof last, "%s", why); }
        if (sent) {
            if (st == CARPLAY) { say("CarPlay is back after %lld ms", n - sent); sent = 0; }
            else if (n - sent > 5000) { say("CarPlay did not come - no second try until it has been in front"); sent = 0; }
        }
        if (st == CARPLAY) { if (!since) since = n; if (n - since >= 1000) armed = 1; continue; }
        since = 0;
        if (!armed || sent || st != LISTED || fingers() || tfd < 0 || n - quiet < sec * 1000LL) continue;
        armed = 0;                                       /* one try for each time CarPlay was left */
        i = connected();
        if (i != 1) { say(i ? "CarPlay's service gives no answer - nothing is done" : "no iPhone is connected - nothing is done"); continue; }
        if (touched() || fingers()) { quiet = now(); armed = 1; continue; }
        if (readtable(&t) || memcmp(&t, &was, sizeof t)) { quiet = now(); armed = 1; continue; }
        { char o[600]; say("%d s without a touch on %s - asking for CarPlay", sec, why);
          if (ask("--dest=" CPQT " /com/ovip/carplay/CarPlayQtService " CPQT ".CarPlayQtServiceInterface.requestShowCPMainScreen", o, sizeof o)) { char *l = strchr(o, '\n'); if (l) *l = 0; say("the call failed: %.200s", o); }
          else sent = now(); }
    }
    say("stopped"); return 0;
}
