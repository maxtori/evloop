exception Cancelled

type ctx = {
  mutable cancelled : bool;
  mutable hooks : (int * (unit -> unit)) list;
}

let root = { cancelled = false; hooks = [] }

let current = ref root
let next_hook = ref 0

let add_hook c f =
  incr next_hook;
  let id = !next_hook in
  c.hooks <- (id, f) :: c.hooks;
  id

let remove_hook c id = c.hooks <- List.filter (fun (i, _) -> i <> id) c.hooks

let cancel_ctx c =
  if not c.cancelled then (
    c.cancelled <- true;
    let hooks = c.hooks in
    c.hooks <- [];
    List.iter (fun (_, f) -> f ()) (List.rev hooks)
  )

let within c f =
  let saved = !current in
  current := c;
  try f (); current := saved with e -> current := saved; raise e

type _ Effect.t +=
  | Suspend : (('a -> unit) -> unit) * (unit -> unit) -> 'a Effect.t
  | Fork : (unit -> unit) -> unit Effect.t

let suspend ?(cancel = ignore) register = Effect.perform (Suspend (register, cancel))
let fork f = Effect.perform (Fork f)

let rec spawn f =
  let fiber_ctx = !current in
  Effect.Deep.match_with f () {
    Effect.Deep.retc = Fun.id;
    exnc = (function
      | Cancelled when fiber_ctx.cancelled -> ()
      | e -> raise e);
    effc = (fun (type a) (e : a Effect.t) -> match e with
      | Suspend (register, cancel) ->
        Some (fun (k : (a, unit) Effect.Deep.continuation) ->
          let c = !current in
          if c.cancelled then Effect.Deep.discontinue k Cancelled else

          let resumed = ref false in
          let hook = ref 0 in
          let resume v =
            if not !resumed then (
              resumed := true;
              remove_hook c !hook;
              within c (fun () -> Effect.Deep.continue k v)
            ) in
          hook := add_hook c (fun () ->
            if not !resumed then (
              resumed := true;
              cancel ();
              within c (fun () -> Effect.Deep.discontinue k Cancelled)));
          register resume
        )
      | Fork g ->
        Some (fun (k : (a, unit) Effect.Deep.continuation) ->
          spawn g;
          Effect.Deep.continue k ())
      | _ -> None);
  }

module Promise = struct
  type 'a state = Resolved of 'a | Pending of ('a -> unit) list
  type 'a t = 'a state ref
  type 'a resolver = 'a -> unit

  let create () =
    let p = ref (Pending []) in
    let resolve v = match !p with
      | Resolved _ -> invalid_arg "Evloop_direct.Promise: already resolved"
      | Pending waiters ->
        p := Resolved v;
        List.iter (fun w -> w v) (List.rev waiters) in
    (p, resolve)

  let await p = match !p with
    | Resolved v -> v
    | Pending _ ->
      suspend @@ fun resume -> match !p with
      | Resolved v -> resume v
      | Pending ws -> p := Pending (resume :: ws)

  let peek p = match !p with Resolved v -> Some v | Pending _ -> None
end

let async f =
  let p, resolve = Promise.create () in
  fork (fun () -> resolve (f ()));
  p

let all fs = List.map async fs |> List.map Promise.await

let both f g =
  let pf = async f in
  let b = g () in
  (Promise.await pf, b)

let race fs =
  if fs = [] then invalid_arg "Evloop_direct.race: empty list";
  let parent = !current in
  if parent.cancelled then raise Cancelled;
  let branches = List.map (fun f -> ({ cancelled = false; hooks = [] }, f)) fs in
  let p, resolve = Promise.create () in
  let settled = ref false in
  let cancel_branches () = List.iter (fun (c, _) -> cancel_ctx c) branches in

  let settle r =
    if not !settled then (
      settled := true;
      cancel_branches ();
      resolve r) in

  let hook = add_hook parent cancel_branches in
  List.iter (fun (c, f) ->

    if not !settled then
      within c (fun () ->
        fork (fun () ->
          match f () with
          | v -> settle (Ok v)
          | exception Cancelled when c.cancelled -> ()
          | exception e -> settle (Error e))))
    branches;
  let r = Fun.protect ~finally:(fun () -> remove_hook parent hook) (fun () -> Promise.await p) in
  match r with Ok v -> v | Error e -> raise e
