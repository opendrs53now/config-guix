#define _GNU_SOURCE
#include <unistd.h>
#include <sys/syscall.h>
#include <errno.h>
#ifndef __NR_fchroot
#define __NR_fchroot 472
#endif
#define FD_FAILFS_ROOT -10004
int orgcube_fchroot_failfs(void) {
  long r = syscall(__NR_fchroot, FD_FAILFS_ROOT, 0);
  if (r == 0) return 0;
  return -errno; /* return -EPERM -EBADF -EINVAL -ENOSYS, etc. */
}
int orgcube_fchroot_fd(int fd) {
  long r = syscall(__NR_fchroot, fd, 0);
  if (r == 0) return 0;
  return -errno;
}
