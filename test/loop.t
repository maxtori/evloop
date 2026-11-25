The loop at exit: a job finishing on a thread interrupts the timers' own
waiting, and everything runs once the main program is done.

  $ ./test_loop.exe at-exit
  end of the main program
  first task
  job done, long before the timer: true
  task posted by the job
  timer set by the job fired, before the other: true
  0.5 s timer fired, on time: true

Evloop.run re-raises a callback's exception; the next run goes on:

  $ ./test_loop.exe run
  Evloop.run re-raised Boom
  second task
  after the second run
  nested run: Failure
  busy at the end: false

How a program ends:

  $ ./test_loop.exe crash
  Fatal error: exception Failure("main crashed")
  [2]
  $ ./test_loop.exe exit
  calling exit 3
  [3]
  $ ./test_loop.exe raise
  Fatal error: exception Dune__exe__Test_loop.Boom
  [2]

Driven by another loop (Unix.select on Evloop.fd, then Evloop.dispatch):

  $ ./test_loop.exe select
  job done
  task posted by the job
  timer fired
  dispatched in several turns: true

On JS and Wasm, nothing to do:

  $ node test_js.bc.js
  fd: None
  busy: false
  $ node test_js.bc.wasm.js
  fd: None
  busy: false
