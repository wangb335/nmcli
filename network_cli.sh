#!/bin/bash
# 定义颜色函数
function echo_color() {
    local var_color=${1}
    local content_str=${2}
    local date_time=$(date "+%Y-%m-%d %H:%M:%S.%N" | cut -b 1-23)
    local content_echo_str=""

    local error_color="\033[1;5;41m"              # 红底背景红字带闪烁,致命错误
    local failed_color="\033[1;31m"               # 红色字体,执行错误信息
    local warn_color="\033[1;33m"                 # 黄色字体,警告信息
    local succ_color="\033[1;32m"                 # 绿色字体,执行正确信息
    local info_color="\033[1;34m"                 # 蓝色字体,提示信息
    local violet_color="\033[1;35m"               # 紫色字体,信息
    local blue_underline_color="\033[47;34m"      # 蓝色带下滑线,信息
    local dark_green_underline_color="\033[4;36m" # 深绿色带下滑线,信息
    local red_twinkle_color="\033[5;31m"          # 红字带闪烁,致命错误
    local RES="\033[0m"                           # 颜色重置

    if [ -z "${content_str}" ]; then
        return
    fi

    content_str="[${date_time}] ${content_str} ${RES}"

    case ${var_color} in
    error)
        content_echo_str="${error_color}${content_str}"
        ;;
    failed)
        content_echo_str="${failed_color}${content_str}"
        ;;
    warning)
        content_echo_str="${warn_color}${content_str}"
        ;;
    success)
        content_echo_str="${succ_color}${content_str}"
        ;;
    info)
        content_echo_str="${info_color}${content_str}"
        ;;
    violet)
        content_echo_str="${violet_color}${content_str}"
        ;;
    blue_underline)
        content_echo_str="${blue_underline_color}${content_str}"
        ;;
    dark_green_underline)
        content_echo_str="${dark_green_underline_color}${content_str}"
        ;;
    red_twinkle)
        content_echo_str="${red_twinkle_color}${content_str}"
        ;;
    esac

    echo -e "${content_echo_str}"
}

function check() {
    if [ -z "$1" ]; then
        echo_color failed "参数不能为空。"
        exit 1
    else
        if [ $2 -eq 0 ]; then
            echo_color success "$1 命令执行成功！"
        else
            echo_color failed "$1 命令执行失败！"
            exit 1
        fi
    fi
}

# 获取网卡列表（排除 lo）并生成编号
function list_devices() {
    DEVICE_LIST=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="ethernet" {print $1}')
    echo "$DEVICE_LIST" | nl -w1 -s'. '
}

# 函数：根据编号获取设备名和连接名
function get_connection() {
    local INDEX_OR_NAME="$1"
    DEVICE_NAME=""
    CONNECTION_NAME=""

    # 获取以太网设备列表（排除 lo），每行格式: DEVICE
    DEVICE_LIST=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="ethernet" {print $1}')

    if [[ "$INDEX_OR_NAME" =~ ^[0-9]+$ ]]; then
        # 数字编号选择
        COUNT=0
        while read -r dev; do
            COUNT=$((COUNT+1))
            if [ "$COUNT" -eq "$INDEX_OR_NAME" ]; then
                DEVICE_NAME="$dev"
                # 查找对应的连接名
                CONNECTION_NAME=$(nmcli -t -f NAME,DEVICE connection show | awk -F: -v d="$DEVICE_NAME" '$2==d {print $1}')
                [ -z "$CONNECTION_NAME" ] && CONNECTION_NAME="$DEVICE_NAME"
                break
            fi
        done <<< "$DEVICE_LIST"
    else
        # 按设备名匹配
        for dev in $DEVICE_LIST; do
            if [ "$dev" == "$INDEX_OR_NAME" ]; then
                DEVICE_NAME="$dev"
                CONNECTION_NAME=$(nmcli -t -f NAME,DEVICE connection show | awk -F: -v d="$DEVICE_NAME" '$2==d {print $1}')
                [ -z "$CONNECTION_NAME" ] && CONNECTION_NAME="$DEVICE_NAME"
                break
            fi
        done
    fi

    if [ -z "$DEVICE_NAME" ]; then
        echo_color failed "编号或设备名无效，请在 help 中查看可用编号或设备名。"
        exit 1
    fi
}

