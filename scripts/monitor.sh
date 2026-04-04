#!/usr/bin/env bash
#===============================================================================
# Monitor - Enhanced Continuous Gateway + System Monitoring
# Features:
#   - Gateway health monitoring
#   - Memory auto-clean when threshold exceeded
#   - Process anomaly detection
#   - Disk space monitoring
#   - Auto-restart on critical conditions
#===============================================================================

source "$(dirname "${BASH_SOURCE[0]}")/lib/logger.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/util.sh"
source "$(dirname "${BASH_SOURCE[0]}")/notifier.sh"
source "$(dirname "${BASH_SOURCE[0]}")/clean.sh"

# === Auto-Clean Config (defaults) ===
AUTO_CLEAN_ENABLED="${AUTO_CLEAN_ENABLED:-false}"
AUTO_CLEAN_MEM_THRESHOLD="${AUTO_CLEAN_MEM_THRESHOLD:-85}"
AUTO_CLEAN_INTERVAL="${AUTO_CLEAN_INTERVAL:-300}"  # 5 min between auto-cleans
AUTO_RESTART_ON_CRITICAL="${AUTO_RESTART_ON_CRITICAL:-false}"
LAST_AUTO_CLEAN=0

# === Enhanced Health Check ===
check_system_health() {
    local cpu=$(get_cpu_usage)
    local mem=$(get_mem_usage)
    local disk=$(get_disk_usage)
    local gateway=$(check_gateway)
    
    local cpu_status=$(check_threshold "$cpu" "$TH_CPU_WARN" "$TH_CPU_CRIT")
    local mem_status=$(check_threshold "$mem" "$TH_MEM_WARN" "$TH_MEM_CRIT")
    local disk_status=$(check_threshold "$disk" "$TH_DISK_WARN" "$TH_DISK_CRIT")
    
    echo "$cpu_status|$mem_status|$disk_status|$gateway|$cpu|$mem|$disk"
}

# === Auto Memory Clean ===
try_auto_clean() {
    local mem=$(get_mem_usage)
    local now=$(date +%s)
    
    # Check if auto-clean is enabled and threshold exceeded
    if [[ "${AUTO_CLEAN_ENABLED}" != "true" ]]; then
        return 0
    fi
    
    if [[ $mem -lt $AUTO_CLEAN_MEM_THRESHOLD ]]; then
        return 0
    fi
    
    # Check interval since last clean
    if [[ $((now - LAST_AUTO_CLEAN)) -lt $AUTO_CLEAN_INTERVAL ]]; then
        log_debug "Auto-clean skipped: too soon since last clean"
        return 0
    fi
    
    log_warn "Memory threshold exceeded ($mem%), attempting auto-clean"
    
    # Run clean
    run_clean 2>&1 | while read line; do
        log_info "Clean: $line"
    done
    
    # Clear npm cache specifically
    if command -v npm &>/dev/null; then
        npm cache clean --force 2>/dev/null || true
    fi
    
    # Drop caches if root
    if [[ $EUID -eq 0 ]]; then
        sync
        echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true
    fi
    
    LAST_AUTO_CLEAN=$now
    log_info "Auto-clean completed"
    
    return 0
}

# === Try Auto-Restart Gateway ===
try_auto_restart() {
    if [[ "${AUTO_RESTART_ON_CRITICAL}" != "true" ]]; then
        return 0
    fi
    
    local gateway_status=$(check_gateway)
    
    if [[ "$gateway_status" != "up" ]]; then
        log_error "Gateway is down, attempting auto-restart..."
        
        send_notification "SysGuard 自动恢复" "🤖 OpenClaw Gateway 自动重启

⏰ 时间: $(get_timestamp)
🔴 状态: Gateway 无响应

🔧 执行操作: openclaw gateway restart

💡 如果您收到此消息，说明自动恢复已成功执行。"
        
        openclaw gateway restart 2>&1 | while read line; do
            log_info "Restart: $line"
        done
        
        sleep 5
        
        if [[ $(check_gateway) == "up" ]]; then
            log_info "Auto-restart successful"
            send_notification "SysGuard 自动恢复 ✅" "✅ OpenClaw Gateway 重启成功

⏰ 时间: $(get_timestamp)
✅ 状态: Gateway 已恢复运行

💡 系统已自动恢复正常。"
        else
            log_error "Auto-restart failed"
        fi
    fi
}

