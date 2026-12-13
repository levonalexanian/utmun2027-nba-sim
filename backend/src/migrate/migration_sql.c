#include <caml/alloc.h>
#include <caml/custom.h>
#include <caml/fail.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/threads.h>
#include <sqlite3.h>
#include <string.h>

static int authorize(void *denied, int action, const char *verb,
                     const char *arg, const char *schema, const char *source)
{
    if (action != SQLITE_TRANSACTION)
        return SQLITE_OK;
    sqlite3_snprintf(16, denied, "%s", verb);
    return SQLITE_DENY;
}

CAMLprim value nba_migration_exec(value handle, value sql)
{
    CAMLparam2(handle, sql);
    /* sqlite3-ocaml 5.4.2 stores a pointer to db_wrap whose first field is sqlite3 *. */
    if (strcmp(Custom_ops_val(handle)->identifier, "sqlite3_ocaml_db_wrap") != 0)
        caml_failwith("unsupported SQLite binding");
    void *wrapper;
    sqlite3 *db;
    memcpy(&wrapper, Data_custom_val(handle), sizeof wrapper);
    memcpy(&db, wrapper, sizeof db);
    if (!db)
        caml_failwith("closed SQLite connection");

    char denied[16] = "";
    char *script = caml_stat_strdup(String_val(sql));
    caml_release_runtime_system();
    int rc = sqlite3_set_authorizer(db, authorize, denied);
    if (rc == SQLITE_OK) {
        rc = sqlite3_exec(db, script, NULL, NULL, NULL);
        sqlite3_set_authorizer(db, NULL, NULL);
    }
    caml_acquire_runtime_system();
    caml_stat_free(script);
    if (denied[0])
        CAMLreturn(caml_copy_string(denied));
    if (rc != SQLITE_OK)
        caml_failwith(sqlite3_errmsg(db));
    CAMLreturn(caml_copy_string(""));
}
