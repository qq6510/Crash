#!/bin/sh
# Firewall integration for Mihomo-only installations.
# Routing policy belongs in yamls/config.yaml (for example tun.auto-route).
# Do not alter host firewall rules outside the explicitly managed scope.

CRASHDIR=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd) || exit 1
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
[ -r "$CFG_PATH" ] && . "$CFG_PATH"

case "${1:-}" in
start)
	# Mihomo owns routes and tun firewall setup when enabled in its YAML.
	# Transparent REDIR/TProxy rules must be managed by the router/firewall
	# integration appropriate to the host; never guess interface/subnet policy.
	if [ "${tun_auto_route:-0}" = 1 ]; then
		exit 0
	fi
	printf '%s\n' 'No host firewall rules installed; configure routing in Mihomo YAML or the host firewall.'
	;;
stop)
	# No host rules are installed by this helper, so preserve unrelated rules.
	exit 0
	;;
*)
	printf '%s\n' "Usage: $0 {start|stop}" >&2
	exit 2
	;;
esac
