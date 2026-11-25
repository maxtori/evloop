(* On JS and Wasm, Evloop does nothing: no fd, run returns at once. *)
let () =
  Evloop.ensure_loop_at_exit ();
  Evloop.run ();
  Evloop.dispatch ();
  print_endline (match Evloop.fd () with None -> "fd: None" | Some _ -> "fd: Some");
  Printf.printf "busy: %b\n" (Evloop.busy ())
