type t = {
  status : Dream.status;
  code : string;
  message : string;
  details : Json.t;
  headers : (string * string) list;
}

exception Api of t

let make ?(details = Json.null) ?(headers = []) status code message =
  { status; code; message; details; headers }

let raise ?details ?headers status code message =
  Stdlib.raise (Api (make ?details ?headers status code message))

let invalid ?field message =
  let details =
    Option.map (fun name -> Json.obj [ ("field", Json.string name) ]) field
  in
  raise ?details `Bad_Request "INVALID_REQUEST" message

let body_reference field lookup =
  Lwt.catch lookup (function
    | Api error when error.status = `Not_Found -> invalid ~field error.message
    | exn -> Lwt.fail exn)

let not_found message = raise `Not_Found "NOT_FOUND" message

let conflict ?(code = "CONFLICT") ?details message =
  raise ?details `Conflict code message

let unavailable message = raise `Service_Unavailable "UNAVAILABLE" message

let json e =
  Json.obj
    [
      ("code", Json.string e.code);
      ("message", Json.string e.message);
      ("details", e.details);
    ]