# 场景1：直接配置IP
function scene1() {
    get_connection "$INDEX"
    echo_color info "场景1：直接配置IP"
    echo_color info "设备：$DEVICE_NAME, 连接：$CONNECTION_NAME"
    echo_color warning "IP：$IP, 子网掩码：$NetMask, 网关：$Gateway, DNS：$DNS"

    nmcli connection modify "$CONNECTION_NAME" \
        ipv4.method manual \
        ipv4.addresses "$IP/$NetMask" \
        ipv4.gateway "$Gateway" \
        ipv6.method ignore \
        connection.autoconnect yes
    check 配置IP $?

    IFS=',' read -r -a DNS_ARRAY <<<"$DNS"
    for dns in "${DNS_ARRAY[@]}"; do
        nmcli connection modify "$CONNECTION_NAME" +ipv4.dns "$dns"
        check 配置DNS $?
    done

    nmcli connection down "$CONNECTION_NAME"
    check 禁用网卡 $?
    nmcli connection up "$CONNECTION_NAME"
    check 启用网卡 $?
}

# 场景2：创建新连接并配置IP
function scene2() {
    get_connection "$INDEX"
    echo_color info "场景2：创建新连接并配置IP"
    echo_color info "设备：$DEVICE_NAME, 连接：$CONNECTION_NAME"
    echo_color warning "IP：$IP, 子网掩码：$NetMask, 网关：$Gateway, DNS：$DNS"

    EXIST_CONN=$(nmcli -t -f NAME,DEVICE connection show | awk -F: -v dev="$DEVICE_NAME" '$2==dev {print $1}')
    if [ -n "$EXIST_CONN" ]; then
        echo_color info "删除旧连接 $EXIST_CONN"
        nmcli connection delete "$EXIST_CONN"
        check 删除旧连接 $?
    fi

    nmcli connection add type ethernet con-name "$DEVICE_NAME" ifname "$DEVICE_NAME" \
        ipv4.method manual ipv4.addresses "$IP/$NetMask" ipv4.gateway "$Gateway" \
        ipv6.method ignore connection.autoconnect yes
    check 添加新连接 $?

    IFS=',' read -r -a DNS_ARRAY <<<"$DNS"
    for dns in "${DNS_ARRAY[@]}"; do
        nmcli connection modify "$DEVICE_NAME" +ipv4.dns "$dns"
        check 配置DNS $?
    done

    nmcli connection down "$DEVICE_NAME"
    check 禁用网卡 $?
    nmcli connection up "$DEVICE_NAME"
    check 启用网卡 $?
}

# 场景3：删除现有连接
function scene3() {
    get_connection "$INDEX"
    echo_color info "场景3：删除连接 $CONNECTION_NAME"
    if nmcli connection show | grep -qF "$CONNECTION_NAME"; then
        nmcli connection delete "$CONNECTION_NAME"
        check 删除连接 $?
    else
        echo_color warning "连接 $CONNECTION_NAME 不存在"
    fi
}

# 场景4：恢复为DHCP
function scene4() {
    get_connection "$INDEX"
    echo_color info "场景4：恢复连接 $CONNECTION_NAME 为 DHCP"
    nmcli connection modify "$CONNECTION_NAME" ipv4.method auto ipv6.method ignore ipv4.dns ""
    check 设置DHCP $?

    nmcli connection down "$CONNECTION_NAME"
    check 禁用网卡 $?
    nmcli connection up "$CONNECTION_NAME"
    check 启用网卡 $?
}

# 显示帮助
function show_help() {
    echo_color info "用法: $0 <场景> <编号> <IP> <子网掩码> <网关> <DNS(逗号分隔)> [主机名]"
    echo_color info "场景: 1-直接配置 2-创建新连接 3-删除连接 4-DHCP"
    echo_color info "当前设备及连接列表："
    list_devices
}

# 获取当前IP
function get_current_ip() {
    echo_color info "设备状态:"; nmcli device status
    echo_color info "网络连接:"; nmcli connection show
    echo_color info "主机名:"; hostname
    echo_color info "IP地址:"; hostname -I
}

# 主逻辑
function main() {
    if [ "$#" -lt 2 ]; then
        show_help
        exit 1
    fi

    SCENE=$1
    INDEX=$2
    IP=$3
    NetMask=$4
    Gateway=$5
    DNS=$6
    HostName=$7

    case $SCENE in
    1) scene1 ;;
    2) scene2 ;;
    3) scene3 ;;
    4) scene4 ;;
    *) echo_color failed "无效场景"; show_help; exit 1 ;;
    esac

    if [ -n "$HostName" ]; then
        echo_color info "设置主机名为 $HostName"
        hostnamectl set-hostname --static "$HostName"
        check 设置主机名 $?
        get_current_ip
    fi

    echo_color success "操作完成"
}

main "$@"
