/* HUD menu filter for the CarPlay HUD library (Mazda Connect CMU150).
 * Runs just before each of the two HUD messages is handed to the OEM library.
 * Freestanding: no libc, no relocations. Any doubt means "show everything". */
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned int u32; typedef unsigned long long u64;

struct disp { u32 icon; u16 dist; u8 unit; u8 pad; u16 spl; u8 splunit; u8 sync; };
struct msg2 { const char *name; u8 sync; };
/* zero-filled memory after the library's own .bss */
struct state { u32 seen; u32 view; u32 shift; };

enum { NAV = 1, ROAD = 2 };

static inline __attribute__((always_inline)) int sys3(int nr, int a, int b, int c) {
    register int r7 __asm__("r7") = nr; register int r0 __asm__("r0") = a;
    register int r1 __asm__("r1") = b;  register int r2 __asm__("r2") = c;
    __asm__ volatile("svc #0" : "+r"(r0) : "r"(r7), "r"(r1), "r"(r2) : "memory", "cc");
    return r0;
}
static inline __attribute__((always_inline)) u32 shifted(u32 sync, u32 shift) {
    if (sync < 1 || sync > 7) return sync;      /* 0 = the library's own "wipe" frame */
    sync += shift;
    return sync > 7 ? sync - 7 : sync;
}

__attribute__((used)) void hud_filter1(struct disp *d, struct state *st, const char *path) {
    u32 nav = 1, road = 1, spl = 1, limit = 0;
    volatile char b[48];
    int fd, n = 0, i;
    if (!d) return;
    fd = sys3(5, (int)path, 02000000 /* O_RDONLY|O_CLOEXEC */, 0);
    if (fd >= 0) { n = sys3(3, fd, (int)b, sizeof b); sys3(6, fd, 0, 0); }
    /* "n=1 r=1 d=500 s=1\n": used only when complete */
    if (n >= 16 && n < (int)sizeof b && b[n - 1] == '\n' && b[0] == 'n' && b[1] == '=' &&
        b[4] == 'r' && b[5] == '=' && b[8] == 'd' && b[9] == '=') {
        u32 v = 0;
        for (i = 10; i < n && b[i] >= '0' && b[i] <= '9' && v < 100000; i++) v = v * 10 + (u32)(b[i] - '0');
        if (i > 10 && i + 5 == n && b[i] == ' ' && b[i + 1] == 's' && b[i + 2] == '=') {
            nav = b[2] != '0'; road = b[6] != '0'; limit = v; spl = b[i + 3] != '0';
        }
    }
    if (nav && limit && d->dist) {
        /* dist is ten times the shown number; compare in 1/10000 m */
        u32 f = d->unit == 1 ? 1000 : d->unit == 3 ? 1000000 : d->unit == 2 ? 1609344 :
                d->unit == 4 ? 914 : d->unit == 5 ? 305 : 0;
        if ((u64)d->dist * f > (u64)limit * 10000) nav = 0;
    }
    if (!spl) { d->spl = 0; d->splunit = 0; }
    if (!nav && (d->icon || d->dist)) { d->icon = 0; d->dist = 0; d->unit = 1; }
    {
        /* the HUD redraws the street line when the sync number changes, so a
         * line that appears or disappears needs a number of its own */
        u32 view = (nav ? NAV : 0) | (nav && road ? ROAD : 0);
        if (st->seen && st->view != view) st->shift = st->shift >= 6 ? 0 : st->shift + 1;
        st->seen = 1; st->view = view;
    }
    d->sync = (u8)shifted(d->sync, st->shift);
}
__attribute__((used)) void hud_filter2(struct msg2 *m, struct state *st, const char *blank) {
    if (!m || !st->seen) return;
    if (!(st->view & ROAD)) m->name = blank;
    m->sync = (u8)shifted(m->sync, st->shift);
}
