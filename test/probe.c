/* Drives the engine functions of l1.c, l2.c and lowest.c. run.sh includes the golfed source as ENGINE with two
   mechanical changes: rec() notes every move the engine finds legal, and the scan loop skips empty squares
   (much faster, same moves).
     probe < edge.txt              every legal move, and the board, check and end after it (same format as oracle probe)
     probe perft "<FEN>" <depth>   move count */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int R;                       /* the engine's "king can be taken" flag */
static int found, on, list[512];
static int rec(int move)            /* move = from + to * 65536, square = rank * 256 + file */
{
    if (on && !R) list[found++] = move;
    return move;
}

#ifdef LOWEST
int A, C;                           /* lowest.c has neither */
#endif
#define main engine_main
#include ENGINE
#undef main

typedef struct { int b[sizeof b / sizeof *b], t, e; } State;
static const char NAME[] = " KPNRBQ";   /* piece codes 1..6, Black negative, +-8 = never moved */

static void save(State *s) { memcpy(s->b, b, sizeof b); s->t = t; s->e = e; }
static void load(State *s) { memcpy(b, s->b, sizeof b); t = s->t; e = s->e; }
static int  check(void)    { R = 0; X(-t); C = R; return R; }
static int  code(int c)    { return strchr(NAME, c & ~32) - NAME; }

static int moves(int *out)          /* all legal moves of the side to move, in board order */
{
    int i, j, n;
    memset(k, 0, sizeof k);
    check();
    found = A = 0; on = 1; X(t); on = 0;
    for (n = found, i = 0; i < n; i++) out[i] = list[i];
    for (i = 1; i < n; i++)
        for (j = i; j && out[j] % 65536 * 4096 + out[j] / 65536 < out[j-1] % 65536 * 4096 + out[j-1] / 65536; j--) {
            int x = out[j]; out[j] = out[j-1]; out[j-1] = x;
        }
    return n;
}

static int promotes(int m) { return abs(b[m % 65536]) % 8 == 2 && m / 65536 / 256 % 7 == 0; }

static void play(int m, int letter) /* type the move, as main() would leave it in k */
{
    char *s = (char *)k; int i = m % 65536, f = m / 65536;
    s[0] = i % 256 + 97; s[1] = i / 256 + 49; s[2] = f % 256 + 97; s[3] = f / 256 + 49; s[4] = letter; s[5] = 0;
    check(); X(t);
}

static void fen(char *s)
{
    int r = 7, c = 0;
    memset(b, 0, sizeof b);
    for (; *s != ' '; s++)
        if (*s == '/') r--, c = 0;
        else if (*s < '9') c += *s - '0';
        else {
            int z = code(*s), white = *s < 'a';
            if (z == 2 && r == (white ? 1 : 6)) z += 8;
            b[r * 256 + c++] = white ? z : -z;
        }
    t = s[1] == 'w' ? 1 : -1;
    for (s += 3; *s != ' '; s++)
        if (*s != '-') {
            int side = *s < 'a' ? 1 : -1, row = side > 0 ? 0 : 7 * 256;
            b[row + ((*s & ~32) == 'K' ? 7 : 0)] = 12 * side;
            b[row + 4] = 9 * side;
        }
    s++;
    e = *s == '-' ? 0 : (s[1] - '1' - t) * 256 + s[0] - 'a';    /* square of the pawn that can be taken */
}

static long perft(int depth)
{
    int m[512], n, i, j; long sum = 0; State s;
    save(&s); n = moves(m);
    for (i = 0; i < n; i++)
        for (j = 0; j < (promotes(m[i]) ? 4 : 1); j++) {
            if (depth == 1) { sum++; continue; }
            play(m[i], "qnrb"[j]); sum += perft(depth - 1); load(&s);
        }
    return sum;
}

static void end(char separator)
{
    int m[512], n = moves(m), c = check();
    printf("%d%c%s", c, separator, n ? "-" : c ? "mate" : "stalemate");
}

static void placement(void)
{
    int r, c, gap, v;
    for (r = 7; r >= 0; r--) {
        for (gap = c = 0; c < 8; c++) {
            v = b[r * 256 + c];
            if (!v) { gap++; continue; }
            if (gap) printf("%d", gap);
            gap = 0;
            putchar(NAME[abs(v) % 8] | (v < 0) * 32);
        }
        if (gap) printf("%d", gap);
        if (r) putchar('/');
    }
}

int main(int argc, char **argv)
{
    char line[256];
    if (argc == 4) { fen(argv[2]); printf("%ld\n", perft(atoi(argv[3]))); return 0; }
    while (fgets(line, sizeof line, stdin)) {
        int m[512], n, i, j; State s;
        line[strcspn(line, "\n")] = 0;
        if (!*line || *line == '#') continue;
        fen(line); save(&s);
        end('|');
        n = moves(m);
        for (i = 0; i < n; i++)
            for (j = 0; j < (promotes(m[i]) ? 4 : 1); j++) {
                int a = m[i] % 65536, z = m[i] / 65536;
                printf(" %c%d%c%d", a % 256 + 97, a / 256 + 1, z % 256 + 97, z / 256 + 1);
                if (promotes(m[i])) putchar("qnrb"[j]);
                play(m[i], "qnrb"[j]);
                putchar(':'); placement(); putchar(':'); end(':');
                load(&s);
            }
        puts("");
    }
    return 0;
}
