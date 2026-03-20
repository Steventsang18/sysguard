#!/bin/bash
# OpenClaw Health Guard 测试脚本

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HEALTH_SCRIPT="$SCRIPT_DIR/health-monitor.sh"

echo "=========================================="
echo "  OpenClaw Health Guard 测试"
echo "=========================================="

# 测试 1: 状态命令
echo ""
echo "[测试 1] 状态命令..."
$HEALTH_SCRIPT status

# 测试 2: 获取负载
echo ""
echo "[测试 2] 获取系统负载..."
load=$(cat /proc/loadavg | awk '{print $1}')
echo "当前负载: $load"

# 测试 3: 获取进程数
echo ""
echo "[测试 3] 获取进程数..."
proc_count=$(ps aux | grep -E "openclaw" | grep -v grep | wc -l)
echo "openclaw 进程数: $proc_count"

# 测试 4: Gateway 检测
echo ""
echo "[测试 4] Gateway 状态..."
if curl -s --connect-timeout 5 "http://127.0.0.1:18789/health" > /dev/null 2>&1; then
    echo "Gateway 状态: ok ✅"
else
    echo "Gateway 状态: fail ❌"
fi

# 测试 5: 单次检查
echo ""
echo "[测试 5] 单次检查..."
$HEALTH_SCRIPT check

echo ""
echo "=========================================="
echo "  ✅ 测试完成"
echo "=========================================="