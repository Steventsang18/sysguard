# SysGuard - OpenClaw 系统守护技能

> 🛡️ 守护你的 OpenClaw 系统
> 
> **版本**: v2.2.0 | **状态**: 🚀 功能增强中

## 新增功能 (v2.2.0)

- **🔍 进程监控** - Top CPU/内存、异常检测、进程树
- **⚙️ 自动内存清理** - 内存过高时自动清理缓存
- **🖥️ 实时监控面板** - 持续显示系统状态
- **🤖 进程异常检测** - Zombie/高CPU/高内存进程告警
- **🔄 自动恢复** - Gateway 崩溃时可选自动重启

## 指令

| 命令 | 功能 |
|------|------|
| `sg` | 系统状态 + 命令提示 |
| `sgc` | 清理缓存 |
| `sgch` | 健康检查 |
| `sgd` | 诊断报告（8大隐藏事件） |
| `sgt [小时]` | 趋势图（默认12小时） |
| `sgm` | 实时监控面板（30s间隔） |
| `sgm --sys [s]` | 系统摘要监控（默认30s） |
| `sgm --mem [s]` | 内存专用监控 |
| `sgm --daemon` | 后台守护模式 |
| `sgp` | 进程报告 |
| `sgp --watch [s]` | 持续监控进程（默认10s） |

## 新增命令详解

### 🖥️ 实时监控面板 `sgm`
```
sgm              # 启动实时监控面板（30s刷新）
sgm --sys       # 系统摘要实时监控
sgm --sys 10    # 10秒间隔快速监控
sgm --mem       # 内存专用监控（5s间隔）
sgm --mem 3     # 3秒间隔内存监控
sgm --daemon    # 后台守护模式
```

### 🔍 进程监控 `sgp`
```
sgp              # 进程报告（Top CPU/内存/异常检测）
sgp --watch      # 持续监控进程变化（10s间隔）
sgp --watch 5    # 5秒间隔快速监控
```

### ⚙️ 自动清理配置
编辑配置文件启用自动内存清理：
```bash
# 启用自动清理
export AUTO_CLEAN_ENABLED=true
export AUTO_CLEAN_MEM_THRESHOLD=80  # 内存超过80%时自动清理
export AUTO_RESTART_ON_CRITICAL=true  # 启用自动重启
```

## 使用示例

```
sg              # 查看系统状态
sgc             # 清理缓存
sgch            # 运行健康检查
sgd             # 生成诊断报告
sgt 24          # 查看24小时趋势
sgm             # 启动实时监控面板
sgm --sys 10    # 10秒间隔快速监控
sgp             # 查看进程报告
sgp --watch     # 持续监控进程变化
```

## 功能详情

### 📊 基础监控
- **系统状态**: CPU/内存/磁盘/Gateway 实时监控
- **健康检查**: 详细检测各项指标
- **诊断报告**: 8 大隐藏事件检测
- **趋势图表**: 纯文本可视化趋势
- **缓存清理**: 释放磁盘空间

### 🔍 进程监控 (NEW)
- **Top CPU**: 消耗 CPU 最多的进程
- **Top Memory**: 消耗内存最多的进程
- **异常检测**: 高CPU/高内存/Zombie/孤儿进程
- **OpenClaw进程树**: Gateway 进程及其子进程
- **持续监控**: 支持实时刷新

### ⚙️ 自动处理 (NEW)
- **内存自动清理**: 超过阈值时自动清理缓存
- **Gateway自动重启**: 检测到崩溃时可选自动恢复
- **进程异常告警**: 发现异常进程时通知

### 📈 配置项 (NEW)
```bash
AUTO_CLEAN_ENABLED=true        # 启用自动清理
AUTO_CLEAN_MEM_THRESHOLD=85    # 内存阈值(%)
AUTO_RESTART_ON_CRITICAL=true  # 启用自动重启
```

## 安装

### 方式一：ClawHub 一键安装（推荐）
```bash
clawhub install sysguard
```

### 方式二：GitHub 克隆
```bash
git clone https://github.com/Steventsang18/sysguard.git
```

安装完成后，所有用户在任何 IM 对话中直接说 `sg` 即可使用。

## 技术特点

- **零依赖**（纯 Shell）
- **< 2s** 响应时间
- **IM 友好**输出
- **中文优先**
- **进程监控** v2.2.0
- **自动内存清理** v2.2.0
- **实时监控面板** v2.2.0

---

**版本**: v2.2.0
**作者**: Steventsang18
**许可证**: MIT
