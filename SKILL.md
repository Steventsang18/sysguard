---
name: SysGuard
slug: sysguard
version: 1.3.1
description: 🛡️ SysGuard - OpenClaw 系统守护，智能监控、主动告警、安全清理
metadata:
  category: system
  skills: ["health", "monitor", "guard", "alert", "process", "openclaw"]
  openclaw:
    emoji: "🛡️"
    os: ["linux"]
---

# SysGuard - 系统守护

> 🛡️ SysGuard - 守护你的系统

零依赖的 OpenClaw 系统健康守护技能，纯 Shell 实现。

## 核心功能

| 功能 | 描述 |
|------|------|
| 🔍 智能监控 | 负载、CPU、内存、进程、Gateway |
| ⚠️ 主动告警 | 多级告警，用户提前感知 |
| 🧹 安全清理 | 保护活跃进程，只清理卡死进程 |

## 告警等级

| 等级 | 条件 | Emoji |
|------|------|-------|
| 正常 | 负载 < 2.0 | 🟢 |
| 警告 | 负载 > 2.0 | 🟡 |
| 严重 | 负载 > 3.0 | 🟠 |
| 危险 | 负载 > 4.0 | 🔴 |

## 极简指令

| 指令 | 功能 | 示例 |
|------|------|------|
| `gs` | 查看系统状态 | `gs` |
| `gp` | 查看进程列表 | `gp` |
| `gk3` | 停止进程3 | `gk3` |
| `gc` | 自动清理 | `gc` |

## 安装

```bash
clawhub install sysguard
cd ~/.openclaw/workspace/skills/sysguard
sudo ./scripts/install.sh
```

## 快速开始

```bash
# 查看系统状态
gs

# 查看进程列表
gp

# 停止序号3的进程
gk3

# 自动清理异常进程
gc
```

## 为什么选择 SysGuard？

- ✅ **零依赖** - 纯 Shell 实现，无需安装任何依赖
- ✅ **极简指令** - 双字母指令，无需记忆复杂命令
- ✅ **安全可靠** - 保护活跃进程，只清理卡死进程
- ✅ **专业守护** - 多级告警，提前感知风险

## License

MIT
