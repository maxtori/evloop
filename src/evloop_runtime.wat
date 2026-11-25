;; Never called.
(module
  (func (export "caml_evloop_fds") (param $_unit (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))
  (func (export "caml_evloop_notify") (param $_w (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))
  (func (export "caml_evloop_clear") (param $_r (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))
  (func (export "caml_evloop_wait") (param $_r (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0)))
  (func (export "caml_evloop_named_value") (param $_name (ref eq)) (result (ref eq))
    (ref.i31 (i32.const 0))))
