(* JS and Wasm: fibers link and run (here, resumed at once). *)
let () =
  Evloop_direct.spawn (fun () ->
    let v = Evloop_direct.suspend (fun resume -> resume 42) in
    Printf.printf "resumed with %d\n" v;
    let a, b = Evloop_direct.both (fun () -> 1) (fun () -> 2) in
    Printf.printf "both: %d %d\n" a b)
