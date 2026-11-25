(* Three toy sources, one of each kind:
   - tasks: closures, always ready;
   - timers: wait in their own way (Unix.select with a timeout, like a
     source with its own reactor), interrupted by the wakeup fd;
   - jobs: run on threads, signal the wakeup fd when done. *)

let t0 = Unix.gettimeofday ()
let p fmt = Printf.ksprintf print_endline fmt

(* Time in tenths of a second, for coarse ordering checks. *)
let now () = int_of_float ((Unix.gettimeofday () -. t0) *. 10.)

(* ---- Tasks *)

let tasks : (unit -> unit) Queue.t = Queue.create ()

let tasks_source = {
  Evloop.run_ready = (fun () ->
    let ran = not (Queue.is_empty tasks) in
    (* only those queued before the turn: the others run next turn *)
    let n = Queue.length tasks in
    for _ = 1 to n do (Queue.pop tasks) () done;
    ran);
  ready = (fun () -> not (Queue.is_empty tasks));
  waiting = (fun () -> false);
  block = (fun () -> false);
}

(* ---- Timers *)

let timers : (float * (unit -> unit)) list ref = ref []

let timers_source = {
  Evloop.run_ready = (fun () ->
    let t = Unix.gettimeofday () in
    let due, later = List.partition (fun (d, _) -> d <= t) !timers in
    timers := later;
    List.iter (fun (_, f) -> f ()) (List.sort compare due);
    due <> []);
  ready = (fun () -> false);
  waiting = (fun () -> !timers <> []);
  block = (fun () ->
    let next = List.fold_left (fun m (d, _) -> Float.min m d) Float.infinity !timers in
    let timeout = Float.max 0. (next -. Unix.gettimeofday ()) in
    ignore (Unix.select [ Evloop.wake_fd () ] [] [] timeout);
    true);
}

(* ---- Jobs on threads *)

let lock = Mutex.create ()
let done_jobs : (unit -> unit) Queue.t = Queue.create ()
let running_jobs = ref 0

let signal () =
  let b = Bytes.make 8 '\000' in
  Bytes.set b 0 '\001';
  ignore (Unix.single_write (Evloop.wake_write_fd ()) b 0 8)

let jobs_source = {
  Evloop.run_ready = (fun () ->
    Mutex.lock lock;
    let l = List.of_seq (Queue.to_seq done_jobs) in
    Queue.clear done_jobs;
    Mutex.unlock lock;
    running_jobs := !running_jobs - List.length l;
    List.iter (fun f -> f ()) l;
    l <> []);
  ready = (fun () -> false);
  waiting = (fun () -> !running_jobs > 0);
  block = (fun () -> false);
}

let () =
  Evloop.register tasks_source;
  Evloop.register timers_source;
  Evloop.register jobs_source

let post f = Evloop.ensure_loop_at_exit (); Queue.push f tasks; Evloop.wake ()
let after s f = Evloop.ensure_loop_at_exit (); timers := (Unix.gettimeofday () +. s, f) :: !timers; Evloop.wake ()

let job s f =
  Evloop.ensure_loop_at_exit ();
  incr running_jobs;
  ignore (Thread.create (fun () ->
    Thread.delay s;
    Mutex.lock lock;
    Queue.push f done_jobs;
    Mutex.unlock lock;
    signal ()) ())
