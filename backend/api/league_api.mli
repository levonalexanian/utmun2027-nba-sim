type auth

val auth : bind_address:string -> auth

val routes :
  auth:auth -> db_path:string -> migrations_dir:string -> Dream.route list
