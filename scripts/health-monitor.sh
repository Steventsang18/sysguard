#!/bin/bash
# OpenClaw Health Guard - 系统健康守护
# 版本: 1.3.1
# 定位: OpenClaw 的"小型医生"，帮助用户了解系统状况

set -e

# ==================== 配置 ====================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG_FILE="/etc/openclaw-health/health.conf"
[ ! -f "$CONFIG_FILE" ] && CONFIG_FILE="$SKILL_DIR/config/health.conf"
LOG_DIR="/var/log/openclaw-health"
[ ! -d "$LOG_DIR" ] && LOG_DIR="$SKILL_DIR/logs"
LOG_FILE="$LOG_DIR/health-guard.log"
PID_FILE="/var/run/openclaw-health.pid"
[ ! -d "$(dirname $PID_FILE)" ] && PID_FILE="$SKILL_DIR/health-guard.pid"
ALERT_FILE="$SKILL_DIR/.last_alert"
PAUSE_FILE="$SKILL_DIR/.paused"
PROCESS_LIST_FILE="$SKILL_DIR/.process_list"

[ -f "$CONFIG_FILE" ] && source "$CONFIG_FILE" 2>/dev/null || true

LOAD_THRESHOLD=${LOAD_THRESHOLD:-3.0}
CPU_THRESHOLD=${CPU_THRESHOLD:-80}
MEM_THRESHOLD=${MEM_THRESHOLD:-90}
GATEWAY_TIMEOUT=${GATEWAY_TIMEOUT:-10}
CHECK_INTERVAL=${CHECK_INTERVAL:-30}
GATEWAY_PORT=${GATEWAY_PORT:-18789}
ALERT_COOLDOWN=${ALERT_COOLDOWN:-300}
FEISHU_WEBHOOK=${FEISHU_WEBHOOK:-""}
SAFE_PROCESSES="openclaw-gateway"

# ==================== 工具函数 ====================
log() { mkdir -p "$(dirname $LOG_FILE)"; echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$1] $2" >> "$LOG_FILE"; }
get_load() { cat /proc/loadavg | awk '{print $1}'; }
get_cpu() { local i=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | cut -d'%' -f1); echo "100 - $i" | bc 2>/dev/null || echo "0"; }
get_mem() { free | grep Mem | awk '{printf "%.0f", ($3/$2) * 100}'; }
get_gw() { curl -s --connect-timeout $GATEWAY_TIMEOUT "http://127.0.0.1:$GATEWAY_PORT/health" > /dev/null 2>&1 && echo "✓" || echo "✗"; }

# ==================== 进程分析 ====================
analyze_process() {
    local pid="$1" cpu="$2" cmd="$3"
    
    local type="未知"
    local suggestion=""
    
    case "$cmd" in
        *openclaw-gateway*)
            type="Gateway主服务"
            suggestion="🛡️ 系统核心，不可停止"
            ;;
        *openclaw*)
            if (( $(echo "$cpu > 100" | bc -l) )); then
                type="消息处理(高负载)"
                suggestion="正在处理对话，完成后自动退出"
            else
                type="消息处理"
                suggestion="处理用户对话请求"
            fi
            ;;
        *node*)
            type="Node服务"
            suggestion="后台服务进程"
            ;;
        *python*)
            type="Python进程"
            suggestion="可能是脚本或服务"
            ;;
        *YDService*|*barad_agent*|*YDLive*)
            type="腾讯云监控"
            suggestion="云服务器监控服务"
            ;;
        *)
            type="其他进程"
            suggestion="非OpenClaw进程"
            ;;
    esac
    
    echo "$type|$suggestion"
}

# ==================== 核心命令 ====================

# hs - 查看状态
cmd_status() {
    local load=$(get_load) cpu=$(get_cpu) mem=$(get_mem) gw=$(get_gw)
    
    local health="🟢 健康"
    local tip=""
    
    if (( $(echo "$load > 4.0" | bc -l) )); then
        health="🔴 危险"
        tip="系统负载过高，建议执行 hp 查看进程"
    elif (( $(echo "$load > 3.0" | bc -l) )); then
        health="🟠 繁忙"
        tip="系统较忙，可关注进程情况"
    elif (( $(echo "$load > 2.0" | bc -l) )); then
        health="🟡 正常"
        tip="系统运行正常"
    fi
    
    echo ""
    echo "┌─────────────────────────────────────────┐"
    echo "│ 🩺 OpenClaw 健康报告                     │"
    echo "├─────────────────────────────────────────┤"
    printf "│ 状态: %-34s│\n" "$health"
    printf "│ 负载: %-8s CPU: %-5s 内存: %-5s Gateway: %-3s│\n" "$load" "${cpu}%" "${mem}%" "$gw"
    echo "├─────────────────────────────────────────┤"
    if [ -n "$tip" ]; then
        printf "│ 💡 %-37s│\n" "$tip"
    fi
    echo "├─────────────────────────────────────────┤"
    echo "│ 📋 指令: hp=查看进程  hk序号=停止进程   │"
    echo "└─────────────────────────────────────────┘"
    echo ""
}

