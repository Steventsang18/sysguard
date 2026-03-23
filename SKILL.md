# SysGuard - OpenClaw 系统守护技能

> 🛡️ 守护你的 OpenClaw 系统

## 功能

- **健康检查**: CPU/内存/磁盘/Gateway 状态
- **透明通知**: 异常时通知用户，由用户决定是否重启
- **趋势图表**: 纯文本可视化数据趋势
- **智能诊断**: 8 大隐藏事件检测
- **缓存清理**: 自动清理临时文件

## 指令

| 指令 | 功能 |
|------|------|
| `gs` | 显示系统状态（IM友好） |
| `gs check` | 执行健康检查 |
| `gs diagnose` | 运行诊断报告 |
| `gs trend` | 显示24h趋势图表 |
| `gs clean` | 清理缓存 |

## 安装

```bash
# 手动安装
git clone https://github.com/Steventsang18/sysguard.git
cd sysguard
chmod +x scripts/*.sh

# 配置通知
./scripts/sysguard.sh configure
```

## 配置

编辑 `config/sysguard.conf`:

```bash
NOTIFY_CHANNEL=feishu
FEISHU_WEBHOOK_URL=https://open.feishu.cn/open-apis/bot/v2/hook/xxx
```

## 技术特点

- 零依赖（纯 Shell）
- < 2s 响应时间
- JSON 历史数据
- IM 友好输出

---

**版本**: v2.0.0  
**作者**: Steventsang18  
**许可证**: MIT
