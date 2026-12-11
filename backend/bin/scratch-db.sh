nba_scratch_project=$(realpath -e -- "$(dirname -- "${BASH_SOURCE[0]}")/../..") || return

scratch_directory() {
	local root
	root=$(realpath -e -- "${RUNNER_TEMP:-${TMPDIR:-/tmp}}") || return
	mktemp -d -- "$root/$1.XXXXXXXX"
}

validate_scratch_db() {
	local path=$1 dir sessions temp suffix file
	if [[ $path != /* || $path != *.db ]]; then
		echo 'Use an absolute scratch DB_PATH ending in .db' >&2
		return 1
	fi
	dir=$(realpath -e -- "$(dirname -- "$path")") || return
	sessions=$(realpath -m -- "$nba_scratch_project/../local/conversations") || return
	case "$dir" in
		/tmp|/tmp/*|"$sessions"/*) ;;
		*)
			temp=$(realpath -e -- "${RUNNER_TEMP:-${TMPDIR:-/tmp}}") || return
			if [[ $temp == / || ( $dir != "$temp" && $dir != "$temp/"* ) ]]; then
				echo 'Use a scratch DB_PATH under a temporary directory or your local/conversations session' >&2
				return 1
			fi
			;;
	esac
	path="$dir/$(basename -- "$path")"
	if [[ ! -d $dir || $path == "$(realpath -m -- "$nba_scratch_project/prisma/dev.db")" ]]; then
		echo 'Use a scratch DB_PATH with an existing parent directory' >&2
		return 1
	fi
	for suffix in '' -wal -shm -journal; do
		file="$path$suffix"
		if [[ -L $file || ( -e $file && ! -f $file ) ]]; then
			echo "Expected a regular scratch DB file: $file" >&2
			return 1
		fi
		if [[ -f $file && $(stat -c %h -- "$file") != 1 ]]; then
			echo "Expected a scratch DB file with no hard links: $file" >&2
			return 1
		fi
	done
	printf '%s\n' "$path"
}

replace_scratch_db() {
	local path
	path=$(validate_scratch_db "$1") || return
	rm -f -- "$path" "$path-wal" "$path-shm" "$path-journal" || return
	printf '%s\n' "$path"
}
