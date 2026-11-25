(** Eio drives {!Evloop}. *)

val start : sw:Eio.Switch.t -> unit
(** Dispatching daemon fiber. *)

val started : unit -> bool

val await : 'a Eio.Promise.t -> 'a
(** Dispatches meanwhile without {!start}. *)
