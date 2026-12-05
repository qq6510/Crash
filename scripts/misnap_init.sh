#!/bin/sh
# Xiaomi snapshot firewall include compatibility shim.
# Legacy SSH, kernel-module, and host-firewall patches are intentionally retired.

CRASHDIR=$(uci -q get firewall.ShellCrash.path 2>/dev/null | sed 's|/misnap_init\.sh$||')
[ -n "$CRASHDIR" ] || {
	printf '%s\n' 'Cannot determine ShellCrash install directory from UCI.' >&2
	exit 1
}

case "${1:-}" in
init|start|'')
	[ -x "$CRASHDIR/start.sh" ] || { printf 'Runtime not found: %s/start.sh\n' "$CRASHDIR" >&2; exit 1; }
	exec "$CRASHDIR/start.sh" start
	;;
*)
	printf '%s\n' 'Only init/start are supported; device patching helpers have been retired.' >&2
	exit 2
	;;
esac
