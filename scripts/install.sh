#!/bin/bash
# OpenClaw Health Guard 安装脚本
# 版本: 1.3.1

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "  OpenClaw Health Guard v1.3.1 安装"
echo "=========================================="

[ "$EUID" -ne 0 ] && { echo "请使用: sudo $0"; exit 1; }

# 安装主脚本
echo "[1/4] 安装脚本..."
cp "$SCRIPT_DIR/health-monitor.sh" /usr/local/bin/h
chmod +x /usr/local/bin/h

# 创建双字母快捷命令
echo "[2/4] 创建快捷命令..."
ln -sf /usr/local/bin/h /usr/local/bin/hs   # health status
ln -sf /usr/local/bin/h /usr/local/bin/hp   # health ps
ln -sf /usr/local/bin/h /usr/local/bin/hk   # health kill
ln -sf /usr/local/bin/h /usr/local/bin/hc   # health clean

# 配置目录
echo "[3/4] 创建配置..."
mkdir -p /etc/openclaw-health
mkdir -p /var/log/openclaw-health
[ ! -f /etc/openclaw-health/health.conf ] && cp "$SKILL_DIR/config/health.conf" /etc/openclaw-health/

# 系统服务
echo "[4/4] 安装服务..."
cat > /etc/systemd/system/openclaw-health.service << 'EOF'
[Unit]
Description=OpenClaw Health Guard
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/h start
ExecStop=/usr/local/bin/h stop
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable openclaw-health

echo ""
echo "=========================================="
echo "  ✅ 安装完成！"
echo "=========================================="
echo ""
echo "快捷指令:"
echo "  hs   查看状态 (health status)"
echo "  hp   查看进程 (health ps)"
echo "  hk3  停止进程3 (health kill 3)"
echo "  hc   自动清理 (health clean)"
echo ""
echo "Gateway 重启: openclaw gateway restart"
echo ""
echo "启动守护: systemctl start openclaw-health"