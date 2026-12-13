module Value = Seed.Value

let with_db ?read_only path use =
  Seed.Sql.with_db ?read_only path (fun db ->
      Seed.Sql.exec db "PRAGMA foreign_keys=ON";
      use db)

let exec = Seed.Sql.exec
let query db ?params sql = Seed.Sql.query db ?params sql

let one db ?params sql =
  match Seed.Sql.query_one db ?params sql with
  | Some row -> row
  | None -> Expect.fail "Expected a row from %s" sql

let rows_as_strings rows =
  List.map
    (fun row ->
      String.concat ", "
        (List.map (fun (key, value) -> key ^ "=" ^ Value.to_string value) row))
    rows
