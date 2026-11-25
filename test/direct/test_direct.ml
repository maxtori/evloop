(* Fibers (evloop.direct) waiting for the toy sources. *)
open Sources
module D = Evloop_direct

(* wait for a job on a thread, in direct style *)
let job_result s v = D.suspend (fun resume -> job s (fun () -> resume v))

exception Boom

let () =
  D.spawn (fun () ->
    p "fiber: start";
    p "fiber: job gave %d" (job_result 0.05 1);
    let a, b = D.both (fun () -> job_result 0.1 "slow") (fun () -> job_result 0.05 "fast") in
    p "both: %s %s" a b;
    p "all: %s" (String.concat " " (List.map string_of_int
      (D.all [ (fun () -> job_result 0.1 3); (fun () -> job_result 0.05 2); (fun () -> 1) ])));
    let cancelled = ref false in
    let r = D.race [
      (fun () -> Fun.protect ~finally:(fun () -> cancelled := true) (fun () -> job_result 0.3 "slow"));
      (fun () -> job_result 0.05 "fast") ] in
    p "race: %s; the loser was cancelled: %b" r !cancelled;
    (* race passes a branch's exception to its caller *)
    p "exception through race: %s"
      (match D.race [ (fun () -> job_result 0.05 (); raise Boom) ] with
       | () -> "none" | exception Boom -> "Boom"));
  D.spawn (fun () -> post (fun () -> ()); p "second fiber, before the first job");
  p "main program done"
