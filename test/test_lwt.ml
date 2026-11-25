(* Lwt drives the loop: sources' work is dispatched from the Lwt loop. *)
open Sources
let () = Evloop_lwt.linked ()

let () =
  Lwt_main.run begin
    let waiter, wakener = Lwt.wait () in
    job 0.1 (fun () -> p "job done"; Lwt.wakeup_later wakener ());
    post (fun () -> p "task");
    Lwt.bind waiter (fun () ->
      p "promise resolved by the job's callback";
      post (fun () -> p "task posted from Lwt code");
      Lwt_unix.sleep 0.1)
  end;
  p "busy after Lwt_main.run: %b" (Evloop.busy ())
