#!/bin/sh

CRASHDIR=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd) || exit 1
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
CONFIG_PATH="$CRASHDIR/yamls/config.yaml"
TMPDIR=${TMPDIR:-/tmp/ShellCrash}
mkdir -p "$TMPDIR" "$CRASHDIR/yamls" "$CRASHDIR/configs"
[ -r "$CFG_PATH" ] && . "$CFG_PATH" >/dev/null 2>&1

setconfig() {
	key=$1 value=$2 file=${3:-$CFG_PATH}
	if grep -q "^$key=" "$file" 2>/dev/null; then
		sed -i "s#^$key=.*#$key=$value#g" "$file"
	else
		printf '%s=%s\n' "$key" "$value" >> "$file"
	fi
}

normal_status() { "$CRASHDIR/start.sh" status; }

normal_menu() {
	printf '%s\n' '-----------------------------------------------' 'ShellCrash Mihomo精简版'
	normal_status
	printf '配置文件：%s\n' "$CONFIG_PATH"
	printf '%s\n' '-----------------------------------------------' ' 1 启动 Mihomo' ' 2 停止 Mihomo' ' 3 重启 Mihomo' ' 4 查看运行日志' ' 5 校验配置' ' 0 退出' '-----------------------------------------------'
	printf '请输入对应数字 > '
	read -r num
	case "$num" in
	1) "$CRASHDIR/start.sh" start ;;
	2) "$CRASHDIR/start.sh" stop ;;
	3) "$CRASHDIR/start.sh" restart ;;
	4) [ -f "$TMPDIR/Mihomo.log" ] && cat "$TMPDIR/Mihomo.log" || echo '暂无运行日志' ;;
	5) "$CRASHDIR/start.sh" debug --test ;;
	0) return 0 ;;
	*) echo '请输入正确的数字' ;;
	esac
	[ "$num" != 0 ] && normal_menu
}

if [ -n "$1" ]; then
	case "$1" in
	start|-s) exec "$CRASHDIR/start.sh" start ;;
	stop) exec "$CRASHDIR/start.sh" stop ;;
	restart) exec "$CRASHDIR/start.sh" restart ;;
	status) exec "$CRASHDIR/start.sh" status ;;
	validate) exec "$CRASHDIR/start.sh" validate ;;
	-h|--help)
		printf '%s\n' 'crash {start|stop|restart|status|validate}'
		;;
	*) printf '未知命令：%s\n' "$1" >&2; exit 2 ;;
	esac
	exit $?
fi

[ -s "$CONFIG_PATH" ] || echo "请将Mihomo配置放置到：$CONFIG_PATH"
normal_menu
