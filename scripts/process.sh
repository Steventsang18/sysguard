#!/usr/bin/env bash
#===============================================================================
# Process Monitor - Top Processes & Anomaly Detection
#===============================================================================

source "$(dirname "${BASH_SOURCE[0]}")/lib/logger.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/util.sh"

DATA_DIR="$(dirname "${BASH_SOURCE[0]}")/../data"
HISTORY_DIR="$DATA_DIR/history"
PROCSV_DIR="$DATA_DIR/process"
mkdir -p "$PROCSV_DIR"

# === Get Top Processes by CPU ===
get_top_cpu() {
    ps aux --sort=-%cpu | head -11 | tail -10 | awk '{printf "  %5s%% | %s\n", $3, $11}' 2>/dev/null
}

# === Get Top Processes by Memory ===
get_top_mem() {
    ps aux --sort=-%mem | head -11 | tail -10 | awk '{printf "  %5s%% | %s\n", $4, $11}' 2>/dev/null
}

# === Get OpenClaw Processes ===
get_openclaw_procs() {
    echo "  PID     %CPU    %MEM    命令"
    echo "  ─────   ─────   ─────   ─────────────────────────"
    ps aux | grep -E "(openclaw|node|npm)" | grep -v grep | awk '{printf "  %-7s %-7s %-7s %s\n", $2, $3, $4, $11}' 2>/dev/null
}

# === Count Processes by Type ===
count_proc_types() {
    local node_procs=$(ps aux | grep -c "[n]ode" 2>/dev/null || echo 0)
    local npm_procs=$(ps aux | grep -c "[n]pm" 2>/dev/null || echo 0)
    local openclaw_procs=$(ps aux | grep -c "[o]penclaw" 2>/dev/null || echo 0)
    
    echo "Node 进程:   $node_procs"
    echo "NPM 进程:    $npm_procs"
    echo "OpenClaw:    $openclaw_procs"
}

