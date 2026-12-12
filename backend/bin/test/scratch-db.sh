set -euo pipefail
source backend/bin/scratch-db.sh

scratch=$(RUNNER_TEMP="$1" scratch_directory nba-scratch-tests)
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/runner" "$scratch/temp"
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

reject() {
	if "$@" >"$scratch/output" 2>&1; then
		echo "Unexpected success: $*" >&2
		exit 1
	fi
}

db="$scratch/explicit.db"
repo=$PWD
[[ $(cd "$scratch" && validate_scratch_db "$db") == "$db" ]]
(cd "$scratch" && RUNNER_TEMP="$repo/prisma" reject validate_scratch_db "$repo/prisma/dev.db")
RUNNER_TEMP="$scratch" reject validate_scratch_db /etc/outside.db
mkdir "$scratch/directory.db" "$scratch/parent"
for path in relative.db "$scratch/invalid.sqlite" "$scratch/directory.db" "$scratch/absent/file.db"; do
	reject validate_scratch_db "$path"
done
for suffix in $'\n' '?'; do
	mkdir "$scratch/parent$suffix"
	ln -s "$scratch/parent$suffix" "$scratch/alias"
	for parent in "$scratch/parent$suffix" "$scratch/alias"; do
		reject validate_scratch_db "$parent/file.db"
		RUNNER_TEMP="$parent" reject scratch_directory test
	done
	unlink "$scratch/alias"
done

printf 'preserve\n' > "$scratch/target"
cp "$scratch/target" "$db"
reject make db-new NAME=check_path DB_PATH="$db?x=copy.db"
grep -Fq 'Use an absolute DB_PATH without URL delimiters (?, #, %).' "$scratch/output"
cmp "$scratch/target" "$db"
rm "$db"
for suffix in '' -wal -shm -journal; do
	file="$db$suffix"
	cp "$scratch/target" "$file"
	[[ $(validate_scratch_db "$db") == "$db" ]]
	rm "$file"
	for kind in hard symbolic; do
		if [[ $kind == hard ]]; then
			ln "$scratch/target" "$file"
		else
			ln -s "$scratch/target" "$file"
		fi
		reject validate_scratch_db "$db"
		reject make db-fresh DB_PATH="$db"
		[[ $(cat "$file") == preserve && $(cat "$scratch/target") == preserve ]]
		if [[ $kind == hard ]]; then
			[[ $(stat -c %h "$scratch/target") == 2 ]]
		else
			[[ -L $file ]]
		fi
		unlink "$file"
	done
done

sqlite3 "$db" 'CREATE TABLE Original(value); INSERT INTO Original VALUES (42);'
cp "$db" "$scratch/original"
for suffix in -wal -shm -journal; do
	cp "$scratch/target" "$db$suffix"
	reject make db-fresh DB_PATH="$db"
	grep -qi 'checkpoint' "$scratch/output"
	cmp "$scratch/target" "$db$suffix"
	cmp "$scratch/original" "$db"
	rm "$db$suffix"
done
reject make db-fresh DB_PATH="$db" SEED_CHECK_MODE=invalid
grep -q SEED_CHECK_MODE "$scratch/output"
cmp "$scratch/original" "$db"
make db-fresh DB_PATH="$db" TEAM= >"$scratch/output" 2>&1 || { cat "$scratch/output"; exit 1; }
[[ $(sqlite3 "$db" 'SELECT count(*) FROM Team') == 32 ]]
[[ $(sqlite3 "$db" "SELECT count(*) FROM sqlite_schema WHERE name='Original'") == 0 ]]
echo 'Scratch database checks passed'
