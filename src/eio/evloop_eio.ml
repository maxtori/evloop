let () = Evloop.use_external_loop ()

let is_started = ref false
let started () = !is_started

let pump ?(stop = fun () -> false) fd =
  let rec go () =
    Eio_unix.await_readable fd;
    if stop () then Eio.Fiber.await_cancel () else
    let () = Evloop.dispatch () in
    let () = Eio.Fiber.yield () in
    go () in
  go ()

let start ~sw = match Evloop.fd () with
  | None -> ()
  | Some fd ->
    if !is_started then invalid_arg "Evloop_eio.start: already started";
    is_started := true;
    Eio.Fiber.fork_daemon ~sw @@ fun () ->
    Fun.protect ~finally:(fun () -> is_started := false) (fun () -> pump fd)

let await p = match Evloop.fd () with
  | Some fd when not !is_started ->
    Eio.Fiber.first
      (fun () -> Eio.Promise.await p)
      (fun () -> pump ~stop:(fun () -> Eio.Promise.is_resolved p) fd)
  | _ -> Eio.Promise.await p
