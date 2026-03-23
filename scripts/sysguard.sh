#!/usr/bin/env bash
#===============================================================================
# SysGuard - System Guardian for OpenClaw
# Main Entry Point
#===============================================================================

set -euo pipefail

# === Paths ===
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG_DIR="$SCRIPT_DIR/config"
DATA_DIR="$SCRIPT_DIR/data"
LIB_DIR="$SCRIPT_DIR/scripts/lib"

# === Load Libraries ===
for lib in "$LIB_DIR"/*.sh; do
    [[ -f "$lib" ]] && source "$lib"
done

# === Command Router ===
CMD="${1:-status}"

case "$CMD" in
    check|health-check)
        source "$SCRIPT_DIR/scripts/health_check.sh"
        run_health_check
        ;;
    monitor)
        source "$SCRIPT_DIR/scripts/monitor.sh"
        run_monitor
        ;;
    notify)
        MSG="${2:-Test notification}"
        source "$SCRIPT_DIR/scripts/notifier.sh"
        send_notification "$MSG"
        ;;
    diagnose)
        source "$SCRIPT_DIR/scripts/diagnostics.sh"
        run_diagnostics
        ;;
    trend)
        HOURS="${2:-24}"
        source "$SCRIPT_DIR/scripts/trend.sh"
        show_trend "$HOURS"
        ;;
    status|gs)
        source "$SCRIPT_DIR/scripts/health_check.sh"
        source "$SCRIPT_DIR/scripts/ui.sh"
        run_health_check | format_status
        ;;
    clean)
        source "$SCRIPT_DIR/scripts/clean.sh"
        run_clean
        ;;
    help|--help|-h)
        echo "SysGuard v2.0 - System Guardian for OpenClaw"
        echo ""
        echo "Usage: sysguard <command>"
        echo ""
        echo "Commands:"
        echo "  status, gs       Show system status (IM-friendly)"
        echo "  check            Run health check"
        echo "  monitor          Run continuous monitoring"
        echo "  diagnose         Run diagnostic report"
        echo "  trend [hours]    Show trend chart (default: 24h)"
        echo "  notify <msg>     Send test notification"
        echo "  clean            Clean cache"
        echo "  help             Show this help"
        ;;
    *)
        echo "Unknown command: $CMD"
        echo "Run 'sysguard help' for usage"
        exit 1
        ;;
esac
