exception Error of string

let fail fmt = Printf.ksprintf (fun message -> raise (Error message)) fmt

let check db operation = function
  | Sqlite3.Rc.OK | Sqlite3.Rc.DONE | Sqlite3.Rc.ROW -> ()
  | rc ->
      fail "%s: %s (%s)" operation (Sqlite3.Rc.to_string rc) (Sqlite3.errmsg db)

let to_data : Value.t -> Sqlite3.Data.t = function
  | Null -> NULL
  | Int value -> INT (Int64.of_int value)
  | Float value -> FLOAT value
  | Text value -> TEXT value

let of_data : Sqlite3.Data.t -> Value.t = function
  | NULL | NONE -> Null
  | INT value -> Int (Int64.to_int value)
  | FLOAT value -> Float value
  | TEXT value | BLOB value -> Text value

let open_db ?(read_only = false) path =
  let db =
    if read_only then Sqlite3.db_open ~mode:`READONLY path
    else Sqlite3.db_open path
  in
  Sqlite3.busy_timeout db 5000;
  db

let close db = ignore (Sqlite3.db_close db)

let with_db ?read_only path run =
  let db = open_db ?read_only path in
  Fun.protect ~finally:(fun () -> close db) (fun () -> run db)

let exec db sql = check db sql (Sqlite3.exec db sql)

let with_statement db sql params run =
  let stmt = Sqlite3.prepare db sql in
  Fun.protect
    ~finally:(fun () -> ignore (Sqlite3.finalize stmt))
    (fun () ->
      List.iteri
        (fun index value ->
          check db sql (Sqlite3.bind stmt (index + 1) (to_data value)))
        params;
      run stmt)

let query db ?(params = []) sql : Value.row list =
  with_statement db sql params (fun stmt ->
      let rec rows acc =
        match Sqlite3.step stmt with
        | Sqlite3.Rc.ROW ->
            let row =
              List.init (Sqlite3.column_count stmt) (fun index ->
                  ( Sqlite3.column_name stmt index,
                    of_data (Sqlite3.column stmt index) ))
            in
            rows (row :: acc)
        | Sqlite3.Rc.DONE -> List.rev acc
        | rc ->
            check db sql rc;
            List.rev acc
      in
      rows [])

let query_one db ?params sql =
  match query db ?params sql with row :: _ -> Some row | [] -> None

let exists db ?params sql = Option.is_some (query_one db ?params sql)

let run db ?(params = []) sql =
  with_statement db sql params (fun stmt -> check db sql (Sqlite3.step stmt))

let insert db table (row : Value.row) =
  let columns =
    List.map (fun (name, _) -> Printf.sprintf {|"%s"|} name) row
    |> String.concat ", "
  in
  let placeholders = List.map (fun _ -> "?") row |> String.concat ", " in
  run db ~params:(List.map snd row)
    (Printf.sprintf {|INSERT INTO "%s" (%s) VALUES (%s)|} table columns
       placeholders);
  Int64.to_int (Sqlite3.last_insert_rowid db)
