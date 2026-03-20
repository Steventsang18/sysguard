---
name: OpenClaw Health Guard
slug: openclaw-health-guard
version: 1.3.1
description: OpenClaw 系统健康守护技能 - 智能监控、主动告警、安全清理
metadata:
  category: system
  skills: ["health", "monitor", "guard", "alert", "process", "openclaw"]
  clawdbot:
    emoji: 🛡️
    os: ["linux"]
---

# OpenClaw Health Guard

零依赖的 OpenClaw 系统健康守护技能，纯 Shell 实现。

## 核心功能

| 功能 | 描述 |
|------|------|
| 🔍 智能监控 | 负载、CPU、内存、进程、Gateway |
| ⚠️ 主动告警 | 多级告警，用户提前感知 |
| 🧹 安全清理 | 保护活跃进程，只清理卡死进程 |
| 📱 飞书通知 | 可选消息推送 |

## 告警等级

| 等级 | 条件 | Emoji |
|------|------|-------|
| 正常 | 负载 < 2.0 | 🟢 |
| 警告 | 负载 > 2.0 | 🟡 |
| 严重 | 负载 > 3.0 | 🟠 |
| 危险 | 负载 > 4.0 | 🔴 |

## 快速开始

```bash
# 安装
clawhub install openclaw-health-guard
cd ~/.openclaw/workspace/skills/openclaw-health-guard
sudo ./scripts/install.sh

# 查看状态
openclaw-health status

# 检查并告警
openclaw-health check

# 手动清理
openclaw-health clean

# 暂停/恢复
openclaw-health pause
openclaw-health resume
```

## 安全机制

- 默认只告警不清理（`AUTO_CLEAN=false`）
- 保护进程列表不清理
- 有 I/O 活动的进程不清理
- 关键工作前可暂停守护

## 配置

`/etc/openclaw-health/health.conf`

```bash
LOAD_WARNING=2.0
LOAD_THRESHOLD=3.0
AUTO_CLEAN=false
FEISHU_WEBHOOK=""
```

## 技术特点

- 纯 Shell 实现，零依赖
- 主动告警，用户体验好
- 安全清理，不中断工作