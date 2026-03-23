# 🛡️ SysGuard - OpenClaw 系统守护

> 守护你的 OpenClaw 系统

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Shell](https://img.shields.io/badge/Shell-Bash-green.svg)]()

**零依赖、极轻量、IM友好**

---

## ✨ 核心特性

| 特性 | 说明 |
|------|------|
| 🏥 **健康检查** | CPU、内存、磁盘、Gateway 状态实时监控 |
| 🔔 **透明通知** | 异常时通知用户，由用户决定是否重启（不自作主张） |
| 📊 **可视化** | 纯文本趋势图表，IM 软件内直接查看 |
| 🔍 **智能诊断** | 8 大隐藏事件自动检测 |
| 🧹 **安全清理** | 缓存清理，释放空间 |
| ⚡ **零依赖** | 纯 Shell 实现，无需安装任何软件 |

---

## 🚀 快速开始

### 安装

```bash
# 方式1: 符号链接（推荐）
ln -s ~/.openclaw/workspace/skills/sysguard/sysguard.sh /usr/local/bin/gs

# 方式2: 直接使用
~/.openclaw/workspace/skills/sysguard/sysguard.sh status
```

### 配置通知（可选）

编辑配置文件：
```bash
vim ~/.openclaw/workspace/skills/sysguard/config/sysguard.conf
```

```bash
NOTIFY_CHANNEL=feishu
FEISHU_WEBHOOK_URL=https://open.feishu.cn/open-apis/bot/v2/hook/xxx
```

---

## 📋 指令一览

| 指令 | 功能 |
|------|------|
| `gs` | IM友好状态面板 |
| `gs check` | 执行健康检查 |
| `gs diagnose` | 8大隐藏事件诊断 |
| `gs trend` | 显示24h趋势图表 |
| `gs clean` | 清理缓存 |
| `gs monitor` | 启动监控守护进程 |
| `gs help` | 显示帮助 |

---

## 📊 功能详解

### 方向 A：快速检测 + 透明通知

进程异常后 **< 30 秒** 发现并通知用户，把重启控制权交回给用户。

```
🚨 SysGuard 监控告警

⏰ 时间: 2026-03-24 00:40
🔴 状态: Gateway 无响应

📋 可能原因:
• 进程崩溃或内存不足
• 系统负载过高

🔧 建议操作:
• 执行 'openclaw gateway restart' 重启
```

### 方向 B：纯文本可视化

IM 软件内直接查看，无需跳转到浏览器。

```
📊 SysGuard 状态面板
━━━━━━━━━━━━━━━━━━━━━━
🕐 2026-03-24 00:40 | up 5d 12h
━━━━━━━━━━━━━━━━━━━━━━
CPU   █████░░░░░ 54% ✅
内存  ████░░░░░░ 40% ✅
磁盘  ███████░░░ 74% ✅
Gateway ✅ 运行中 (PID:3338082)
━━━━━━━━━━━━━━━━━━━━━━
```

### 方向 C：8 大隐藏事件诊断

| # | 事件 | 用户体验影响 |
|---|------|------------|
| 1 | Gateway 无响应 | 完全无响应 |
| 2 | 磁盘空间不足 | 备份失败、异常 |
| 3 | 内存泄漏 | 越来越慢 |
| 4 | API 响应超时 | 回复变慢 |
| 5 | 进程数异常 | 系统负载高 |
| 6 | 日志暴涨 | 磁盘耗尽 |
| 7 | Cron 堆积 | 任务卡死 |
| 8 | 网络丢包 | 超时/失败 |

---

## 🏗️ 项目结构

```
sysguard/
├── sysguard.sh              # 主入口
├── SKILL.md                 # OpenClaw 技能定义
├── README.md                # 本文档
├── LICENSE                  # MIT 许可证
├── config/
│   └── sysguard.conf       # 配置文件
├── data/
│   └── history/            # JSON 历史数据
└── scripts/
    ├── lib/
    │   ├── config.sh       # 配置库
    │   ├── logger.sh       # 日志库
    │   └── util.sh         # 工具库
    ├── health_check.sh     # 健康检查
    ├── diagnostics.sh      # 诊断引擎
    ├── notifier.sh         # 通知模块
    ├── trend.sh            # 趋势图表
    ├── ui.sh              # UI 格式化
    ├── clean.sh           # 清理模块
    └── monitor.sh         # 监控引擎
```

---

## 🎯 与 AgentFlow 对比

| 维度 | AgentFlow | SysGuard |
|------|-----------|----------|
| 进程自愈 | ❌ | ✅ 透明通知 |
| Gateway RPC 集成 | ❌ | ✅ 深度探测 |
| 趋势预警 | ❌ | ✅ 趋势图表 |
| IM 友好输出 | ⚠️ 基础 | ✅ 优化 |
| 诊断知识库 | ❌ | ✅ 8大事件 |

---

## 📄 许可证

[MIT License](LICENSE)

---

## 👤 作者

**曾鹏祥**

- GitHub: [Steventsang18](https://github.com/Steventsang18)
- 主页: https://github.com/Steventsang18/sysguard

---

**🛡️ SysGuard - 守护你的系统**
