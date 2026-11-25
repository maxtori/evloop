// Never called: the host loop does it.

//Provides: caml_evloop_fds
function caml_evloop_fds(_unit) {
  return [0, -1, -1];
}

//Provides: caml_evloop_notify
function caml_evloop_notify(_w) {
  return 0;
}

//Provides: caml_evloop_clear
function caml_evloop_clear(_r) {
  return 0;
}

//Provides: caml_evloop_wait
function caml_evloop_wait(_r) {
  return 0;
}

//Provides: caml_evloop_named_value
function caml_evloop_named_value(_name) {
  return 0;
}