# hp - 查看进程
cmd_ps() {
    rm -f "$PROCESS_LIST_FILE"
    
    echo ""
    echo "┌───────────────────────────────────────────────────────────────┐"
    echo "│ 📊 进程列表 (按CPU排序)                                       │"
    echo "├─────┬──────────┬───────┬───────┬────────────┬──────────────────┤"
    echo "│ 序号│   PID    │ CPU%  │ MEM%  │   类型     │      建议        │"
    echo "├─────┼──────────┼───────┼───────┼────────────┼──────────────────┤"
    
    local i=1
    ps aux --sort=-%cpu | grep -v "PID" | grep -v "grep" | head -10 | while read user pid cpu mem vsz rss tty stat start time cmd; do
        [ -z "$cmd" ] && continue
        
        local analysis=$(analyze_process "$pid" "$cpu" "$cmd")
        local type=$(echo "$analysis" | cut -d'|' -f1)
        local suggestion=$(echo "$analysis" | cut -d'|' -f2)
        
        local mark=""
        for safe in $SAFE_PROCESSES; do
            [[ "$cmd" == *"$safe"* ]] && mark="🛡️" && break
        done
        
        local warn=""
        (( $(echo "$cpu > 100" | bc -l) )) && warn="⚠️"
        
        printf "│ %2d%s│ %-8s │ %5s%%│ %5s%%│ %-10s│ %-16s│\n" "$i" "$warn$mark" "$pid" "$cpu" "$mem" "$type" "$suggestion"
        echo "$i|$pid|$cpu|$mem|$cmd" >> "$PROCESS_LIST_FILE"
        ((i++))
    done
    
    echo "└─────┴──────────┴───────┴───────┴────────────┴──────────────────┘"
    echo ""
    echo "💡 指令: hk3 = 停止进程3  |  🛡️=安全进程(不可停)  ⚠️=高占用"
    echo "   hc = 自动清理异常进程"
    echo "   如需重启Gateway: openclaw gateway restart"
    echo ""
}

# hk - 停止进程
cmd_kill() {
    local num="${1// /}"
    
    if [ -z "$num" ]; then
        echo ""
        echo "❓ 请指定序号，如: hk3"
        echo ""
        return
    fi
    
    [ ! -f "$PROCESS_LIST_FILE" ] && { echo "⚠️ 请先执行 hp 查看进程列表"; return 1; }
    
    local line=$(sed -n "${num}p" "$PROCESS_LIST_FILE")
    [ -z "$line" ] && { echo "❌ 序号 $num 不存在"; return 1; }
    
    local pid=$(echo "$line" | cut -d'|' -f2)
    local cpu=$(echo "$line" | cut -d'|' -f3)
    local cmd=$(echo "$line" | cut -d'|' -f5)
    
    # 安全检查 - Gateway 不可停止
    for safe in $SAFE_PROCESSES; do
        if [[ "$cmd" == *"$safe"* ]]; then
            echo ""
            echo "🛡️ Gateway 是系统核心服务，不可停止！"
            echo "   如需重启，请执行: openclaw gateway restart"
            echo ""
            return 1
        fi
    done
    
    echo ""
    echo "⏳ 停止进程 $pid..."
    
    if kill -15 "$pid" 2>/dev/null; then
        sleep 2
        ps -p "$pid" > /dev/null 2>&1 && kill -9 "$pid" 2>/dev/null || true
        echo "✅ 已停止"
        log "INFO" "停止进程 $pid"
    else
        echo "❌ 停止失败"
    fi
    echo ""
}

