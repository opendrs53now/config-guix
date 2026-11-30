#define _GNU_SOURCE
#include <unistd.h>
#include <sys/syscall.h>
#include <stdio.h>
#include <stdlib.h>
#ifndef __NR_fchroot
#define __NR_fchroot 472
#endif
#define FD_FAILFS_ROOT -10004
int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: orgcube-helper <program> [args...]\n"); return 1; }
  /* fchroot into failfs — needs CAP_SYS_CHROOT */
  long r = syscall(__NR_fchroot, FD_FAILFS_ROOT, 0);
  if (r != 0) { perror("orgcube-helper: fchroot"); return 1; }
  /* Drop to don — check id don, change 1000 if different */
  if (setgid(1000) != 0) { perror("setgid"); return 1; }
  if (setuid(1000) != 0) { perror("setuid"); return 1; }
  execvp(argv[1], &argv[1]);
  perror("execvp");
  return 1;
}
