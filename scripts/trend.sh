#!/usr/bin/env bash
#===============================================================================
# Trend Chart Generator
#===============================================================================

source "$(dirname "${BASH_SOURCE[0]}")/lib/logger.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/util.sh"

DATA_DIR="$(dirname "${BASH_SOURCE[0]}")/../data"
HISTORY_DIR="$DATA_DIR/history"

# === Generate Trend Chart ===
show_trend() {
    local hours="${1:-24}"
    local timestamp=$(get_timestamp)
    local date_key=$(get_date_key)
    
    local history_file="$HISTORY_DIR/${date_key}.json"
    
    echo "📈 SysGuard 趋势图表"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "🕐 $timestamp | 范围: 最近 ${hours}h"
    echo ""
    
    if [[ ! -f "$history_file" ]]; then
        echo "⚠️ 暂无历史数据 (执行 'gs check' 初始化)"
        return
    fi
    
    # Extract CPU trend
    echo "📊 CPU 使用率"
    generate_bar() {
        local values=$(grep -o '"cpu":.*"value":[0-9]*' "$history_file" 2>/dev/null | grep -o '[0-9]*$' | tail -${hours})
        if [[ -z "$values" ]]; then
            echo " 暂无数据"
            return
        fi
        
        for val in $values; do
            local bars=$((val / 10))
            printf "  %3s%% | " "$val"
            printf "█%.0s" $(seq 1 $bars 2>/dev/null) 2>/dev/null || true
            printf "░%.0s" $(seq 1 $((10-bars)) 2>/dev/null) 2>/dev/null || true
            printf " %s\n" "$( [[ $val -ge $TH_CPU_CRIT ]] && echo '🔴' || [[ $val -ge $TH_CPU_WARN ]] && echo '⚠️' || echo '✅' )"
        done
    }
    generate_bar
    
    echo ""
    echo "📊 内存使用率"
    generate_mem_bar() {
        local values=$(grep -o '"mem":.*"value":[0-9]*' "$history_file" 2>/dev/null | grep -o '[0-9]*$' | tail -${hours})
        if [[ -z "$values" ]]; then
            echo " 暂无数据"
            return
        fi
        
        for val in $values; do
            local bars=$((val / 10))
            printf "  %3s%% | " "$val"
            printf "█%.0s" $(seq 1 $bars 2>/dev/null) 2>/dev/null || true
            printf "░%.0s" $(seq 1 $((10-bars)) 2>/dev/null) 2>/dev/null || true
            printf " %s\n" "$( [[ $val -ge $TH_MEM_CRIT ]] && echo '🔴' || [[ $val -ge $TH_MEM_WARN ]] && echo '⚠️' || echo '✅' )"
        done
    }
    generate_mem_bar
    
    echo ""
    echo "📊 Gateway 状态"
    echo "  $([ "$(check_gateway)" = "up" ] && echo '✅ 运行中' || echo '❌ 已停止') (PID: $(get_gateway_pid))"
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "💡 建议: 'gs diagnose' 查看详细诊断"
}

export -f show_trend
