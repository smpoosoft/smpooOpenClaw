# OpenClaw 开机自启动 Systemctl 服务配置

本文档记录了如何将 OpenClaw 配置为 systemctl 开机自启动服务。

## 配置概述

已成功将 OpenClaw 配置为系统级 systemd 服务，确保在系统启动时自动运行。

## 服务文件

### 1. Systemd 服务文件 (`/etc/systemd/system/openclaw.service`)

```ini
[Unit]
Description=OpenClaw AI Assistant Service
Documentation=https://docs.openclaw.ai
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
Group=root
WorkingDirectory=/root
Environment="HOME=/root"
Environment="PATH=/root/.local/share/mise/installs/node/24.14.0/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
Environment="NODE_ENV=production"
Environment="OPENCLAW_CONFIG=/root/.openclaw/openclaw.json"
Environment="OPENCLAW_WORKSPACE=/root/.openclaw/workspace"

# 直接使用 openclaw 命令
ExecStart=/root/.local/share/mise/installs/node/24.14.0/bin/openclaw gateway --port 18789

# 优雅停止
ExecStop=/bin/kill -s TERM $MAINPID

# 重启策略
Restart=always
RestartSec=10

# 进程管理
KillMode=process
KillSignal=SIGTERM
TimeoutStopSec=30

# 资源限制
LimitNOFILE=65536
LimitNPROC=4096

# 日志配置
StandardOutput=journal
StandardError=journal
SyslogIdentifier=openclaw

# 简化安全设置
PrivateTmp=true
ProtectSystem=full
ReadWritePaths=/root/.openclaw /root/.local/share/mise /tmp

[Install]
WantedBy=multi-user.target
```

### 2. 服务管理脚本 (`/usr/local/bin/openclaw-ctl`)

创建了一个方便的服务管理脚本，支持以下命令：

```bash
# 启动服务
openclaw-ctl start

# 停止服务
openclaw-ctl stop

# 重启服务
openclaw-ctl restart

# 查看状态
openclaw-ctl status

# 启用开机自启动
openclaw-ctl enable

# 禁用开机自启动
openclaw-ctl disable

# 查看日志
openclaw-ctl logs

# 查看配置
openclaw-ctl config

# 测试服务连接
openclaw-ctl test

# 显示帮助
openclaw-ctl help
```

## 安装步骤

### 步骤 1: 创建服务文件

将上述 systemd 服务文件保存到 `/etc/systemd/system/openclaw.service`

### 步骤 2: 创建管理脚本

将服务管理脚本保存到 `/usr/local/bin/openclaw-ctl` 并赋予执行权限：

```bash
chmod +x /usr/local/bin/openclaw-ctl
```

### 步骤 3: 重新加载 systemd 配置

```bash
systemctl daemon-reload
```

### 步骤 4: 启用开机自启动

```bash
openclaw-ctl enable
# 或
systemctl enable openclaw
```

### 步骤 5: 启动服务

```bash
openclaw-ctl start
# 或
systemctl start openclaw
```

## 验证服务状态

### 1. 检查服务状态

```bash
systemctl status openclaw
```

### 2. 检查服务是否启用

```bash
systemctl is-enabled openclaw
```

### 3. 检查端口监听

```bash
ss -tlnp | grep 18789
```

### 4. 测试网关连接

```bash
openclaw gateway status
```

## 服务日志

### 查看实时日志

```bash
journalctl -u openclaw -f
```

### 查看最近日志

```bash
journalctl -u openclaw -n 50 --no-pager
```

## 故障排除

### 1. 服务启动失败

检查日志：
```bash
journalctl -u openclaw --no-pager
```

### 2. 端口未监听

确保 OpenClaw 正确启动：
```bash
systemctl restart openclaw
sleep 3
ss -tlnp | grep 18789
```

### 3. 环境变量问题

检查环境变量是否正确设置：
```bash
systemctl show openclaw --property=Environment
```

### 4. 权限问题

确保服务有正确的文件访问权限：
```bash
ls -la /root/.openclaw/
ls -la /root/.local/share/mise/
```

## 重要配置说明

### 1. 环境变量
- `PATH`: 包含 OpenClaw 二进制路径
- `OPENCLAW_CONFIG`: OpenClaw 配置文件路径
- `OPENCLAW_WORKSPACE`: 工作空间目录

### 2. 安全设置
- `PrivateTmp=true`: 使用私有临时目录
- `ProtectSystem=full`: 保护系统文件
- `ReadWritePaths`: 指定可读写路径

### 3. 重启策略
- `Restart=always`: 服务异常退出时自动重启
- `RestartSec=10`: 重启等待时间

## 开机自启动验证

重启系统后，OpenClaw 应自动启动：

```bash
# 重启系统
reboot

# 登录后检查服务状态
systemctl status openclaw
```

## 注意事项

1. **用户服务 vs 系统服务**: 之前存在用户级服务 (`~/.config/systemd/user/openclaw-gateway.service`)，现已迁移到系统级服务
2. **端口冲突**: 确保端口 18789 未被其他服务占用
3. **文件权限**: 确保 OpenClaw 有权限访问配置文件和 workspace
4. **内存限制**: 根据系统资源调整 `LimitNOFILE` 和 `LimitNPROC`

## 相关文件

- 服务文件: `/etc/systemd/system/openclaw.service`
- 管理脚本: `/usr/local/bin/openclaw-ctl`
- 配置文件: `/root/.openclaw/openclaw.json`
- 工作空间: `/root/.openclaw/workspace/`
- 日志文件: `/tmp/openclaw/openclaw-YYYY-MM-DD.log`

## 更新记录

- **2026-02-25**: 创建 systemd 服务配置，实现开机自启动
- **配置完成**: 服务已成功配置并运行

---

**状态**: ✅ 配置完成，服务正常运行  
**开机自启动**: ✅ 已启用  
**端口**: 18789  
**运行用户**: root  
**日志系统**: systemd journal