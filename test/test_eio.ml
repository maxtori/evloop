(* Eio drives the loop: with the dispatching fiber, and without it (fibers
   waiting in Evloop_eio.await dispatch). *)
open Sources

let wait_job s =
  let promise, resolver = Eio.Promise.create () in
  job s (fun () -> Eio.Promise.resolve resolver (now ()));
  Evloop_eio.await promise

let () =
  Eio_main.run @@ fun _ ->
  p "without start: job done (%b)" (wait_job 0.1 >= 1);
  Eio.Switch.run @@ fun sw ->
  Evloop_eio.start ~sw;
  p "started: %b" (Evloop_eio.started ());
  Eio.Fiber.both
    (fun () -> p "fiber 1: job done (%b)" (wait_job 0.2 >= 2))
    (fun () -> p "fiber 2: job done (%b)" (wait_job 0.1 >= 1))
