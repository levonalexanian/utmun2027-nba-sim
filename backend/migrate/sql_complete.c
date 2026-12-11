#include <caml/fail.h>
#include <caml/mlvalues.h>
#include <sqlite3.h>

CAMLprim value nba_migration_sql_complete(value sql)
{
    int result = sqlite3_complete(String_val(sql));
    if (result == SQLITE_NOMEM)
        caml_raise_out_of_memory();
    return Val_bool(result == 1);
}
