Fibers (evloop.direct) waiting for work on threads, natively:

  $ ./test_direct.exe
  fiber: start
  second fiber, before the first job
  main program done
  fiber: job gave 1
  both: slow fast
  all: 3 2 1
  race: fast; the loser was cancelled: true
  exception through race: Boom

On JS and Wasm (effects in CPS):

  $ node test_js_direct.bc.js
  resumed with 42
  both: 1 2
  $ node test_js_direct.bc.wasm.js
  resumed with 42
  both: 1 2
