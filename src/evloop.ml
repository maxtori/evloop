type source = {
  run_ready : unit -> bool;
  ready : unit -> bool;
  waiting : unit -> bool;
  block : unit -> bool;
}

external prim_fds : unit -> Unix.file_descr * Unix.file_descr = "caml_evloop_fds"
external prim_notify : Unix.file_descr -> unit = "caml_evloop_notify"
external prim_clear : Unix.file_descr -> unit = "caml_evloop_clear"
external prim_wait : Unix.file_descr -> unit = "caml_evloop_wait"
external named_value : string -> Obj.t option = "caml_evloop_named_value"

let is_js = match Sys.backend_type with Sys.Other _ -> true | _ -> false
let sources = ref []
let register s = if not is_js then sources := !sources @ [ s ]

let fds = lazy (prim_fds ())
let wake_fd () = fst (Lazy.force fds)
let wake_write_fd () = snd (Lazy.force fds)

let running = ref false
let in_dispatch = ref false
let in_turn = ref false
let in_block = ref false
let external_loop = ref false
let woken = ref false

let notify () =
  if not !woken then (
    woken := true;
    prim_notify (wake_write_fd ()))

let wake () =
  if (not is_js) && (!in_block || (!external_loop && not !in_turn)) then notify ()

let any f = List.exists f !sources

(* clear first: what finishes later wakes again *)
let turn () =
  woken := false;
  prim_clear (wake_fd ());
  in_turn := true;
  Fun.protect ~finally:(fun () -> in_turn := false) @@ fun () ->
  List.fold_left (fun progress s -> s.run_ready () || progress) false !sources

let block () =
  let blocked = List.exists (fun s ->
    s.waiting () && (in_block := true; Fun.protect ~finally:(fun () -> in_block := false) s.block)
  ) !sources in
  if not blocked then prim_wait (wake_fd ())

let run () =
  if not is_js then (
    if !running || !in_dispatch then failwith "Evloop.run: already running (nested call)";
    running := true;
    Fun.protect ~finally:(fun () -> running := false) @@ fun () ->
    let rec go () =
      if turn () || any (fun s -> s.ready ()) then go ()
      else if any (fun s -> s.waiting ()) then (block (); go ()) in
    go ())

let use_external_loop () = external_loop := true
let is_external () = !external_loop

let fd () =
  if is_js then None else (
    use_external_loop ();
    Some (wake_fd ()))

let dispatch () =
  if not is_js then (
    if !running || !in_dispatch then failwith "Evloop.dispatch: nested call";
    in_dispatch := true;
    Fun.protect
      ~finally:(fun () -> in_dispatch := false; if any (fun s -> s.ready ()) then notify ())
      (fun () -> ignore (turn ())))

let busy () = any (fun s -> s.ready () || s.waiting ())

let crashing = ref false

let watch_uncaught_exceptions () =
  ignore (Printexc.backtrace_status ());
  let name = "Printexc.handle_uncaught_exception" in
  Option.iter (fun h ->
    let handler : exn -> bool -> unit = Obj.obj h in
    Callback.register name (fun exn debugger ->
      crashing := true;
      handler exn debugger)
  ) @@ named_value name

let at_exit_registered = ref false

let ensure_loop_at_exit () =
  if not (is_js || !at_exit_registered) then (
    at_exit_registered := true;
    watch_uncaught_exceptions ();

    at_exit (fun () -> if not (!crashing || !running || !in_dispatch) then run ()))
