// A turning donut that fits its window, in the terminal's own colors. After Andy Sloane's donut.c.
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>
static volatile sig_atomic_t done;
static void stop(int s) { (void)s; done = 1; }
int main(int argc, char **argv) { (void)argv;
  static float z[40000]; static signed char b[40000]; static char out[400000];
  const char *ramp = ".,-~:;=!*#$@", *ink[] = {"\x1b[0;2;34m", "\x1b[0;34m", "\x1b[0;94m", "\x1b[0;96m"}, *neon[] = {"\x1b[0;34m", "\x1b[0;35m", "\x1b[0;95m", "\x1b[0;93m"}, **color = argc > 1 ? neon : ink;
  signal(SIGINT, stop); signal(SIGTERM, stop); signal(SIGHUP, stop);
  printf("\x1b[?25l\x1b[2J");
  for (float A = 1, B = 0; !done; A += .045f, B += .022f) {
    struct winsize w = {0}; ioctl(1, TIOCGWINSZ, &w);
    int W = w.ws_col ? w.ws_col : 80, H = w.ws_row ? w.ws_row : 24;
    if (W * H > 40000) { W = 200; H = 100; }
    memset(b, -1, W * H); memset(z, 0, sizeof z);
    float k = fminf(W / 2.0f, H) * .86f, cA = cosf(A), sA = sinf(A), cB = cosf(B), sB = sinf(B);
    for (float t = 0; t < 6.283f; t += .05f) for (float p = 0; p < 6.283f; p += .015f) {
      float ct = cosf(t), st = sinf(t), cp = cosf(p), sp = sinf(p), h = 2 + ct;
      float D = 1 / (sp * h * sA + st * cA + 5), q = sp * h * cA - st * sA;
      int x = W / 2 + 2 * k * .82f * D * (cp * h * cB - q * sB), y = H / 2 + k * .82f * D * (cp * h * sB + q * cB), o = x + W * y;
      int n = 8 * ((st * sA - sp * ct * cA) * cB - sp * ct * sA - st * cA - cp * ct * sB);
      if (y >= 0 && y < H && x >= 0 && x < W && D > z[o]) { z[o] = D; b[o] = n > 0 ? (n > 11 ? 11 : n) : 0; }
    }
    char *c = out; int last = -1; c += sprintf(c, "\x1b[?2026h\x1b[H");
    for (int y = 0; y < H; y++) {
      for (int x = 0; x < W; x++) {
        int v = b[y * W + x];
        if (v < 0) { *c++ = ' '; continue; }
        if (v / 3 != last) c += sprintf(c, "%s", color[last = v / 3]);
        *c++ = ramp[v];
      }
      if (y < H - 1) { *c++ = '\r'; *c++ = '\n'; }
    }
    c += sprintf(c, "\x1b[?2026l"); fwrite(out, 1, c - out, stdout);
    if (fflush(stdout)) break;
    nanosleep(&(struct timespec){0, 50000000}, 0);
  }
  printf("\x1b[0m\x1b[?25h\n"); return 0;
}
