let () = Evloop.use_external_loop ()

let () = match Evloop.fd () with
  | None -> ()
  | Some fd ->
    let fd = Lwt_unix.of_unix_file_descr ~blocking:false ~set_flags:false fd in
    let rec loop () =
      Lwt.bind (Lwt_unix.wait_read fd) (fun () ->
        (try Evloop.dispatch () with exn -> !Lwt.async_exception_hook exn);
        Lwt.bind (Lwt.pause ()) loop) in
    Lwt.async loop

let linked () = ()
