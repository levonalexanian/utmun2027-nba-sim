let uri ?(write = true) path =
  let path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let path = Uri.pct_encode ~component:`Path path in
  Uri.make ~scheme:"sqlite3" ~path () |> fun uri ->
  Uri.with_query' uri
    [
      ("busy_timeout", "5000");
      ("create", "false");
      ("write", string_of_bool write);
    ]
