(* The loop at exit, and Evloop.run, with the three sources. *)
open Sources

exception Boom

let () =
  match Sys.argv with
  | [| _; "at-exit" |] ->
    (* a job finishing while the timers wait in their own way interrupts
       them: it is delivered at once, not when the timer fires *)
    after 0.5 (fun () -> p "0.5 s timer fired, on time: %b" (now () >= 5));
    job 0.1 (fun () ->
      p "job done, long before the timer: %b" (now () < 4);
      post (fun () -> p "task posted by the job");
      after 0.1 (fun () -> p "timer set by the job fired, before the other: %b" (now () < 5)));
    post (fun () -> p "first task");
    p "end of the main program"
  | [| _; "run" |] ->
    post (fun () -> raise Boom);
    post (fun () -> p "second task");
    (match Evloop.run () with
     | () -> p "no exception"
     | exception Boom -> p "Evloop.run re-raised Boom");
    Evloop.run ();
    p "after the second run";
    post (fun () -> p "nested run: %s" (match Evloop.run () with
      | () -> "no exception" | exception Failure _ -> "Failure"));
    Evloop.run ();
    p "busy at the end: %b" (Evloop.busy ())
  | [| _; "crash" |] ->
    post (fun () -> p "callback ran (it should not)");
    failwith "main crashed"
  | [| _; "exit" |] ->
    post (fun () -> p "calling exit 3"; exit 3);
    post (fun () -> p "next task ran (it should not)")
  | [| _; "raise" |] ->
    post (fun () -> raise Boom)
  | [| _; "select" |] ->
    (* another loop: Unix.select on Evloop.fd, then dispatch *)
    let fd = Option.get (Evloop.fd ()) in
    job 0.1 (fun () -> p "job done"; post (fun () -> p "task posted by the job"));
    after 0.2 (fun () -> p "timer fired");
    let turns = ref 0 in
    while Evloop.busy () do
      (* the timers' own waiting does not happen here: poll them *)
      ignore (Unix.select [ fd ] [] [] 0.05);
      incr turns;
      Evloop.dispatch ()
    done;
    p "dispatched in several turns: %b" (!turns > 1)
  | _ -> prerr_endline "usage: test_loop at-exit|run|crash|exit|raise|select"; exit 2
