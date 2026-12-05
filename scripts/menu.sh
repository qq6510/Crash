#!/bin/sh

CRASHDIR=$(
	cd "$(dirname "$0")" 2>/dev/null && pwd
)
CFG_PATH="$CRASHDIR/configs/ShellCrash.cfg"
CONFIG_PATH="$CRASHDIR/yamls/config.yaml"
TMPDIR="${TMPDIR:-/tmp/ShellCrash}"
mkdir -p "$TMPDIR" "$CRASHDIR/yamls" "$CRASHDIR/configs"

[ -f "$CFG_PATH" ] && . "$CFG_PATH" >/dev/null 2>&1

setconfig() {
	key=$1
	value=$2
	file=${3:-$CFG_PATH}
	if grep -q "^$key=" "$file" 2>/dev/null; then
		sed -i "s#^$key=.*#$key=$value#g" "$file"
	else
		echo "$key=$value" >> "$file"
	fi
}

normal_status() {
	if pidof mihomo >/dev/null 2>&1 || pidof CrashCore >/dev/null 2>&1; then
		echo "Mihomo正在运行"
	else
		echo "Mihomo没有运行"
	fi
}

normal_menu() {
	echo "-----------------------------------------------"
	echo "ShellCrash Mihomo精简版"
	normal_status
	echo "配置文件：$CONFIG_PATH"
	echo "-----------------------------------------------"
	echo " 1 启动或重启 Mihomo"
	echo " 2 偭 Mihomo"
	echo " 3 查看运行状态"
	echo " 4 查看运行日志"
	echo " 5 设置透明代理模式"
	echo " 6 配置端口和劫持范围"
	echo " 0 退出"
	echo "-----------------------------------------------"
	read -p "请输入对应数字 > " num
	case "$num" in
	1) "$CRASHDIR/start.sh" restart ;;
	2) "$CRASHDIR/start.sh" stop ;;
	3) normal_status ;;
	4)
		if [ -f "$TMPDIR/ShellCrash.log" ]; then
			cat "$TMPDIR/ShellCrash.log"
		else
			echo "暂无运行日志"
		fi
		;;
	5) set_redir_mode ;;
	6) set_network_settings ;;
	0) exit 0 ;;
	*) echo "请输入正确的数字" ;;
	esac
	[ "$num" != 0 ] && normal_menu
}

set_redir_mode() {
	[ -z "$redir_mod" ] && redir_mod=Redir模式
	echo "-----------------------------------------------"
	echo " 1 Redir模式：仅转发TCP"
	echo " 2 混合模式：Redir转发TCP，Tun转发UDP"
	echo " 3 Tproxy模式：转发TCP和UDP"
	echo " 4 Tun模式：通过Tun转发TCP和UDP"
	echo " 0 返回"
	read -p "请输入对应数字 > " num
	case "$num" in
	1) redir_mod=Redir模式 ;;
	2) redir_mod=混合模式 ;;
	3) redir_mod=Tproxy模式 ;;
	4) redir_mod=Tun模式 ;;
	*) return ;;
	esac
	setconfig redir_mod "$redir_mod"
	echo "透明代理模式已设为：$redir_mod"
}

set_network_settings() {
	[ -z "$mix_port" ] && mix_port=7890
	[ -z "$redir_port" ] && redir_port=7892
	[ -z "$tproxy_port" ] && tproxy_port=7893
	[ -z "$dns_port" ] && dns_port=1053
	[ -z "$firewall_area" ] && firewall_area=1
	echo "-----------------------------------------------"
	echo " 1 混合端口：$mix_port"
	echo " 2 Redir端口：$redir_port"
	echo " 3 Tproxy端口：$tproxy_port"
	echo " 4 DNS端口：$dns_port"
	echo " 5 劫持范围：$firewall_area（1局域网，2本机，3全部）"
	echo " 0 返回"
	read -p "请输入对应数字 > " num
	case "$num" in
	1) read -p "请输入混合端口 > " value; [ -n "$value" ] && setconfig mix_port "$value" ;;
	2) read -p "请输入Redir端口 > " value; [ -n "$value" ] && setconfig redir_port "$value" ;;
	3) read -p "请输入Tproxy端口 > " value; [ -n "$value" ] && setconfig tproxy_port "$value" ;;
	4) read -p "请输入DNS端口 > " value; [ -n "$value" ] && setconfig dns_port "$value" ;;
	5) read -p "请输入劫持范围（1/2/3） > " value; [ "$value" = 1 ] || [ "$value" = 2 ] || [ "$value" = 3 ] && setconfig firewall_area "$value" ;;
	*) return ;;
	esac
	echo "设置已保存，请重启 Mihomo使之生效"
}

if [ -n "$1" ]; then
	case "$1" in
	start|-s) "$CRASHDIR/start.sh" start ;;
	stop) "$CRASHDIR/start.sh" stop ;;
	restart) "$CRASHDIR/start.sh" restart ;;
	status) normal_status ;;
	-h|--help) cat <<EOF
crash start
crash stop
crash restart
crash status
EOF
		;;
	*) echo "未知命令：$1" ; exit 2 ;;
	esac
	exit
fi

[ -f "$CONFIG_PATH" ] || echo "请将Mihomo配置放置到：$CONFIG_PATH"
normal_menu
