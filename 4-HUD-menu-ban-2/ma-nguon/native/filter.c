/* HUD menu filter for the CarPlay HUD library (Mazda Connect CMU150), v2.
 * Runs just before each of the two HUD messages is handed to the OEM library.
 * Freestanding: no libc, no relocations. Any doubt means "show everything". */
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned int u32; typedef unsigned long long u64;

struct disp { u32 icon; u16 dist; u8 unit; u8 pad; u16 spl; u8 splunit; u8 sync; };
struct msg2 { const char *name; u8 sync; };
/* zero-filled memory after the library's own .bss */
struct state { u32 seen; u32 view; u32 shift; u32 shown; char name[256]; };

enum { NAV = 1, ROAD = 2, SHORT = 4, NOARROW = 8, NODIST = 16 };
/* hud.cfg (the copy in memory, never flash): "v2 A 11100 00000 11100 05000\n" = mode (A/C/H), then for the city
 * and the highway set: nav, road, short names, arrow hidden, distance hidden;
 * and the distance limit in metres. "v2X..." = all of it off. The marks beside
 * the distance have no field of their own: the HUD draws them from the distance. */
enum { CFG_LEN = 29, CFG_PATH = 22 };

static inline __attribute__((always_inline)) int sys3(int nr, int a, int b, int c) {
    register int r7 __asm__("r7") = nr; register int r0 __asm__("r0") = a;
    register int r1 __asm__("r1") = b;  register int r2 __asm__("r2") = c;
    __asm__ volatile("svc #0" : "+r"(r0) : "r"(r7), "r"(r1), "r"(r2) : "memory", "cc");
    return r0;
}
static __attribute__((noinline)) int slurp(const char *path, volatile char *b, int max) {
    int n = -1, fd = sys3(5, (int)path, 02000000 /* O_RDONLY|O_CLOEXEC */, 0);
    if (fd >= 0) { n = sys3(3, fd, (int)b, max); sys3(6, fd, 0, 0); }
    return n;
}
static inline __attribute__((always_inline)) u32 shifted(u32 sync, u32 shift) {
    if (sync < 1 || sync > 7) return sync;      /* 0 = the library's own "wipe" frame */
    sync += shift;
    return sync > 7 ? sync - 7 : sync;
}

__attribute__((used)) void hud_filter1(struct disp *d, struct state *st, const char *paths) {
    u32 on = NAV | ROAD | SHORT, limit = 0;
    volatile char b[32];
    if (!d) return;
    if (slurp(paths, b, sizeof b) == CFG_LEN && b[0] == 'v' && b[1] == '2' && b[CFG_LEN - 1] == '\n') {
        int i, at = 5, ok = 1;
        u32 bits = 0, v = 0;
        volatile char a[4];
        if (b[3] == 'H' || (b[3] == 'A' && slurp(paths + CFG_PATH, a, sizeof a) > 0 && a[0] == 'H')) at = 17;
        for (i = 0; i < 5; i++) {
            u32 f = (u32)b[at + i] - '0', n = (u32)b[at + 6 + i] - '0';
            if (f > 1 || n > 9) ok = 0;
            bits |= f << i;
            v = v * 10 + n;
        }
        if (ok) { on = bits; limit = v; }
        if (b[2] == 'X') on = 0;
    }
    if ((on & 1) && limit && d->dist) {
        /* dist is ten times the shown number; compare in 1/10000 m */
        u32 f = d->unit == 1 ? 1000 : d->unit == 3 ? 1000000 : d->unit == 2 ? 1609344 :
                d->unit == 4 ? 914 : d->unit == 5 ? 305 : 0;
        if (st->shown) limit += limit >> 3;     /* no flicker around the limit */
        if ((u64)d->dist * f > (u64)limit * 10000) on &= ~1u;
    }
    if (!(on & 1) && (d->icon || d->dist)) { d->icon = 0; d->dist = 0; d->unit = 1; }
    st->shown = (on & 1) && (d->icon || d->dist);
    if (on & NOARROW) d->icon = 0;
    if (on & NODIST) { d->dist = 0; d->unit = 0; }      /* no unit: no "0 m" either */
    d->spl = 0; d->splunit = 0;                         /* nothing on the car feeds the sign */
    {
        /* the HUD redraws the street line when the sync number changes, so a
         * line that appears, disappears or changes form needs a number of its own */
        u32 view = (on & 1) ? NAV | (on & (NOARROW | NODIST)) | ((on & 2) ? ROAD | (on & 4) : 0) : 0;
        if (st->seen && st->view != view) st->shift = st->shift >= 6 ? 0 : st->shift + 1;
        st->seen = 1; st->view = view;
    }
    d->sync = (u8)shifted(d->sync, st->shift);
}

/* text: " \0" then pairs "long \0short\0", the two "Duong" pairs first, then \0 */
static __attribute__((noinline)) const char *match(const char *s, const char *t, u32 skip, u32 *len) {
    while (*t) {
        u32 n = 0;
        while (t[n] && s[n] == t[n]) n++;
        if (!t[n] && s[n] && !skip) { *len = n; return t + n + 1; }
        if (skip) skip--;
        while (*t++) { }
        while (*t++) { }
    }
    return 0;
}
__attribute__((used)) void hud_filter2(struct msg2 *m, struct state *st, const char *text) {
    if (!m || !st->seen) return;
    if (!(st->view & ROAD)) m->name = text;
    else if ((st->view & SHORT) && m->name) {
        const char *s = m->name, *table = text + 2;
        volatile char *out = st->name;
        u32 i = 0, o = 0, n, k;
        while (s[i] && i < sizeof st->name) i++;
        if (i < sizeof st->name) {              /* the short form is never longer */
            for (i = 0; s[i]; ) {
                const char *to = (!i || s[i - 1] == ' ' || s[i - 1] == '(') ? match(s + i, table, 0, &n) : 0;
                if (!to) { out[o++] = s[i++]; continue; }
                i += n;
                /* "Duong Quoc lo 1": the second word says it all */
                if (to[2] == '.' && match(s + i, table, 2, &k)) continue;
                for (k = 0; to[k]; k++) out[o++] = to[k];
                if (to[k - 1] == '.' || s[i] < '0' || s[i] > '9') out[o++] = ' ';
            }
            out[o] = 0;
            if (o != i) m->name = (const char *)out;   /* nothing shortened: not touched */
        }
    }
    m->sync = (u8)shifted(m->sync, st->shift);
}
