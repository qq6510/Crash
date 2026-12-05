#!/bin/sh
# Mihomo-only runtime. The user-provided YAML is passed through unchanged.

CRASHDIR=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd) || exit 1
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
CONFIG_PATH="$CRASHDIR/yamls/config.yaml"
TMPDIR=${TMPDIR:-/tmp/ShellCrash}
CORE="$TMPDIR/CrashCore"
FIREWALL="$CRASHDIR/firewall.sh"

[ -r "$CFG_PATH" ] && . "$CFG_PATH"
mkdir -p "$TMPDIR"

log() { printf '%s\n' "$*"; }

find_core() {
	if [ -x "$CORE" ]; then return 0; fi
	if [ -x "$CRASHDIR/CrashCore" ]; then CORE="$CRASHDIR/CrashCore"; return 0; fi
	if command -v mihomo >/dev/null 2>&1; then CORE=$(command -v mihomo); return 0; fi
	if command -v CrashCore >/dev/null 2>&1; then CORE=$(command -v CrashCore); return 0; fi
	if [ -s "$CRASHDIR/CrashCore.tar.gz" ]; then
		mkdir -p "$TMPDIR/core_extract" || return 1
		tar -zxf "$CRASHDIR/CrashCore.tar.gz" -C "$TMPDIR/core_extract" >/dev/null 2>&1 || return 1
		found=$(find "$TMPDIR/core_extract" -type f 2>/dev/null | grep -E '/(mihomo|CrashCore|clash)$' | head -n 1)
		[ -n "$found" ] || return 1
		cp "$found" "$CORE" && chmod 755 "$CORE" && return 0
	fi
	return 1
}

check_config() {
	if [ ! -s "$CONFIG_PATH" ]; then
		log "Missing Mihomo YAML: $CONFIG_PATH" >&2
		return 1
	fi
}

firewall() {
	[ -x "$FIREWALL" ] || { log "Firewall helper not installed: $FIREWALL" >&2; return 1; }
	"$FIREWALL" "$1"
}

is_running() {
	pidof mihomo >/dev/null 2>&1 || pidof CrashCore >/dev/null 2>&1
}

start_service() {
	check_config || return 1
	find_core || { log 'Mihomo executable not found; install a Mihomo core first.' >&2; return 1; }
	if is_running; then
		log 'Mihomo already running.'
		return 0
	fi
	"$CORE" -t -d "$CRASHDIR" -f "$CONFIG_PATH" || { log 'Mihomo YAML validation failed; file was not modified.' >&2; return 1; }
	"$CORE" -d "$CRASHDIR" -f "$CONFIG_PATH" >>"$TMPDIR/Mihomo.log" 2>&1 &
	core_pid=$!
	i=0
	while [ "$i" -lt 10 ]; do
		kill -0 "$core_pid" 2>/dev/null || break
		sleep 1
		i=$((i + 1))	done
	if ! kill -0 "$core_pid" 2>/dev/null; then
		log "Mihomo failed to stay running; see $TMPDIR/Mihomo.log" >&2
		return 1
	fi
	if ! firewall start; then
		kill "$core_pid" 2>/dev/null
		return 1
	fi
	printf '%s\n' "$core_pid" > "$TMPDIR/mihomo.pid"
	log "Mihomo started with $CONFIG_PATH"
}

stop_service() {
	firewall stop || true
	if [ -s "$TMPDIR/mihomo.pid" ]; then
		pid=$(cat "$TMPDIR/mihomo.pid")
		kill "$pid" 2>/dev/null || true
		i=0
		while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 5 ]; do sleep 1; i=$((i + 1)); done
		kill -9 "$pid" 2>/dev/null || true
		rm -f "$TMPDIR/mihomo.pid"
	fi
	# Legacy process names are stopped only for a prior ShellCrash-managed instance.
	log 'Mihomo stopped and transparent rules removed.'
}

status_service() { if is_running; then log 'Mihomo is running'; else log 'Mihomo is stopped'; fi; }

case "${1:-}" in
start) start_service ;;
stop) stop_service ;;
restart) stop_service && start_service ;;
status) status_service ;;
start_firewall) firewall start ;;
stop_firewall) firewall stop ;;
debug)
	check_config && find_core || exit 1
	exec "$CORE" -d "$CRASHDIR" -f "$CONFIG_PATH"
	;;
-h|--help|help)
	printf '%s\n' 'Usage: start.sh {start|stop|restart|status|debug|start_firewall|stop_firewall}'
	;;
*) log "Unknown runtime command: ${1:-}" >&2; exit 2 ;;
esac
