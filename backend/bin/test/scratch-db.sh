set -euo pipefail
source backend/bin/scratch-db.sh

scratch=$(realpath -e -- "$1")
mkdir -p "$scratch/runner" "$scratch/temp"
(
	RUNNER_TEMP="$scratch/runner" TMPDIR="$scratch/temp"
	default=$(scratch_directory nba-scratch-test)
	[[ $default == "$RUNNER_TEMP/nba-scratch-test."* ]]
	unset RUNNER_TEMP
	default=$(scratch_directory nba-scratch-test)
	[[ $default == "$TMPDIR/nba-scratch-test."* ]]
	unset TMPDIR
	default=$(scratch_directory nba-scratch-test)
	[[ $default == /tmp/nba-scratch-test.* ]]
	rmdir -- "$default"
)

db="$scratch/explicit.db"
for suffix in '' -wal -shm -journal; do
	printf 'scratch\n' > "$db$suffix"
done
[[ $(validate_scratch_db "$db") == "$db" ]]
[[ -f $db-wal ]]
[[ $(replace_scratch_db "$db") == "$db" ]]
for suffix in '' -wal -shm -journal; do
	[[ ! -e $db$suffix ]]
done

printf 'preserve\n' > "$scratch/target"
ln -s "$scratch/target" "$db-wal"
if replace_scratch_db "$db"; then
	echo 'Accepted a symlink SQLite sidecar' >&2
	exit 1
fi
ln -s "$scratch/target" "$scratch/linked.db"
if validate_scratch_db "$scratch/linked.db"; then
	echo 'Accepted a symlink database' >&2
	exit 1
fi
repo=$PWD
[[ $(cd "$scratch" && validate_scratch_db "$scratch/from-other-dir.db") == "$scratch/from-other-dir.db" ]]
if (cd "$scratch" && RUNNER_TEMP="$repo/prisma" validate_scratch_db "$repo/prisma/dev.db"); then
	echo 'Accepted the development database' >&2
	exit 1
fi
[[ $(cat "$scratch/target") == preserve ]]
echo 'Scratch database checks passed'