# === Process Anomaly Alert ===
check_process_anomaly() {
    local high_cpu_procs=$(ps aux | awk '$3 > 90 {count++} END {print count+0}')
    local high_mem_procs=$(ps aux | awk '$6 > 2097152 {count++} END {print count+0}')
    local zombies=$(ps aux | awk '$8 == "Z" {count++} END {print count+0}')
    
    if [[ $high_cpu_procs -gt 0 ]] || [[ $high_mem_procs -gt 0 ]] || [[ $zombies -gt 0 ]]; then
        log_warn "Process anomaly detected: CPU>$90%: $high_cpu_procs, MEM>2GB: $high_mem_procs, Zombies: $zombies"
        
        local now=$(date +%s)
        if [[ $((now - LAST_ANOMALY_ALERT)) -gt 600 ]]; then  # 10 min cooldown
            send_notification "SysGuard 进程告警" "⚠️ 系统进程异常

⏰ 时间: $(get_timestamp)

📊 异常详情:
  • CPU > 90%: $high_cpu_procs 个进程
  • 内存 > 2GB: $high_mem_procs 个进程
  • Zombie 进程: $zombies 个

💡 建议执行 'sgp' 查看详细进程信息"
            LAST_ANOMALY_ALERT=$now
        fi
    fi
}

LAST_ANOMALY_ALERT=0

# === Disk Space Alert ===
check_disk_alert() {
    local disk=$(get_disk_usage)
    local disk_status=$(check_threshold "$disk" "$TH_DISK_WARN" "$TH_DISK_CRIT")
    
    if [[ "$disk_status" == "critical" ]]; then
        local now=$(date +%s)
        if [[ $((now - LAST_DISK_ALERT)) -gt 3600 ]]; then  # 1 hour cooldown
            log_error "Disk space critical: ${disk}%"
            send_notification "SysGuard 磁盘告警" "🔴 系统盘空间严重不足

⏰ 时间: $(get_timestamp)

📊 磁盘使用: ${disk}%
⚠️ 阈值: ${TH_DISK_CRIT}%

🔧 建议操作:
• 执行 'sgc' 清理缓存
• 清理日志文件
• 扩展磁盘空间"
            LAST_DISK_ALERT=$now
        fi
    fi
}

LAST_DISK_ALERT=0

# === Run Enhanced Monitor Loop ===
run_monitor() {
    log_info "Starting enhanced SysGuard monitor"
    log_info "Auto-clean: ${AUTO_CLEAN_ENABLED} (threshold: ${AUTO_CLEAN_MEM_THRESHOLD}%)"
    
    local consecutive_failures=0
    local last_notification_time=0
    
    while true; do
        # Get health status
        local health=$(check_system_health)
        local cpu_status=$(echo "$health" | cut -d'|' -f1)
        local mem_status=$(echo "$health" | cut -d'|' -f2)
        local disk_status=$(echo "$health" | cut -d'|' -f3)
        local gateway=$(echo "$health" | cut -d'|' -f4)
        local cpu=$(echo "$health" | cut -d'|' -f5)
        local mem=$(echo "$health" | cut -d'|' -f6)
        local disk=$(echo "$health" | cut -d'|' -f7)
        
        # Try auto-clean on high memory
        if [[ "$mem_status" != "normal" ]]; then
            try_auto_clean
        fi
        
        # Try auto-restart on gateway down
        if [[ "$gateway" != "up" ]]; then
            consecutive_failures=$((consecutive_failures + 1))
            
            local now=$(date +%s)
            if [[ $consecutive_failures -ge 2 ]] && [[ $((now - last_notification_time)) -gt 300 ]]; then
                log_error "Gateway down detected (attempt $consecutive_failures)"
                
                send_notification "SysGuard 监控告警" "🚨 OpenClaw Gateway 无响应

⏰ 时间: $(get_timestamp)
🔴 状态: 连接失败 (尝试 $consecutive_failures 次)

📊 当前系统状态:
  CPU: ${cpu}%
  内存: ${mem}%
  磁盘: ${disk}%

📋 可能原因:
• 进程崩溃或内存不足
• 系统负载过高

🔧 建议操作:
• 执行 'openclaw gateway restart' 重启
• 检查系统资源使用情况"
                
                last_notification_time=$now
                
                # Try auto-restart if enabled
                try_auto_restart
            fi
        else
            consecutive_failures=0
        fi
        
        # Check for process anomalies
        check_process_anomaly
        
        # Check disk space
        check_disk_alert
        
        # Log periodic status
        if [[ $((RANDOM % 20)) -eq 0 ]]; then  # ~5% of iterations
            log_info "Status: CPU=${cpu}% MEM=${mem}% DISK=${disk}% Gateway=${gateway}"
        fi
        
        sleep "$MONITOR_INTERVAL"
    done
}

