# 🛡️ SysGuard - System Guardian for OpenClaw

> Zero-dependency, ultra-lightweight, IM-friendly system monitoring
>
> **Version: v2.2.0** | Pure Shell | MIT License

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Shell](https://img.shields.io/badge/Shell-Bash-green.svg)]()

**SysGuard** is a pure Shell-based system guardian for OpenClaw. It provides real-time monitoring, intelligent diagnostics, process monitoring, and transparent notifications — all within your IM client.

---

## ✨ Features (v2.2.0)

| Feature | Description |
|---------|-------------|
| 🏥 **Health Check** | Real-time CPU, Memory, Disk, Gateway monitoring |
| 🔍 **Process Monitor** | Top CPU/Memory processes, anomaly detection, process tree |
| 📊 **Trend Visualization** | Text-based trend charts, viewable directly in IM |
| 🔔 **Transparent Notification** | Alerts on anomalies, user decides restart (no auto-restart) |
| 🧹 **Auto Memory Clean** | Optional auto-clean when memory threshold exceeded |
| 🔄 **Auto Recovery** | Optional Gateway auto-restart on critical conditions |
| 🛠️ **Real-time Monitor** | Live dashboard with configurable refresh interval |
| ⚡ **Zero Dependencies** | Pure Shell, no external packages needed |

---

## 📋 Commands

### Basic Commands

| Command | Description |
|---------|-------------|
| `sg` | System status + command hints |
| `sgc` | Clean cache (temp files, npm/pip/yarn cache, logs) |
| `sgch` | Health check |
| `sgd` | Diagnostic report (8 hidden events) |
| `sgt [hours]` | Trend chart (default: 12h) |

### Process Monitor (NEW)

| Command | Description |
|---------|-------------|
| `sgp` | Process report (Top CPU/Memory/ anomaly detection) |
| `sgp --watch` | Continuous process monitor (10s interval) |
| `sgp --watch 5` | Continuous process monitor (5s interval) |

### Real-time Monitor (NEW)

| Command | Description |
|---------|-------------|
| `sgm` | Live dashboard (30s refresh) |
| `sgm --sys` | System summary real-time monitor |
| `sgm --sys 10` | Fast monitor (10s refresh) |
| `sgm --mem` | Memory-only monitor (5s interval) |
| `sgm --daemon` | Background daemon mode |

---

## 🚀 Quick Start

### Installation

```bash
# One-click install via ClawHub (recommended)
clawhub install sysguard

# Or clone from GitHub
git clone https://github.com/Steventsang18/sysguard.git
```

Once installed, **all users** can use SysGuard in any IM conversation — Feishu, WeChat Work, DingTalk, WeChat, etc. — by simply talking to the bot.

### Usage Examples

```bash
sg              # View system status
sgc             # Clean cache
sgd             # Diagnose potential issues
sgt 24          # View 24h trend chart
sgp             # View process report
sgp --watch     # Monitor processes continuously
sgm --sys       # Start live dashboard
```

---

## 📊 Service Management

SysGuard runs as a systemd service with auto-start on boot.

```bash
systemctl status sysguard   # Check status
systemctl start sysguard   # Start
systemctl stop sysguard    # Stop
systemctl restart sysguard  # Restart
journalctl -u sysguard -f  # View logs
```

---

## 🔧 Configuration

### Enable Auto-Clean & Auto-Restart

```bash
systemctl edit sysguard
```

Add environment variables:

```ini
[Service]
Environment=AUTO_CLEAN_ENABLED=true
Environment=AUTO_CLEAN_MEM_THRESHOLD=80
Environment=AUTO_RESTART_ON_CRITICAL=true
```

### Configuration Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| AUTO_CLEAN_ENABLED | false | Enable auto memory clean |
| AUTO_CLEAN_MEM_THRESHOLD | 85 | Memory threshold (%) |
| AUTO_RESTART_ON_CRITICAL | false | Enable auto Gateway restart |
| MONITOR_INTERVAL | 30 | Monitor interval (seconds) |
| TH_CPU_WARN | 70 | CPU warning threshold (%) |
| TH_MEM_WARN | 70 | Memory warning threshold (%) |
| TH_DISK_WARN | 80 | Disk warning threshold (%) |

---

## 📁 Log Files

| Path | Description |
|------|-------------|
| /var/log/sysguard.log | systemd service log |
| /var/log/sysguard.err | Error log |
| ~/.openclaw/workspace/skills/sysguard/data/logs/status.log | Status log (30s update) |
| ~/.openclaw/workspace/skills/sysguard/data/history/*.json | Health check history |

---

## 🔍 8 Hidden Events

| # | Event | Impact |
|---|-------|--------|
| 1 | Gateway unresponsive | Total failure |
| 2 | Disk space low | Backup fails |
| 3 | Memory leak | Degrading performance |
| 4 | API timeout | Slow replies |
| 5 | Process overflow | High system load |
| 6 | Log explosion | Disk exhaustion |
| 7 | Cron buildup | Tasks stuck |
| 8 | Network packet loss | Timeouts |

---

## 🏗️ Project Structure

```
sysguard/
├── scripts/
│   ├── sysguard.sh              # Main entry
│   ├── sysguard-daemon.sh       # Daemon launcher (NEW)
│   ├── sysguard-service.sh      # systemd service script (NEW)
│   ├── process.sh               # Process monitor (NEW)
│   ├── health_check.sh          # Health check
│   ├── diagnostics.sh           # Diagnostics engine
│   ├── trend.sh                 # Trend charts
│   ├── clean.sh                 # Cache cleaner (enhanced)
│   ├── monitor.sh               # Enhanced monitor (NEW)
│   ├── ui.sh                    # UI formatter
│   ├── notifier.sh              # Notification module
│   └── lib/                     # Shared libraries
├── data/
│   ├── history/                 # JSON history data
│   ├── logs/                    # Status logs (NEW)
│   └── pid/                     # PID files (NEW)
├── config/                      # Configuration
├── SKILL.md                     # OpenClaw skill definition
└── README.md
```

---

## 📈 Resource Usage

| Resource | Usage |
|----------|-------|
| Processes | 1 |
| Memory | ~4 MB |
| CPU | ≈ 0% (intermittent mode) |

**Working Mode**:
- Wakes every 30 seconds
- Active time < 1 second per cycle
- Sleep time 29+ seconds

---

## 📄 License

[MIT License](LICENSE)

---

## 👤 Author

**Zeng Pengxiang (曾鹏祥)**

- GitHub: [Steventsang18](https://github.com/Steventsang18)
- Home: https://github.com/Steventsang18/sysguard

---

**🛡️ SysGuard — Guardian for your system**