# === Detect Anomalous Processes ===
detect_anomalies() {
    local anomalies=()
    
    # High CPU processes (>80% CPU)
    local high_cpu=$(ps aux | awk '$3 > 80 {printf "  ⚠️ CPU: %s%% - %s\n", $3, $11}' 2>/dev/null)
    [[ -n "$high_cpu" ]] && anomalies+=("$high_cpu")
    
    # High Memory processes (>2GB RSS)
    local high_mem=$(ps aux | awk '$6 > 2097152 {printf "  ⚠️ MEM: %s - %s\n", $6, $11}' 2>/dev/null)
    [[ -n "$high_mem" ]] && anomalies+=("$high_mem")
    
    # Zombie processes
    local zombies=$(ps aux | awk '$8 == "Z" {printf "  🔴 Zombie: %s (PID %s)\n", $11, $2}' 2>/dev/null)
    [[ -n "$zombies" ]] && anomalies+=("$zombies")
    
    # Unresponsive/Uninterruptible processes (D state - usually disk wait)
    local diskwait=$(ps aux | awk '$8 ~ /^D/ {printf "  ⚠️ Disk-Wait: %s (PID %s)\n", $11, $2}' 2>/dev/null)
    [[ -n "$diskwait" ]] && anomalies+=("$diskwait")
    
    # Orphaned processes (parent PPID=1)
    local orphans=$(ps aux | awk 'NR>1 && $3 != "PPID" {print}' | awk '$3 == 1 && $2 != 1 {printf "  ⚠️ Orphan: %s (PID %s)\n", $11, $2}' 2>/dev/null)
    [[ -n "$orphans" ]] && anomalies+=("$orphans")
    
    if [[ ${#anomalies[@]} -eq 0 ]]; then
        echo "  ✅ 未发现异常进程"
    else
        for a in "${anomalies[@]}"; do
            echo "$a"
        done
    fi
}

# === Get Process Tree for OpenClaw ===
get_openclaw_tree() {
    local gateway_pid=$(pgrep -f "openclaw.*gateway" 2>/dev/null | head -1)
    if [[ -n "$gateway_pid" ]]; then
        echo "  Gateway PID: $gateway_pid"
        pstree -p "$gateway_pid" 2>/dev/null | head -20 || echo "  (pstree 不可用)"
    else
        echo "  ⚠️ Gateway 进程未找到"
    fi
}

# === Save Process Snapshot ===
save_proc_snapshot() {
    local timestamp=$(get_timestamp)
    local date_key=$(get_date_key)
    local snapshot_file="$PROCSV_DIR/${date_key}.json"
    
    local proc_count=$(get_process_count)
    local top_cpu=$(ps aux --sort=-%cpu | head -6 | tail -5 | jq -Rs '.' 2>/dev/null || echo "[]")
    local top_mem=$(ps aux --sort=-%mem | head -6 | tail -5 | jq -Rs '.' 2>/dev/null || echo "[]")
    
    local mem_total=$(free | grep Mem | awk '{print $2}')
    local mem_used=$(free | grep Mem | awk '{print $3}')
    local mem_percent=$(free | grep Mem | awk '{printf "%.1f", $3/$2 * 100}')
    
    local snapshot=$(cat <<EOF
{
  "timestamp": "$timestamp",
  "total_processes": $proc_count,
  "memory_percent": "$mem_percent",
  "top_cpu": $top_cpu,
  "top_mem": $top_mem
}
EOF
)
    
    if [[ -f "$snapshot_file" ]]; then
        sed -i 's/\]$/,/' "$snapshot_file" 2>/dev/null
        echo "  $snapshot" >> "$snapshot_file"
        echo "]" >> "$snapshot_file"
    else
        echo "[ $snapshot ]" > "$snapshot_file"
    fi
}

# === Run Process Report ===
run_process_report() {
    local timestamp=$(get_timestamp)
    
    echo "🔍 SysGuard 进程监控"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "⏰ $timestamp"
    echo ""
    
    # Process Summary
    echo "📊 进程概况"
    echo "  总进程数: $(get_process_count)"
    count_proc_types
    echo ""
    
    # Top CPU Consumers
    echo "🔥 CPU 消耗 TOP 10"
    echo "  %CPU    命令"
    echo "  ─────   ─────────────────────────"
    get_top_cpu
    echo ""
    
    # Top Memory Consumers
    echo "💾 内存消耗 TOP 10"
    echo "  %MEM    命令"
    echo "  ─────   ─────────────────────────"
    get_top_mem
    echo ""
    
    # OpenClaw Processes
    echo "🤖 OpenClaw 进程"
    get_openclaw_procs
    echo ""
    
    # Anomaly Detection
    echo "🚨 异常检测"
    detect_anomalies
    echo ""
    
    # Process Tree
    echo "🌳 OpenClaw 进程树"
    get_openclaw_tree
    echo ""
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# === Auto Monitor Mode (continuous) ===
run_proc_monitor() {
    local interval="${1:-10}"
    local count="${2:-0}"  # 0 = infinite
    
    local iteration=0
    log_info "Starting process monitor (interval: ${interval}s)"
    
    while true; do
        iteration=$((iteration + 1))
        clear
        echo "🔍 SysGuard 进程监控模式"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "⏰ $(get_timestamp) | 间隔: ${interval}s | 迭代: $iteration"
        echo "按 Ctrl+C 退出"
        echo ""
        
        # Check thresholds
        local cpu=$(get_cpu_usage)
        local mem=$(get_mem_usage)
        local gateway=$(check_gateway)
        
        echo "📊 系统指标"
        printf "  CPU:     %s%% %s\n" "$cpu" "$([[ $(check_threshold "$cpu" "$TH_CPU_WARN" "$TH_CPU_CRIT") == "normal" ]] && echo ✅ || echo ⚠️)"
        printf "  内存:    %s%% %s\n" "$mem" "$([[ $(check_threshold "$mem" "$TH_MEM_WARN" "$TH_MEM_CRIT") == "normal" ]] && echo ✅ || echo ⚠️)"
        printf "  Gateway: %s\n" "$([[ "$gateway" == "up" ]] && echo "✅ 运行中 (PID: $(get_gateway_pid))" || echo "❌ 已停止")"
        echo ""
        
        # Show top 5 by CPU
        echo "🔥 CPU TOP 5"
        ps aux --sort=-%cpu | head -6 | tail -5 | awk '{printf "  %5s%% %s\n", $3, $11}' 2>/dev/null
        echo ""
        
        # Show top 5 by Memory
        echo "💾 内存 TOP 5"
        ps aux --sort=-%mem | head -6 | tail -5 | awk '{printf "  %5s%% %s\n", $4, $11}' 2>/dev/null
        echo ""
        
        # Anomaly detection
        echo "🚨 异常检测"
        detect_anomalies
        echo ""
        
        # Auto-alert on critical conditions
        if [[ $(check_threshold "$mem" "$TH_MEM_WARN" "$TH_MEM_CRIT") == "critical" ]]; then
            echo "  🔴 内存严重告警! ($mem%)"
            if [[ "${AUTO_CLEAN_ENABLED:-false}" == "true" ]]; then
                echo "  💡 自动清理已启用"
            fi
        fi
        
        if [[ $(check_threshold "$cpu" "$TH_CPU_WARN" "$TH_CPU_CRIT") == "critical" ]]; then
            echo "  🔴 CPU 严重告警! ($cpu%)"
        fi
        
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        if [[ $count -gt 0 ]] && [[ $iteration -ge $count ]]; then
            break
        fi
        
        sleep "$interval"
    done
}

export -f run_process_report
export -f run_proc_monitor
export -f get_top_cpu
export -f get_top_mem
export -f detect_anomalies
export -f save_proc_snapshot
