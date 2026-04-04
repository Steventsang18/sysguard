#!/usr/bin/env bash
#===============================================================================
# SysGuard Service - Non-interactive background monitoring
# This script runs as a systemd service
#===============================================================================

SCRIPT_DIR="/root/.openclaw/workspace/skills/sysguard/scripts"
LOG_DIR="/root/.openclaw/workspace/skills/sysguard/data/logs"
STATUS_LOG="$LOG_DIR/status.log"
DATA_DIR="/root/.openclaw/workspace/skills/sysguard/data"

mkdir -p "$LOG_DIR"

# === Source libraries ===
source "$SCRIPT_DIR/lib/logger.sh"
source "$SCRIPT_DIR/lib/config.sh"
source "$SCRIPT_DIR/lib/util.sh"

# === Load config ===
MONITOR_INTERVAL="${MONITOR_INTERVAL:-30}"
AUTO_CLEAN_ENABLED="${AUTO_CLEAN_ENABLED:-false}"
AUTO_CLEAN_MEM_THRESHOLD="${AUTO_CLEAN_MEM_THRESHOLD:-85}"
AUTO_RESTART_ON_CRITICAL="${AUTO_RESTART_ON_CRITICAL:-false}"

log_info "SysGuard service starting (interval: ${MONITOR_INTERVAL}s)"

# === Core check functions ===
check_system_health() {
    local cpu=$(get_cpu_usage)
    local mem=$(get_mem_usage)
    local disk=$(get_disk_usage)
    local gateway=$(check_gateway)
    echo "$cpu|$mem|$disk|$gateway"
}

try_auto_clean() {
    if [[ "${AUTO_CLEAN_ENABLED}" != "true" ]]; then
        return 0
    fi
    
    local mem=$(get_mem_usage)
    if [[ $mem -lt $AUTO_CLEAN_MEM_THRESHOLD ]]; then
        return 0
    fi
    
    log_warn "Memory high ($mem%), attempting auto-clean"
    # Clean temp files
    find /tmp/openclaw -type f -mtime +1 -delete 2>/dev/null || true
    [[ -f /var/log/sysguard.log ]] && return 0
}

check_and_restart_gateway() {
    if [[ "${AUTO_RESTART_ON_CRITICAL}" != "true" ]]; then
        return 0
    fi
    
    local gateway=$(check_gateway)
    if [[ "$gateway" != "up" ]]; then
        log_error "Gateway down, attempting restart"
        openclaw gateway restart 2>&1
    fi
}

# === Main loop ===
while true; do
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    health=$(check_system_health)
    cpu=$(echo "$health" | cut -d'|' -f1)
    mem=$(echo "$health" | cut -d'|' -f2)
    disk=$(echo "$health" | cut -d'|' -f3)
    gateway=$(echo "$health" | cut -d'|' -f4)
    pid=$(get_gateway_pid)
    load=$(get_load_avg)
    
    # Log status
    echo "[$timestamp] CPU=${cpu}% MEM=${mem}% DISK=${disk}% GATEWAY=${gateway} PID=${pid} LOAD=${load}" >> "$STATUS_LOG"
    
    # Keep only last 1000 lines
    tail -n 1000 "$STATUS_LOG" > "$STATUS_LOG.tmp" 2>/dev/null && mv "$STATUS_LOG.tmp" "$STATUS_LOG"
    
    # Auto actions
    try_auto_clean
    check_and_restart_gateway
    
    sleep "$MONITOR_INTERVAL"
done
