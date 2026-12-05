#!/bin/sh
# Minimal installation initialization for the Mihomo-only runtime.
# This file may be sourced by the installer, so avoid changing its shell options.

version=1.9.1-mihomo

setconfig() {
	key=$1
	value=$2
	file=${3:-$CRASHDIR/configs/ShellCrash.cfg}
	[ -n "$key" ] && [ -n "$file" ] || return 1
	if grep -q "^${key}=" "$file" 2>/dev/null; then
		tmpfile="${file}.tmp.$$"
		awk -v key="$key" -v value="$value" 'BEGIN { replaced=0 } index($0, key "=")==1 { if (!replaced) print key "=" value; replaced=1; next } { print } END { if (!replaced) print key "=" value }' "$file" > "$tmpfile" && mv "$tmpfile" "$file"
	else
		printf '%s=%s\n' "$key" "$value" >> "$file"
	fi
}

choose_install_dir() {
	printf '%s\n' '选择 ShellCrash 安装目录：' ' 1) /etc/ShellCrash' ' 2) /usr/share/ShellCrash' ' 3) 当前用户目录 ~/.local/share/ShellCrash' ' 4) 手动输入目录' ' 0) 取消'
	printf '> '
	read -r choice
	case "$choice" in
	1) CRASHDIR=/etc/ShellCrash ;;
	2) CRASHDIR=/usr/share/ShellCrash ;;
	3) CRASHDIR=${HOME:-/root}/.local/share/ShellCrash ;;
	4) printf '输入绝对路径 > '; read -r CRASHDIR; case "$CRASHDIR" in /*) ;; *) printf '%s\n' '路径必须是绝对路径' >&2; return 1 ;; esac ;;
	*) printf '%s\n' '安装已取消' >&2; return 1 ;;
	esac
	mkdir -p "$CRASHDIR" || return 1
	if [ ! -w "$CRASHDIR" ]; then
		printf '目录不可写：%s\n' "$CRASHDIR" >&2
		return 1
	fi
}

# Preserve installer-provided paths and the older clashdir variable.
[ -n "$CRASHDIR" ] || CRASHDIR=${clashdir:-}
if [ -z "$CRASHDIR" ] && [ -d /tmp/SC_tmp ]; then
	choose_install_dir || return 1 2>/dev/null || exit 1
fi
if [ -z "$CRASHDIR" ]; then
	printf '%s\n' 'CRASHDIR is not set; run the installer or set CRASHDIR first.' >&2
	return 1 2>/dev/null || exit 1
fi

mkdir -p "$CRASHDIR/configs" "$CRASHDIR/yamls" "$CRASHDIR/tools" "$CRASHDIR/task" || return 1 2>/dev/null || exit 1
if [ -d /tmp/SC_tmp ]; then
	cp -R /tmp/SC_tmp/. "$CRASHDIR/" 2>/dev/null || :
fi
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
[ -f "$CFG_PATH" ] || printf '%s\n' '# Mihomo-only ShellCrash settings' > "$CFG_PATH"

# The distribution can be installed with scripts at its root or in scripts/.
RUNTIME_DIR=$CRASHDIR
[ -x "$RUNTIME_DIR/start.sh" ] || RUNTIME_DIR="$CRASHDIR/scripts"
if [ ! -f "$RUNTIME_DIR/start.sh" ] || [ ! -f "$RUNTIME_DIR/menu.sh" ]; then
	printf 'Runtime scripts not found under %s or %s/scripts\n' "$CRASHDIR" "$CRASHDIR" >&2
	return 1 2>/dev/null || exit 1
fi
chmod 755 "$RUNTIME_DIR/start.sh" "$RUNTIME_DIR/menu.sh" 2>/dev/null
[ -f "$RUNTIME_DIR/firewall.sh" ] && chmod 755 "$RUNTIME_DIR/firewall.sh"

# Keep any existing user YAML intact; create no generated or downloaded config.
[ -s "$CRASHDIR/yamls/config.yaml" ] || {
	[ -f "$CRASHDIR/config.yaml" ] && mv "$CRASHDIR/config.yaml" "$CRASHDIR/yamls/config.yaml"
}

setconfig versionsh_l "$version"
setconfig crashdir "$CRASHDIR"

# Install a single command entry point without modifying legacy credentials/users.
if [ -w /usr/local/bin ] || [ -w /usr/bin ]; then
	BIN_DIR=/usr/local/bin
	[ -w /usr/bin ] && BIN_DIR=/usr/bin
	cat > "$BIN_DIR/crash" <<EOF
#!/bin/sh
exec "$RUNTIME_DIR/menu.sh" "\$@"
EOF
	chmod 755 "$BIN_DIR/crash"
fi

# Add shell convenience settings to a writable profile, idempotently.
PROFILE=
for candidate in /etc/profile /opt/etc/profile "$HOME/.profile" "$HOME/.bashrc"; do
	if [ -n "$candidate" ] && [ -w "$(dirname "$candidate")" ] && { [ -w "$candidate" ] || [ ! -e "$candidate" ]; }; then
		PROFILE=$candidate
		break
	fi
done
if [ -n "$PROFILE" ]; then
	tmpfile="${PROFILE}.tmp.$$"
	{ [ -f "$PROFILE" ] && grep -v -E '^(alias (crash|clash)=|export CRASHDIR=)' "$PROFILE" || :
		printf 'export CRASHDIR="%s"\n' "$CRASHDIR"
		printf 'alias crash="%s/menu.sh"\n' "$RUNTIME_DIR"
	} > "$tmpfile" && mv "$tmpfile" "$PROFILE"
fi

# Register the appropriate service using the already-packaged service template.
if [ -f /etc/rc.common ] && [ "$(cat /proc/1/comm 2>/dev/null)" = procd ]; then
	SERVICE_TEMPLATE=$RUNTIME_DIR/shellcrash.procd
	[ -f "$SERVICE_TEMPLATE" ] || SERVICE_TEMPLATE=$CRASHDIR/scripts/shellcrash.procd
	if [ -f "$SERVICE_TEMPLATE" ] && [ -w /etc/init.d ]; then
		cp "$SERVICE_TEMPLATE" /etc/init.d/shellcrash && chmod 755 /etc/init.d/shellcrash
		/etc/init.d/shellcrash enable >/dev/null 2>&1 || :
	fi
else
	SERVICE_TEMPLATE=$RUNTIME_DIR/shellcrash.service
	[ -f "$SERVICE_TEMPLATE" ] || SERVICE_TEMPLATE=$CRASHDIR/scripts/shellcrash.service
	SYS_DIR=
	[ -w /etc/systemd/system ] && SYS_DIR=/etc/systemd/system
	[ -z "$SYS_DIR" ] && [ -w /usr/lib/systemd/system ] && SYS_DIR=/usr/lib/systemd/system
	if [ -n "$SYS_DIR" ] && [ -f "$SERVICE_TEMPLATE" ] && command -v systemctl >/dev/null 2>&1; then
		sed "s|/etc/ShellCrash|$CRASHDIR|g" "$SERVICE_TEMPLATE" > "$SYS_DIR/shellcrash.service"
		systemctl daemon-reload >/dev/null 2>&1 || :
		systemctl enable shellcrash.service >/dev/null 2>&1 || :
	fi
fi

rm -rf /tmp/SC_tmp
printf 'Mihomo-only initialization complete.\nInstall: %s\nYAML: %s/yamls/config.yaml\n' "$CRASHDIR" "$CRASHDIR"
