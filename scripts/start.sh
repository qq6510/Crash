#!/bin/sh

# ShellCrash Mihomo-only runtime wrapper.
# mihomo reads yamls/config.yaml directly and this script does not rewrite it.

CRASHDIR=$(
	cd "$(dirname "$0")" 2>/dev/null && pwd
)
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
CONFIG_PATH="$CRASHDIR/yamls/config.yaml"
TMPDIR="${TMPDIR:-/tmp/ShellCrash}"
CORE="$TMPDIR/CrashCore"

mkdir -p "$TMPDIR" "$CRASHDIR/yamls"

[ -f "$CFG_PATH" ] && . "$CFG_PATH" >/dev/null 2>&1

crash_core_name() {
	if [ -n "$(pidof CrashCore 2>/dev/null)" ] || [ -n "$(pidof mihomo 2>/dev/null)" ]; then
		return 0
	fi
	return 1
}

check_config() {
	if [ ! -s "$CONFIG_PATH" ]; then
		cat >&2 <<EOF
Missing Mihomo configuration:
  $CONFIG_PATH

Place your YAML configuration there. Mihomo will read it unchanged.
EOF
		return 1
	fi
	return 0
}

find_core() {
	for candidate in "$TMPDIR/CrashCore" "$CRASHDIR/CrashCore" "$CRASHDIR/CrashCore.tar.gz"; do
		[ -x "$candidate" ] && { CORE="$candidate"; return 0; }
	done
	command -v mihomo 2>/dev/null && return 0
	command -v CrashCore 2>/dev/null && return 0
	return 1
}

start_mihomo() {
	check_config || return 1
	find_core || {
		echo "Mihomo core not found." >&2
		return 1
	}

	if crash_core_name; then
		echo "Mihomo is already running; stopping the existing instance."
		stop_mihomo
	fi

	if [ -f "$CRASHDIR/CrashCore.tar.gz" ] && [ ! -x "$CORE" ]; then
		if command -v tar >/dev/null 2>&1; then
			tar -zxf "$CRASHDIR/CrashCore.tar.gz" -C "$TMPDIR" >/dev/null 2>&1
		fi
	fi

	case "$CORE" in
	*.tar.gz) echo "Mihomo core archive not extracted." >&2; return 1 ;;
	esac

	nohup "$CORE" -d "$CRASHDIR" -f "$CONFIG_PATH" >/dev/null 2>&1 &

	sleep 1
	if crash_core_name; then
		start_firewall >/dev/null 2>&1 || return 1
		cat >"$TMPDIR/mihomo_started" <<EOF
$CONFIG_PATH
EOF
		echo "Mihomo started with $CONFIG_PATH"
		return 0
	fi

	echo "Mihomo failed to start. Run: $CORE -t -d $CRASHDIR -f $CONFIG_PATH" >&2
	return 1
}

stop_mihomo() {
	stop_firewall >/dev/null 2>&1 || true
	for name in mihomo CrashCore; do
		pids=$(pidof "$name" 2>/dev/null) && [ -n "$pids" ] && kill -9 $pids >/dev/null 2>&1 || true
	done
	rm -f "$TMPDIR/mihomo_started"
}

status_mihomo() {
	if crash_core_name; then
		echo "Mihomo is running"
		[ -f "$TMPDIR/mihomo_started" ] && echo "Config: $(cat "$TMPDIR/mihomo_started")"
	else
		echo "Mihomo is stopped"
	fi
}

start_firewall() {
	[ -x "$CRASHDIR/start.sh" ] || return 1
	"$CRASHDIR/start.sh" start_firewall
}

stop_firewall() {
	[ -x "$CRASHDIR/start.sh" ] || return 0
	"$CRASHDIR/start.sh" stop_firewall
}

case "${1:-}" in
start)
	start_mihomo
	;;
stop)
	stop_mihomo
	;;
restart)
	stop_mihomo
	start_mihomo
	;;
status)
	status_mihomo
	;;
debug)
	check_config || exit 1
	find_core || exit 1
	"$CORE" -d "$CRASHDIR" -f "$CONFIG_PATH"
	;;
-h|--help|help)
	cat <<EOF
crash start   Start Mihomo and transparent proxy rules
crash stop    Stop Mihomo and remove transparent proxy rules
crash restart Restart Mihomo
crash status  Show Mihomo status
crash debug   Run Mihomo in foreground
EOF
	;;
*)
	echo "Usage: crash {start|stop|restart|status|debug|-h}" >&2
	exit 2
	;;
esac
