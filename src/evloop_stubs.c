#define CAML_NAME_SPACE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdint.h>
#include <unistd.h>
#include <caml/alloc.h>
#include <caml/callback.h>
#include <caml/fail.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/signals.h>
#ifdef __linux__
#include <sys/eventfd.h>
#endif

value caml_evloop_fds(value unit) {
  CAMLparam1(unit);
  CAMLlocal1(res);
  int r, w;
#ifdef __linux__
  r = w = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
  if (r < 0) caml_failwith("Evloop: eventfd failed");
#else
  int fds[2];
  if (pipe(fds) != 0) caml_failwith("Evloop: pipe failed");
  for (int i = 0; i < 2; i++) {
    fcntl(fds[i], F_SETFL, fcntl(fds[i], F_GETFL) | O_NONBLOCK);
    fcntl(fds[i], F_SETFD, fcntl(fds[i], F_GETFD) | FD_CLOEXEC);
  }
  r = fds[0];
  w = fds[1];
#endif
  res = caml_alloc_tuple(2);
  Store_field(res, 0, Val_int(r));
  Store_field(res, 1, Val_int(w));
  CAMLreturn(res);
}

value caml_evloop_notify(value w) {
  uint64_t one = 1;
  ssize_t n = write(Int_val(w), &one, 8);
  (void)n;
  return Val_unit;
}

value caml_evloop_clear(value r) {
  char buf[64];
  while (read(Int_val(r), buf, sizeof buf) > 0) {
  }
  return Val_unit;
}

value caml_evloop_wait(value r) {
  struct pollfd p = {Int_val(r), POLLIN, 0};
  caml_enter_blocking_section();
  while (poll(&p, 1, -1) < 0 && errno == EINTR) {
  }
  caml_leave_blocking_section();
  return Val_unit;
}

value caml_evloop_named_value(value name) {
  CAMLparam1(name);
  CAMLlocal1(some);
  const value *v = caml_named_value(String_val(name));
  if (v == NULL) CAMLreturn(Val_none);
  some = caml_alloc_some(*v);
  CAMLreturn(some);
}