# === Memory Monitor Mode ===
run_mem_monitor() {
    local interval="${1:-5}"
    
    log_info "Starting memory monitor mode (interval: ${interval}s)"
    
    while true; do
        local mem=$(get_mem_usage)
        local mem_status=$(check_threshold "$mem" "$TH_MEM_WARN" "$TH_MEM_CRIT")
        local timestamp=$(get_timestamp)
        
        if [[ "$mem_status" == "critical" ]]; then
            echo "[$timestamp] 🔴 MEM: ${mem}% 🔴"
        elif [[ "$mem_status" == "warning" ]]; then
            echo "[$timestamp] ⚠️  MEM: ${mem}% ⚠️"
        else
            echo "[$timestamp] ✅  MEM: ${mem}%"
        fi
        
        # Auto-clean if enabled and threshold exceeded
        if [[ "$mem_status" != "normal" ]]; then
            try_auto_clean
        fi
        
        sleep "$interval"
    done
}

# === System Summary Mode ===
run_summary_monitor() {
    local interval="${1:-30}"
    
    log_info "Starting system summary monitor (interval: ${interval}s)"
    
    while true; do
        clear
        local timestamp=$(get_timestamp)
        local health=$(check_system_health)
        local cpu=$(echo "$health" | cut -d'|' -f5)
        local mem=$(echo "$health" | cut -d'|' -f6)
        local disk=$(echo "$health" | cut -d'|' -f7)
        local gateway=$(echo "$health" | cut -d'|' -f4)
        local pid=$(get_gateway_pid)
        local load=$(get_load_avg)
        local uptime=$(get_uptime)
        
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "🔍 SysGuard 实时监控模式"
        echo "⏰ $timestamp | 间隔: ${interval}s"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "📊 系统指标"
        printf "   %-12s %s%% %s\n" "CPU" "$cpu" "$([[ $(check_threshold "$cpu" "$TH_CPU_WARN" "$TH_CPU_CRIT") == "normal" ]] && echo ✅ || echo ⚠️)"
        printf "   %-12s %s%% %s\n" "内存" "$mem" "$([[ $(check_threshold "$mem" "$TH_MEM_WARN" "$TH_MEM_CRIT") == "normal" ]] && echo ✅ || echo ⚠️)"
        printf "   %-12s %s%% %s\n" "磁盘" "$disk" "$([[ $(check_threshold "$disk" "$TH_DISK_WARN" "$TH_DISK_CRIT") == "normal" ]] && echo ✅ || echo ⚠️)"
        echo ""
        echo "🤖 Gateway 状态"
        if [[ "$gateway" == "up" ]]; then
            printf "   ✅ 运行中 (PID: %s)\n" "$pid"
        else
            printf "   ❌ 已停止\n"
        fi
        echo ""
        echo "📈 系统信息"
        printf "   负载: %s\n" "$load"
        printf "   运行: %s\n" "$uptime"
        printf "   进程: %s\n" "$(get_process_count)"
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "⚙️  自动清理: ${AUTO_CLEAN_ENABLED} (内存 > ${AUTO_CLEAN_MEM_THRESHOLD}%)"
        echo "🔧 自动重启: ${AUTO_RESTART_ON_CRITICAL}"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "按 Ctrl+C 退出"
        
        sleep "$interval"
    done
}

# === Run as Daemon ===
run_daemon() {
    nohup "$0" monitor > /dev/null 2>&1 &
    echo $!
}

export -f run_monitor
export -f run_mem_monitor
export -f run_summary_monitor
export -f try_auto_clean
export -f try_auto_restart
