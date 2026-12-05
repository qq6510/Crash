#!/bin/sh
# Mihomo-only installer

set -e

BRANCH=${BRANCH:-simplify-mihomo-only}
SOURCE_URL=${SOURCE_URL:-https://raw.githubusercontent.com/qq6510/Crash/$BRANCH}
CRASHDIR=${CRASHDIR:-/etc/ShellCrash}
TMPDIR=${TMPDIR:-/tmp/ShellCrash}

printf '%s\n' 'Installing ShellCrash Mihomo-only edition'
mkdir -p "$CRASHDIR" "$TMPDIR"

fetch() {
	url=$1
	output=$2
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL "$url" -o "$output"
	elif command -v wget >/dev/null 2>&1; then
		wget -q "$url" -O "$output"
	else
		printf '%s\n' 'curl or wget is required' >&2
		return 1
	fi
}

archive="$TMPDIR/ShellCrash.tar.gz"
fetch "$SOURCE_URL/bin/ShellCrash.tar.gz" "$archive" || {
	printf '%s\n' 'Failed to download the Mihomo-only package.' >&2
	exit 1
}

mkdir -p "$CRASHDIR"
tar -zxf "$archive" -C "$CRASHDIR"

mkdir -p "$CRASHDIR/configs" "$CRASHDIR/yamls" "$CRASHDIR/tools" "$CRASHDIR/task"
[ -f "$CRASHDIR/configs/ShellCrash.cfg" ] || printf '%s\n' '# Mihomo-only settings' > "$CRASHDIR/configs/ShellCrash.cfg"

if [ -f "$CRASHDIR/scripts/init.sh" ]; then
	CRASHDIR="$CRASHDIR" sh "$CRASHDIR/scripts/init.sh"
elif [ -f "$CRASHDIR/init.sh" ]; then
	CRASHDIR="$CRASHDIR" sh "$CRASHDIR/init.sh"
fi

printf '%s\n' "Installed Mihomo-only runtime to $CRASHDIR" "Place your Mihomo YAML at $CRASHDIR/yamls/config.yaml"
