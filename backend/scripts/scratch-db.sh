scratch_realpath() {
	local resolved
	IFS= read -r -d '' resolved < <(realpath -z "$1" -- "$2") || return
	if [[ $resolved == *$'\n'* || $resolved == *'?'* ]]; then
		echo 'Scratch paths cannot contain newlines or question marks' >&2
		return 1
	fi
	printf '%s\n' "$resolved"
}

nba_scratch_source=$(scratch_realpath -e "${BASH_SOURCE[0]}") || return
nba_scratch_project=${nba_scratch_source%/*/*/*}

scratch_directory() {
	local root
	root=$(scratch_realpath -e "${RUNNER_TEMP:-${TMPDIR:-/tmp}}") || return
	mktemp -d -- "$root/$1.XXXXXXXX"
}

validate_scratch_db() {
	local path=$1 dir sessions temp suffix file
	if [[ $path != /* || $path != *.db || $path == *'?'* || $path == *$'\n'* ]]; then
		echo 'Use an absolute scratch DB_PATH ending in .db without newlines or question marks' >&2
		return 1
	fi
	dir=$(scratch_realpath -e "${path%/*}/") || return
	sessions=$(scratch_realpath -m "$nba_scratch_project/../local/conversations") || return
	case "$dir" in
		/tmp|/tmp/*|"$sessions"/*) ;;
		*)
			temp=$(scratch_realpath -e "${RUNNER_TEMP:-${TMPDIR:-/tmp}}") || return
			if [[ $temp == / || ( $dir != "$temp" && $dir != "$temp/"* ) ]]; then
				echo 'Use a scratch DB_PATH under a temporary directory or your local/conversations session' >&2
				return 1
			fi
			;;
	esac
	path="$dir/${path##*/}"
	if [[ ! -d $dir || $path == "$(scratch_realpath -m "$nba_scratch_project/backend/dev.db")" ]]; then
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
