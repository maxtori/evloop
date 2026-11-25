# evloop

One event loop shared by libraries with native backends (fetch, idb). Does nothing on JS/Wasm.

- Libraries register `Evloop.source`s; one wakeup fd (eventfd/pipe), written by worker threads.
- The loop runs at exit, or with `Evloop.run`.
- Other loops: `evloop.lwt`, `evloop.eio` (`Evloop_eio.start ~sw`), or `Evloop.fd` + `Evloop.dispatch`.
- `evloop.direct`: shared fibers (effects) for `fetch.direct` and `idb.direct`.
- Rust staticlibs: `sh %{libexec:evloop:localize.sh} IN.a OUT.a PREFIX` keeps only `PREFIX*` global, so several link together.

```sh
make && make test
```
