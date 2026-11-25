(** Fibers on effect handlers, shared by fetch.direct and idb.direct. JS: [--effects=cps]. *)

exception Cancelled

val spawn : (unit -> unit) -> unit
(** Runs until the first suspension. *)

val fork : (unit -> unit) -> unit

val suspend : ?cancel:(unit -> unit) -> (('a -> unit) -> unit) -> 'a
(** [suspend register]: [register resume]; first [resume v] resumes with [v]. *)

module Promise : sig
  type 'a t
  type 'a resolver = 'a -> unit

  val create : unit -> 'a t * 'a resolver
  val await : 'a t -> 'a
  val peek : 'a t -> 'a option
end

val async : (unit -> 'a) -> 'a Promise.t
val all : (unit -> 'a) list -> 'a list
val both : (unit -> 'a) -> (unit -> 'b) -> 'a * 'b

val race : (unit -> 'a) list -> 'a
(** First to finish wins; the others are cancelled. *)
