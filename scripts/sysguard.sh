#!/usr/bin/env bash
#===============================================================================
# SysGuard - System Guardian for OpenClaw
# Main Entry Point v2.2.0
#===============================================================================

set -euo pipefail

# === Paths ===
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG_DIR="$SKILL_DIR/config"
DATA_DIR="$SKILL_DIR/data"
LIB_DIR="$SCRIPT_DIR/lib"

# === Load Libraries ===
for lib in "$LIB_DIR"/*.sh; do
    [[ -f "$lib" ]] && source "$lib"
done

# === Command Hints ===
show_hints() {
    echo ""
    echo "💡 sgc清理 | sgch检查 | sgd诊断 | sgt趋势 | sgm监控 | sgp进程"
}

# === Command Router ===
CMD="${1:-}"

# === Default: Show Status ===
if [[ -z "$CMD" ]] || [[ "$CMD" == "sg" ]]; then
    source "$SCRIPT_DIR/health_check.sh"
    source "$SCRIPT_DIR/ui.sh"
    run_health_check | format_status
    show_hints
    exit 0
fi

case "$CMD" in
    # sgc = clean
    sgc|clean)
        source "$SCRIPT_DIR/clean.sh"
        run_clean
        ;;
    # sgch = health check
    sgch|check|health)
        source "$SCRIPT_DIR/health_check.sh"
        run_health_check
        ;;
    # sgd = diagnose
    sgd|diagnose|diag)
        source "$SCRIPT_DIR/diagnostics.sh"
        run_diagnostics
        ;;
    # sgt = trend
    sgt|trend)
        HOURS="${2:-12}"
        source "$SCRIPT_DIR/trend.sh"
        show_trend "$HOURS"
        ;;
    # sgm = monitor (enhanced)
    sgm|monitor)
        MODE="${2:-}"
        case "$MODE" in
            --mem|-m)
                INTERVAL="${3:-5}"
                source "$SCRIPT_DIR/monitor.sh"
                run_mem_monitor "$INTERVAL"
                ;;
            --sys|-s)
                INTERVAL="${3:-30}"
                source "$SCRIPT_DIR/monitor.sh"
                run_summary_monitor "$INTERVAL"
                ;;
            --daemon|-d)
                source "$SCRIPT_DIR/monitor.sh"
                run_daemon
                echo "Daemon started with PID: $(run_daemon)"
                ;;
            *)
                source "$SCRIPT_DIR/monitor.sh"
                run_summary_monitor 30
                ;;
        esac
        ;;
    # sgp = process monitor (NEW)
    sgp|process|proc)
        MODE="${2:-}"
        case "$MODE" in
            --watch|-w)
                INTERVAL="${3:-10}"
                source "$SCRIPT_DIR/process.sh"
                run_proc_monitor "$INTERVAL"
                ;;
            *)
                source "$SCRIPT_DIR/process.sh"
                run_process_report
                ;;
        esac
        ;;
    # sgcc = continuous monitor (NEW - alias for sgm --sys)
    sgcc|continuous)
        INTERVAL="${2:-30}"
        source "$SCRIPT_DIR/monitor.sh"
        run_summary_monitor "$INTERVAL"
        ;;
    # Legacy commands
    status|gs)
        source "$SCRIPT_DIR/health_check.sh"
        source "$SCRIPT_DIR/ui.sh"
        run_health_check | format_status
        show_hints
        ;;
    health-check|hc)
        source "$SCRIPT_DIR/health_check.sh"
        run_health_check
        ;;
    help|--help|-h)
        cat <<EOF
SysGuard v2.2.0 - 系统守护
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

用法: sg <命令> [参数]

📊 基础命令:
  sg            系统状态 + 命令提示
  sgc           清理缓存
  sgch          健康检查
  sgd           诊断报告
  sgt [小时]    趋势图 (默认12小时)

🔍 进程监控 (NEW):
  sgp           进程报告 (Top CPU/内存/异常检测)
  sgp --watch   持续监控进程 (默认10s间隔)
  sgp --watch 5 持续监控进程 (5s间隔)

🖥️ 增强监控 (NEW):
  sgm           实时监控面板 (30s间隔)
  sgm --sys     系统摘要实时监控
  sgm --sys 10  系统摘要实时监控 (10s间隔)
  sgm --mem     内存专用监控
  sgm --mem 5   内存监控 (5s间隔)
  sgm --daemon  后台守护模式

🔧 示例:
  sg            # 查看系统状态
  sgc           # 清理缓存
  sgd           # 诊断潜在问题
  sgt 24        # 查看24小时趋势
  sgp           # 查看进程报告
  sgp --watch   # 持续监控进程变化
  sgm --sys     # 启动实时监控面板

💡 新功能:
  • 自动内存清理 (启用后内存过高自动清理)
  • 进程异常检测 (高CPU/内存/Zombie进程)
  • 实时监控面板 (CPU/内存/磁盘/Gateway)
EOF
        ;;
    *)
        echo "未知命令: $CMD"
        echo "输入 sg help 查看可用命令"
        exit 1
        ;;
esac
