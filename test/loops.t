Lwt and Eio drive the loop:

  $ ./test_lwt.exe
  task
  job done
  promise resolved by the job's callback
  task posted from Lwt code
  busy after Lwt_main.run: false
  $ ./test_eio.exe
  without start: job done (true)
  started: true
  fiber 2: job done (true)
  fiber 1: job done (true)