# hc - 自动清理
cmd_clean() {
    echo ""
    echo "🧹 扫描异常进程..."
    
    ps aux --sort=-%cpu | grep -v "PID" | grep "openclaw" | grep -v "gateway" | head -5 | while read user pid cpu mem vsz rss tty stat start time cmd; do
        if (( $(echo "$cpu > 90" | bc -l) )); then
            printf "   发现: %-8s CPU %5s%%  %s\n" "$pid" "$cpu" "$(echo $cmd | cut -c1-20)"
            kill -15 "$pid" 2>/dev/null || true
        fi
    done
    
    echo "✅ 扫描完成"
    echo ""
}

# ==================== 告警 ====================
can_alert() { [ ! -f "$ALERT_FILE" ] && return 0; local d=$(($(date +%s) - $(cat "$ALERT_FILE"))); [ $d -ge $ALERT_COOLDOWN ]; }
mark_alert() { date +%s > "$ALERT_FILE"; }

send_alert() {
    local level="$1"
    can_alert || return
    
    local load=$(get_load) cpu=$(get_cpu) mem=$(get_mem) gw=$(get_gw)
    local emoji="🟢" status="正常"
    
    case "$level" in
        warning)  emoji="🟡"; status="偏忙" ;;
        danger)   emoji="🟠"; status="繁忙" ;;
        critical) emoji="🔴"; status="危险" ;;
    esac
    
    echo ""
    echo "┌─────────────────────────────────────┐"
    echo "│ ⚠️ 系统告警                          │"
    echo "├─────────────────────────────────────┤"
    printf "│ 状态: %-12s 负载: %-8s      │\n" "$emoji$status" "$load"
    printf "│ CPU: %-5s 内存: %-5s Gateway: %-3s       │\n" "${cpu}%" "${mem}%" "$gw"
    echo "├─────────────────────────────────────┤"
    echo "│ 💡 建议操作:                         │"
    echo "│   hp = 查看进程详情                 │"
    echo "│   hk序号 = 停止指定进程             │"
    echo "└─────────────────────────────────────┘"
    echo ""
    
    mark_alert
}

# ==================== 守护进程 ====================
daemon_loop() {
    log "INFO" "守护启动"
    echo $$ > "$PID_FILE"
    while true; do
        [ -f "$PID_FILE" ] || break
        [ -f "$PAUSE_FILE" ] && { sleep $CHECK_INTERVAL; continue; }
        
        local load=$(get_load)
        if (( $(echo "$load > 4.0" | bc -l) )); then
            send_alert "critical"
        elif (( $(echo "$load > 3.0" | bc -l) )); then
            send_alert "danger"
        elif (( $(echo "$load > 2.0" | bc -l) )); then
            send_alert "warning"
        fi
        sleep $CHECK_INTERVAL
    done
}

# ==================== 主程序 ====================
cmd="${1:-}"

# 处理组合命令 (hk3)
if [[ "$cmd" =~ ^hk([0-9]+)$ ]]; then
    cmd_kill "${BASH_REMATCH[1]}"
    exit 0
fi

case "$cmd" in
    hs|status)   cmd_status ;;
    hp|ps|top)   cmd_ps ;;
    hk|kill)     cmd_kill "${2:-}" ;;
    hc|clean)    cmd_clean ;;
    start)       [ -f "$PID_FILE" ] && kill -0 $(cat $PID_FILE) 2>/dev/null && echo "已运行" && exit 0; daemon_loop ;;
    stop)        [ -f "$PID_FILE" ] && { kill $(cat $PID_FILE) 2>/dev/null; rm -f "$PID_FILE"; echo "✅ 已停止"; } || echo "未运行" ;;
    pause)       touch "$PAUSE_FILE"; echo "⏸ 暂停监控" ;;
    resume)      rm -f "$PAUSE_FILE"; echo "▶ 恢复监控" ;;
    install)     bash "$SCRIPT_DIR/install.sh" ;;
    h|help|--help|-h|*)
        echo ""
        echo "🛡️ OpenClaw Health Guard - 系统健康医生"
        echo ""
        echo "┌─────┬───────────────────────────────┐"
        echo "│ 指令│ 说明                          │"
        echo "├─────┼───────────────────────────────┤"
        echo "│ hs  │ 查看系统状态                  │"
        echo "│ hp  │ 查看进程列表                  │"
        echo "│ hk3 │ 停止序号3的进程               │"
        echo "│ hc  │ 自动清理异常进程              │"
        echo "└─────┴───────────────────────────────┘"
        echo ""
        echo "💡 Gateway 重启: openclaw gateway restart"
        echo ""
        ;;
esac