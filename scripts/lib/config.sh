#!/usr/bin/env bash
#===============================================================================
# Config Library v2.2.0
#===============================================================================

CONFIG_FILE="${CONFIG_DIR:-/tmp}/sysguard.conf"

# === Default Config ===
OPENCLAW_ROOT="${OPENCLAW_ROOT:-/root/.openclaw}"
BACKUP_ROOT="${BACKUP_ROOT:-/mnt/vdc/backups}"
DATA_DISK="${DATA_DISK:-/mnt/vdc}"
MONITOR_INTERVAL="${MONITOR_INTERVAL:-30}"
NOTIFY_CHANNEL="${NOTIFY_CHANNEL:-feishu}"

# === Feishu Webhook ===
FEISHU_WEBHOOK_URL="${FEISHU_WEBHOOK_URL:-}"

# === Wecom Webhook ===
WECOM_WEBHOOK_URL="${WECOM_WEBHOOK_URL:-}"

# === Thresholds ===
TH_CPU_WARN="${TH_CPU_WARN:-70}"
TH_CPU_CRIT="${TH_CPU_CRIT:-85}"
TH_MEM_WARN="${TH_MEM_WARN:-70}"
TH_MEM_CRIT="${TH_MEM_CRIT:-85}"
TH_DISK_WARN="${TH_DISK_WARN:-80}"
TH_DISK_CRIT="${TH_DISK_CRIT:-90}"

# === History Retention ===
HISTORY_RETENTION_DAYS="${HISTORY_RETENTION_DAYS:-7}"

# === NEW: Auto-Clean Settings ===
AUTO_CLEAN_ENABLED="${AUTO_CLEAN_ENABLED:-false}"
AUTO_CLEAN_MEM_THRESHOLD="${AUTO_CLEAN_MEM_THRESHOLD:-85}"
AUTO_CLEAN_INTERVAL="${AUTO_CLEAN_INTERVAL:-300}"  # seconds between auto-cleans

# === NEW: Auto-Restart Settings ===
AUTO_RESTART_ON_CRITICAL="${AUTO_RESTART_ON_CRITICAL:-false}"

# === NEW: Process Monitor Settings ===
PROC_ANOMALY_CPU_THRESHOLD="${PROC_ANOMALY_CPU_THRESHOLD:-90}"
PROC_ANOMALY_MEM_THRESHOLD_KB="${PROC_ANOMALY_MEM_THRESHOLD_KB:-2097152}"  # 2GB in KB

# === Load Config File ===
load_config() {
    if [[ -f "$CONFIG_FILE" ]]; then
        while IFS='=' read -r key value; do
            [[ "$key" =~ ^#.*$ ]] && continue
            [[ -z "$key" ]] && continue
            key=$(echo "$key" | tr -d ' ')
            value=$(echo "$value" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
            export "$key"="$value"
        done < "$CONFIG_FILE"
    fi
}

save_config() {
    cat > "$CONFIG_FILE" <<EOF
# SysGuard Configuration v2.2.0

# === Basic Settings ===
OPENCLAW_ROOT=$OPENCLAW_ROOT
BACKUP_ROOT=$BACKUP_ROOT
DATA_DISK=$DATA_DISK
MONITOR_INTERVAL=$MONITOR_INTERVAL
NOTIFY_CHANNEL=$NOTIFY_CHANNEL

# === Webhooks ===
FEISHU_WEBHOOK_URL=$FEISHU_WEBHOOK_URL
WECOM_WEBHOOK_URL=$WECOM_WEBHOOK_URL

# === Alert Thresholds ===
TH_CPU_WARN=$TH_CPU_WARN
TH_CPU_CRIT=$TH_CPU_CRIT
TH_MEM_WARN=$TH_MEM_WARN
TH_MEM_CRIT=$TH_MEM_CRIT
TH_DISK_WARN=$TH_DISK_WARN
TH_DISK_CRIT=$TH_DISK_CRIT

# === Data Retention ===
HISTORY_RETENTION_DAYS=$HISTORY_RETENTION_DAYS

# === Auto-Clean Settings (NEW) ===
# Enable automatic memory cleanup when threshold exceeded
AUTO_CLEAN_ENABLED=$AUTO_CLEAN_ENABLED
# Memory percentage threshold to trigger auto-clean
AUTO_CLEAN_MEM_THRESHOLD=$AUTO_CLEAN_MEM_THRESHOLD
# Minimum seconds between auto-cleans
AUTO_CLEAN_INTERVAL=$AUTO_CLEAN_INTERVAL

# === Auto-Restart Settings (NEW) ===
# Automatically restart Gateway when critical conditions detected
AUTO_RESTART_ON_CRITICAL=$AUTO_RESTART_ON_CRITICAL

# === Process Monitor Settings (NEW) ===
# CPU % threshold for anomaly detection
PROC_ANOMALY_CPU_THRESHOLD=$PROC_ANOMALY_CPU_THRESHOLD
# Memory (KB) threshold for anomaly detection
PROC_ANOMALY_MEM_THRESHOLD_KB=$PROC_ANOMALY_MEM_THRESHOLD_KB
EOF
}

# Load on source
load_config

# === Show Current Config ===
show_config() {
    echo "SysGuard 当前配置"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "基本设置:"
    echo "  OPENCLAW_ROOT:   $OPENCLAW_ROOT"
    echo "  BACKUP_ROOT:    $BACKUP_ROOT"
    echo "  DATA_DISK:      $DATA_DISK"
    echo "  MONITOR_INTERVAL: ${MONITOR_INTERVAL}s"
    echo ""
    echo "告警阈值:"
    echo "  CPU:    ${TH_CPU_WARN}% 警告 / ${TH_CPU_CRIT}% 严重"
    echo "  内存:   ${TH_MEM_WARN}% 警告 / ${TH_MEM_CRIT}% 严重"
    echo "  磁盘:   ${TH_DISK_WARN}% 警告 / ${TH_DISK_CRIT}% 严重"
    echo ""
    echo "自动清理 (NEW):"
    echo "  启用:   $AUTO_CLEAN_ENABLED"
    echo "  阈值:   ${AUTO_CLEAN_MEM_THRESHOLD}% (内存)"
    echo "  间隔:   ${AUTO_CLEAN_INTERVAL}s"
    echo ""
    echo "自动重启 (NEW):"
    echo "  启用:   $AUTO_RESTART_ON_CRITICAL"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

export -f show_config
