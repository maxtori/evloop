(** One event loop for native backends; does nothing on JS. *)

type source = {
  run_ready : unit -> bool;  (** Run what can run now; true if anything ran. *)
  ready : unit -> bool;  (** Something can run now. *)
  waiting : unit -> bool;  (** Work in progress that finishes by itself. *)
  block : unit -> bool;  (** Wait in its own way until work or {!wake_fd}; false: don't. *)
}

val register : source -> unit
val wake_fd : unit -> Unix.file_descr
val wake_write_fd : unit -> Unix.file_descr
(** Write 8 bytes to wake the loop (any thread). *)

val wake : unit -> unit
(** Work added outside a turn. *)

val ensure_loop_at_exit : unit -> unit

val run : unit -> unit
(** Until no source is ready or waiting. Re-raises callbacks' exceptions. *)

val use_external_loop : unit -> unit
val is_external : unit -> bool
val fd : unit -> Unix.file_descr option
(** Calls {!use_external_loop}; [None] on JS. *)

val dispatch : unit -> unit
(** One turn; let the other loop run resumed code before the next. *)

val busy : unit -> bool
