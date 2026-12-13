#include <caml/mlvalues.h>
#include <caml/unixsupport.h>
#include <errno.h>
#include <fcntl.h>
#include <string.h>

CAMLprim value nba_static_open(value directory, value name, value is_directory)
{
    caml_unix_check_path(name, "openat");
    const char *part = String_val(name);
    if (strchr(part, '/') || !strcmp(part, "..") || !strcmp(part, "."))
        caml_unix_error(EINVAL, "openat", name);
    int flags = O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC;
    if (Bool_val(is_directory))
        flags |= O_DIRECTORY;
    int fd = openat(Int_val(directory), part, flags);
    if (fd < 0)
        caml_uerror("openat", name);
    return Val_int(fd);
}
