#!/usr/bin/env bash
#===============================================================================
# SysGuard Daemon Launcher
# Handles PID file and ensures single instance
#===============================================================================

DAEMON_SCRIPT="/root/.openclaw/workspace/skills/sysguard/scripts/sysguard.sh"
MONITOR_SCRIPT="/root/.openclaw/workspace/skills/sysguard/scripts/monitor.sh"
PID_DIR="/root/.openclaw/workspace/skills/sysguard/data/pid"
PID_FILE="$PID_DIR/sysguard.pid"
LOG_DIR="/root/.openclaw/workspace/skills/sysguard/data/logs"
LOG_FILE="$LOG_DIR/daemon.log"
STATUS_LOG="$LOG_DIR/status.log"

mkdir -p "$PID_DIR" "$LOG_DIR"

# === Check if already running ===
is_running() {
    if [[ -f "$PID_FILE" ]]; then
        local pid=$(cat "$PID_FILE" 2>/dev/null)
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
        rm -f "$PID_FILE"
    fi
    return 1
}

# === Non-interactive monitor for systemd ===
run_monitor_service() {
    source "$(dirname "${BASH_SOURCE[0]}")/lib/logger.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/lib/util.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/notifier.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/clean.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/monitor.sh"
    
    local interval="${MONITOR_INTERVAL:-30}"
    
    log_info "SysGuard service mode started (interval: ${interval}s)"
    
    while true; do
        local timestamp=$(get_timestamp)
        local health=$(check_system_health)
        local cpu=$(echo "$health" | cut -d'|' -f5)
        local mem=$(echo "$health" | cut -d'|' -f6)
        local disk=$(echo "$health" | cut -d'|' -f7)
        local gateway=$(echo "$health" | cut -d'|' -f4)
        local pid=$(get_gateway_pid)
        local load=$(get_load_avg)
        
        # Log status
        echo "[$timestamp] CPU=${cpu}% MEM=${mem}% DISK=${disk}% GATEWAY=${gateway} PID=${pid} LOAD=${load}" >> "$STATUS_LOG"
        
        # Log rotation (keep last 1000 lines)
        tail -n 1000 "$STATUS_LOG" > "$STATUS_LOG.tmp" 2>/dev/null && mv "$STATUS_LOG.tmp" "$STATUS_LOG"
        
        # Try auto-clean if enabled
        if [[ "${AUTO_CLEAN_ENABLED}" == "true" ]]; then
            try_auto_clean
        fi
        
        # Try auto-restart if enabled
        if [[ "${AUTO_RESTART_ON_CRITICAL}" == "true" ]]; then
            try_auto_restart
        fi
        
        sleep "$interval"
    done
}

# === Start daemon ===
start() {
    if is_running; then
        echo "SysGuard 已在运行 (PID: $(cat $PID_FILE))"
        return 1
    fi
    
    echo "启动 SysGuard 守护进程..."
    
    nohup bash "$DAEMON_SCRIPT" sgm --sys 30 >> "$LOG_FILE" 2>&1 &
    local pid=$!
    
    echo "$pid" > "$PID_FILE"
    
    sleep 2
    
    if kill -0 "$pid" 2>/dev/null; then
        echo "✅ SysGuard 守护进程已启动 (PID: $pid)"
        echo "📝 日志文件: $LOG_FILE"
        return 0
    else
        echo "❌ 启动失败"
        rm -f "$PID_FILE"
        return 1
    fi
}

# === Start as systemd service ===
start-service() {
    if is_running; then
        local pid=$(cat "$PID_FILE")
        echo "SysGuard already running (PID: $pid)"
        return 0
    fi
    
    # Fork to background
    nohup bash "$0" run-monitor >> "$LOG_FILE" 2>&1 &
    local pid=$!
    
    echo "$pid" > "$PID_FILE"
    echo "SysGuard started as service (PID: $pid)"
    exit 0
}

# === Run monitor directly ===
run-monitor() {
    run_monitor_service
}

# === Stop daemon ===
stop() {
    if [[ -f "$PID_FILE" ]]; then
        local pid=$(cat "$PID_FILE" 2>/dev/null)
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            echo "停止 SysGuard 守护进程 (PID: $pid)..."
            kill "$pid" 2>/dev/null
            sleep 2
            kill -9 "$pid" 2>/dev/null
            rm -f "$PID_FILE"
            echo "✅ 已停止"
        else
            echo "SysGuard 未运行"
            rm -f "$PID_FILE"
        fi
    else
        echo "SysGuard 未运行"
    fi
    
    pkill -f "sysguard-daemon" 2>/dev/null || true
    pkill -f "sysguard.sh sgm" 2>/dev/null || true
}

# === Restart daemon ===
restart() {
    stop
    sleep 1
    start
}

# === Status ===
status() {
    if is_running; then
        local pid=$(cat "$PID_FILE")
        echo "✅ SysGuard 守护进程运行中"
        echo "   PID: $pid"
        echo "   日志: $LOG_FILE"
        echo "   状态日志: $STATUS_LOG"
        echo "   启动时间: $(ps -o lstart= -p $pid 2>/dev/null || echo '未知')"
        echo ""
        echo "📊 最近状态 (最后5行):"
        tail -5 "$STATUS_LOG" 2>/dev/null || echo "   无"
    else
        echo "⚠️  SysGuard 守护进程未运行"
        echo ""
        echo "最近日志:"
        tail -10 "$LOG_FILE" 2>/dev/null || echo "   无"
    fi
}

# === Enable auto-start (systemd) ===
enable_systemd() {
    systemctl daemon-reload
    systemctl enable sysguard
    echo "✅ 已启用 systemd 自动启动"
    echo ""
    echo "可用命令:"
    echo "  systemctl start sysguard   # 启动"
    echo "  systemctl stop sysguard    # 停止"
    echo "  systemctl status sysguard # 状态"
    echo "  journalctl -u sysguard    # 日志"
}

# === Disable auto-start (systemd) ===
disable_systemd() {
    systemctl stop sysguard 2>/dev/null || true
    systemctl disable sysguard
    echo "✅ 已禁用 systemd 自动启动"
}

# === Main ===
case "${1:-}" in
    start)
        start
        ;;
    stop)
        stop
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    enable)
        enable_systemd
        ;;
    disable)
        disable_systemd
        ;;
    start-service)
        start-service
        ;;
    run-monitor)
        run-monitor
        ;;
    *)
        echo "用法: $0 {start|stop|restart|status|enable|disable}"
        echo ""
        echo "  start         启动守护进程 (前台交互模式)"
        echo "  stop          停止守护进程"
        echo "  restart       重启守护进程"
        echo "  status        查看运行状态"
        echo "  enable        启用 systemd 自动启动"
        echo "  disable       禁用 systemd 自动启动"
        echo "  start-service 启动服务 (systemd内部使用)"
        exit 1
        ;;
esac
