#!/usr/bin/env bash
#===============================================================================
# Clean Script v2.2.0 - Cache & Memory Cleanup
#===============================================================================

source "$(dirname "${BASH_SOURCE[0]}")/lib/logger.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/config.sh"

# === Run Full Clean ===
run_clean() {
    local timestamp=$(get_timestamp)
    local freed=0
    local items_cleaned=0
    
    log_info "Starting cleanup at $timestamp"
    echo "🧹 SysGuard 清理工具"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "⏰ $timestamp"
    echo ""
    
    # Clean OpenClaw temp files
    if [[ -d "/tmp/openclaw" ]]; then
        local before=$(du -sb /tmp/openclaw 2>/dev/null | awk '{print $1}' || echo 0)
        find /tmp/openclaw -type f -mtime +1 -delete 2>/dev/null || true
        local after=$(du -sb /tmp/openclaw 2>/dev/null | awk '{print $1}' || echo 0)
        local saved=$((before - after))
        [[ $saved -gt 0 ]] && freed=$((freed + saved))
        echo "✅ OpenClaw 临时文件: $(numfmt --to=iec $saved 2>/dev/null || echo "${saved} bytes")"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean npm cache
    if command -v npm &>/dev/null; then
        npm cache clean --force 2>/dev/null || true
        echo "✅ NPM 缓存已清理"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean yarn cache
    if command -v yarn &>/dev/null; then
        yarn cache clean 2>/dev/null || true
        echo "✅ Yarn 缓存已清理"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean pip cache
    if command -v pip3 &>/dev/null; then
        pip3 cache purge 2>/dev/null || true
        echo "✅ Pip 缓存已清理"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean apt cache
    if command -v apt-get &>/dev/null && [[ $EUID -eq 0 ]]; then
        apt-get clean 2>/dev/null || true
        echo "✅ APT 缓存已清理"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean journal logs (older than 7 days)
    if command -v journalctl &>/dev/null; then
        local before_journal=$(du -sb /var/log/journal 2>/dev/null | awk '{print $1}' || echo 0)
        journalctl --vacuum-time=7d 2>/dev/null || true
        local after_journal=$(du -sb /var/log/journal 2>/dev/null | awk '{print $1}' || echo 0)
        local saved_journal=$((before_journal - after_journal))
        [[ $saved_journal -gt 0 ]] && freed=$((freed + saved_journal))
        echo "✅ 系统日志 (保留7天)"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean old history data
    local history_dir="$(dirname "${BASH_SOURCE[0]}")/../data/history"
    if [[ -d "$history_dir" ]]; then
        find "$history_dir" -name "*.json" -mtime +${HISTORY_RETENTION_DAYS} -delete 2>/dev/null || true
        echo "✅ 历史数据 (保留${HISTORY_RETENTION_DAYS}天)"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean old process snapshots
    local proc_dir="$(dirname "${BASH_SOURCE[0]}")/../data/process"
    if [[ -d "$proc_dir" ]]; then
        find "$proc_dir" -name "*.json" -mtime +${HISTORY_RETENTION_DAYS} -delete 2>/dev/null || true
        echo "✅ 进程快照 (保留${HISTORY_RETENTION_DAYS}天)"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean SysGuard logs
    local log_dir="$(dirname "${BASH_SOURCE[0]}")/../data/logs"
    if [[ -d "$log_dir" ]]; then
        find "$log_dir" -name "*.log" -mtime +30 -delete 2>/dev/null || true
        echo "✅ SysGuard 日志 (保留30天)"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    # Clean tmp files globally (only if root)
    if [[ $EUID -eq 0 ]]; then
        local tmp_before=$(du -sb /tmp 2>/dev/null | awk '{print $1}' || echo 0)
        find /tmp -type f -name "*.tmp" -mtime +1 -delete 2>/dev/null || true
        find /tmp -type f -name "*.log" -mtime +1 -delete 2>/dev/null || true
        local tmp_after=$(du -sb /tmp 2>/dev/null | awk '{print $1}' || echo 0)
        local tmp_saved=$((tmp_before - tmp_after))
        [[ $tmp_saved -gt 0 ]] && freed=$((freed + tmp_saved))
        echo "✅ 全局临时文件"
        items_cleaned=$((items_cleaned + 1))
    fi
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "✅ 清理完成 | 处理 $items_cleaned 项"
    [[ $freed -gt 0 ]] && echo "💾 释放空间: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed} bytes")"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# === Memory-Only Clean (NEW) ===
run_mem_clean() {
    local timestamp=$(get_timestamp)
    local mem_before=$(free | grep Mem | awk '{print $3}')
    
    log_info "Starting memory-only cleanup at $timestamp"
    echo "💾 SysGuard 内存清理"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "⏰ $timestamp"
    echo ""
    echo "清理前内存使用: $(free -h | grep Mem | awk '{print $3}')"
    echo ""
    
    # Run standard clean
    run_clean
    
    # Drop caches if root (aggressive memory reclaim)
    if [[ $EUID -eq 0 ]]; then
        echo ""
        echo "🔄 尝试回收系统缓存..."
        sync
        echo 3 > /proc/sys/vm/drop_caches 2>/dev/null && echo "✅ 内核缓存已回收" || echo "⚠️ 需要 root 权限"
    fi
    
    # Clear memory for specific services
    # Clear pagecache only (requires root)
    if [[ $EUID -eq 0 ]]; then
        echo 1 > /proc/sys/vm/drop_caches 2>/dev/null || true
    fi
    
    local mem_after=$(free | grep Mem | awk '{print $3}')
    local mem_freed=$((mem_before - mem_after))
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "💾 清理后内存使用: $(free -h | grep Mem | awk '{print $3}')"
    [[ $mem_freed -gt 0 ]] && echo "📉 释放内存: $(numfmt --to=iec $mem_freed 2>/dev/null || echo "${mem_freed} bytes")"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# === Quick Clean (Lightweight) ===
run_quick_clean() {
    echo "⚡ SysGuard 快速清理"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    # OpenClaw temp only
    if [[ -d "/tmp/openclaw" ]]; then
        find /tmp/openclaw -type f -mtime +0 -delete 2>/dev/null || true
        echo "✅ OpenClaw 临时文件已清理"
    fi
    
    # NPM cache
    if command -v npm &>/dev/null; then
        npm cache clean --force 2>/dev/null || true
        echo "✅ NPM 缓存已清理"
    fi
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "⚡ 快速清理完成"
}

export -f run_clean
export -f run_mem_clean
export -f run_quick_clean
