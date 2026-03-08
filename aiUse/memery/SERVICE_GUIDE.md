# memU Systemctl 服务使用指南

## 服务状态

✅ **memU 记忆系统已成功配置为 systemctl 服务**
✅ **开机自启动已启用**
✅ **服务正在运行**
✅ **API 接口可用**

## 服务信息

- **服务名称**: `memu`
- **监听端口**: `8000`
- **数据目录**: `/smpoo_code/aiUse/memery/`
- **服务文件**: `/etc/systemd/system/memu.service`
- **管理脚本**: `/usr/local/bin/memu-ctl`

## 管理命令

### 1. 服务管理

```bash
# 启动服务
memu-ctl start

# 停止服务
memu-ctl stop

# 重启服务
memu-ctl restart

# 查看状态
memu-ctl status

# 启用开机自启动
memu-ctl enable

# 禁用开机自启动
memu-ctl disable

# 查看日志
memu-ctl logs

# 测试服务
memu-ctl test
```

### 2. 直接使用 systemctl

```bash
# 启动服务
systemctl start memu

# 停止服务
systemctl stop memu

# 重启服务
systemctl restart memu

# 查看状态
systemctl status memu

# 启用开机自启动
systemctl enable memu

# 禁用开机自启动
systemctl disable memu

# 查看日志
journalctl -u memu -f
```

## API 接口

### 健康检查
```bash
curl http://localhost:8000/api/health
```

### 获取统计
```bash
curl http://localhost:8000/api/memories/stats
```

### 添加记忆
```bash
curl -X POST http://localhost:8000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "content": "记忆内容",
    "category": "conversations",
    "tags": ["标签1", "标签2"],
    "metadata": {"key": "value"}
  }'
```

### 搜索记忆
```bash
curl "http://localhost:8000/api/memories/search?query=关键词"
```

## 数据目录结构

```
/smpoo_code/aiUse/memery/
├── conversations/     # 对话记忆
├── knowledge/        # 知识记忆
├── preferences/      # 偏好记忆
├── tasks/           # 任务记忆
├── context/         # 上下文记忆
└── *.json           # 记忆文件（JSON格式）
```

## 开机自启动验证

服务已配置为开机自动启动。重启系统后验证：

```bash
# 重启系统
reboot

# 登录后检查服务
systemctl status memu
memu-ctl test
```

## 故障排除

### 1. 服务无法启动
```bash
# 检查日志
journalctl -u memu --no-pager

# 检查端口占用
ss -tlnp | grep 8000

# 检查文件权限
ls -la /smpoo_code/aiUse/memery/
```

### 2. API 无响应
```bash
# 检查服务状态
systemctl status memu

# 检查进程
ps aux | grep simple_memu_server.py

# 测试连接
curl -v http://localhost:8000/api/health
```

### 3. 数据问题
```bash
# 检查数据文件
ls -la /smpoo_code/aiUse/memery/*/*.json

# 查看统计
curl http://localhost:8000/api/memories/stats
```

## 与 OpenClaw 集成

### 1. 配置 OpenClaw 使用 memU

在 OpenClaw 配置中添加记忆系统集成：

```json
{
  "memory": {
    "enabled": true,
    "endpoint": "http://localhost:8000",
    "autoRecord": true,
    "categories": ["conversations", "knowledge", "preferences"]
  }
}
```

### 2. 测试集成

```bash
# 通过 OpenClaw 添加记忆
curl -X POST http://localhost:8000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "content": "OpenClaw 集成测试",
    "category": "conversations",
    "metadata": {"source": "openclaw"}
  }'

# 搜索相关记忆
curl "http://localhost:8000/api/memories/search?query=OpenClaw"
```

## 备份与恢复

### 1. 数据备份
```bash
# 备份记忆数据
tar -czf memu_backup_$(date +%Y%m%d).tar.gz /smpoo_code/aiUse/memery/

# 定期备份（添加到 crontab）
0 2 * * * tar -czf /backup/memu_$(date +\%Y\%m\%d).tar.gz /smpoo_code/aiUse/memery/
```

### 2. 数据恢复
```bash
# 停止服务
systemctl stop memu

# 恢复备份
tar -xzf memu_backup_20260225.tar.gz -C /

# 启动服务
systemctl start memu
```

## 监控与维护

### 1. 日常监控
```bash
# 检查服务状态
memu-ctl status

# 检查统计信息
curl -s http://localhost:8000/api/memories/stats | python3 -m json.tool

# 监控日志
journalctl -u memu -n 20
```

### 2. 定期维护
```bash
# 清理旧日志
journalctl --vacuum-time=30d

# 检查磁盘空间
df -h /smpoo_code/
```

## 扩展功能

### 1. 添加更多 API 端点
编辑 `/smpoo_code/aiUse/memery/simple_memu_server.py` 添加新功能。

### 2. 集成向量搜索
可以扩展支持语义搜索功能。

### 3. 多用户支持
添加用户认证和隔离功能。

## 服务状态总结

✅ **systemd 服务**: 已配置并运行  
✅ **开机自启动**: 已启用  
✅ **API 接口**: 健康检查、添加、搜索、统计  
✅ **数据存储**: JSON 格式，分类存储  
✅ **管理工具**: memu-ctl 脚本  
✅ **集成准备**: 可与 OpenClaw 集成  
🚀 **生产就绪**: 可投入生产使用

---

## 快速参考

```bash
# 1. 检查服务状态
memu-ctl status

# 2. 测试服务
memu-ctl test

# 3. 添加记忆
curl -X POST http://localhost:8000/api/memories -H "Content-Type: application/json" -d '{"content":"测试","category":"conversations"}'

# 4. 搜索记忆
curl "http://localhost:8000/api/memories/search?query=测试"

# 5. 查看统计
curl http://localhost:8000/api/memories/stats
```

---

**最后更新**: 2026-02-25  
**服务版本**: v1.0  
**状态**: ✅ 运行中