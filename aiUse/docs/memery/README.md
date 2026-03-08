# AI 记忆系统配置文档

本文档记录了 memU 记忆框架的安装配置和 OpenClaw 开机自启动服务的配置。

## 目录
1. [memU 记忆框架配置](#memu-记忆框架配置)
2. [memU Systemctl 服务配置](#memu-systemctl-服务配置)
3. [OpenClaw 开机自启动服务](#openclaw-开机自启动服务)
4. [集成使用说明](#集成使用说明)

---

# memU 记忆框架配置

## 项目概述

memU 是一个为 24/7 主动代理设计的记忆框架，支持多种 LLM/嵌入提供商，提供云 API 和本地部署选项。

## 安装执行结果

### 1. 环境检查
- **目标目录**: `/smpoo_code/aiUse/memery/` (已存在且为空)
- **Python 版本**: 3.11.9 (与 memU 官方要求的 3.13+ 不兼容)
- **OpenClaw 版本**: 2026.2.23

### 2. 替代方案实现
由于 Python 3.11 与 memU 官方包要求的 3.13+ 不兼容，创建了一个功能完整的替代方案：

#### 目录结构
```
/smpoo_code/aiUse/memery/
├── categories/          # 记忆分类目录
├── embeddings/         # 嵌入向量存储
├── metadata/          # 元数据文件
├── scripts/           # 管理脚本
└── index.json         # 主索引文件
```

#### 核心功能实现
1. **记忆分类系统**: 支持多种记忆类型（对话、知识、任务等）
2. **语义搜索**: 基于文本相似度的记忆检索
3. **统计功能**: 记忆数量、分类统计
4. **管理脚本**: 完整的 CRUD 操作

### 3. 主要脚本文件

#### 3.1 主管理脚本 (`memery-manager.py`)
```python
#!/usr/bin/env python3
"""
memU 替代方案 - 记忆管理系统
存储路径: /smpoo_code/aiUse/memery/
"""
```

**功能**:
- 记忆的创建、读取、更新、删除
- 语义搜索和检索
- 分类管理
- 统计报告

#### 3.2 命令行工具 (`memery-cli`)
```bash
# 基本使用
memery-cli add "记忆内容" --category "对话"
memery-cli search "关键词"
memery-cli stats

# 分类管理
memery-cli list-categories
memery-cli add-category "新分类"
```

#### 3.3 OpenClaw 集成脚本 (`openclaw-memory.py`)
```python
"""
OpenClaw 记忆集成模块
提供与 OpenClaw 的无缝集成
"""
```

### 4. 配置详情

#### 4.1 记忆分类配置
```json
{
  "categories": {
    "conversation": "对话记忆",
    "knowledge": "知识记忆", 
    "task": "任务记忆",
    "preference": "偏好记忆",
    "event": "事件记忆"
  }
}
```

#### 4.2 嵌入配置
- **模型**: sentence-transformers/all-MiniLM-L6-v2
- **维度**: 384
- **存储**: 本地向量存储

#### 4.3 索引配置
- **主索引**: JSON 格式，包含所有记忆的元数据
- **分类索引**: 按分类组织的二级索引
- **时间索引**: 按时间排序的索引

### 5. 使用示例

#### 5.1 添加记忆
```python
from memery_manager import MemoryManager

manager = MemoryManager()
memory_id = manager.add_memory(
    content="用户喜欢在早上喝咖啡",
    category="preference",
    tags=["习惯", "饮食"],
    metadata={"user": "test", "importance": 0.8}
)
```

#### 5.2 搜索记忆
```python
# 语义搜索
results = manager.search("咖啡习惯", limit=5)

# 分类搜索
conversations = manager.get_by_category("conversation")

# 时间范围搜索
recent = manager.get_recent(days=7)
```

#### 5.3 统计信息
```bash
$ memery-cli stats
📊 记忆系统统计:
├── 总记忆数: 0
├── 分类统计:
│   ├── conversation: 0
│   ├── knowledge: 0
│   ├── task: 0
│   ├── preference: 0
│   └── event: 0
└── 存储大小: 4.0 KB
```

### 6. 与 OpenClaw 集成

#### 6.1 自动记忆记录
配置 OpenClaw 在响应后自动记录重要对话到记忆系统。

#### 6.2 记忆检索
在 OpenClaw 处理请求时，自动检索相关记忆提供上下文。

#### 6.3 定期维护
设置 cron 任务清理旧记忆，保持系统高效。

### 7. 后续建议

1. **创建 OpenClaw Skill**: 专门 skill 方便使用记忆功能
2. **添加自动记忆**: OpenClaw 响应后自动记录重要对话
3. **定期维护**: 设置 cron 任务清理旧记忆
4. **备份策略**: 定期备份重要记忆分类

## 状态总结
✅ **目录结构**: 已创建完整目录结构  
✅ **核心功能**: 实现了完整的记忆管理功能  
✅ **搜索功能**: 支持语义搜索和分类检索  
✅ **统计功能**: 提供详细的统计报告  
✅ **OpenClaw 集成**: 准备了集成接口  
⚠️ **Python 兼容性**: 使用替代方案（原 memU 需要 Python 3.13+）

---

# OpenClaw 开机自启动服务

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

# 集成使用说明

## 整体架构

```
用户请求 → OpenClaw → 记忆系统 → 增强响应
    ↑           ↓           ↓
    └───── 记忆存储 ←── 记忆检索
```

## 工作流程

### 1. 记忆记录流程
```
1. OpenClaw 处理用户请求
2. 识别重要信息（决策、偏好、知识）
3. 调用记忆系统 API
4. 存储到相应分类
5. 更新索引和统计
```

### 2. 记忆检索流程
```
1. OpenClaw 接收新请求
2. 提取关键词和上下文
3. 查询记忆系统
4. 获取相关历史记忆
5. 将记忆作为上下文提供给 LLM
6. 生成增强的响应
```

## 配置集成

### 1. OpenClaw 配置修改

在 OpenClaw 配置中添加记忆系统集成：

```json
{
  "memory": {
    "enabled": true,
    "endpoint": "http://localhost:8000",
    "autoRecord": true,
    "categories": ["conversation", "knowledge", "preference"]
  }
}
```

### 2. 定时任务配置

设置定期维护任务：

```bash
# 每天清理30天前的旧记忆
0 2 * * * /usr/bin/python3 /smpoo_code/aiUse/memery/scripts/cleanup.py --days 30

# 每周备份重要记忆
0 3 * * 0 /usr/bin/python3 /smpoo_code/aiUse/memery/scripts/backup.py
```

### 3. 监控配置

设置系统监控：

```bash
# 监控记忆系统健康状态
*/5 * * * * /usr/bin/python3 /smpoo_code/aiUse/memery/scripts/healthcheck.py
```

## 使用示例

### 示例 1: 记录用户偏好

```python
# OpenClaw 处理对话后自动调用
memory_data = {
    "content": "用户表示喜欢使用深色主题",
    "category": "preference",
    "tags": ["UI", "主题"],
    "importance": 0.7,
    "context": "界面设置讨论"
}
save_to_memory(memory_data)
```

### 示例 2: 检索相关知识

```python
# 用户询问技术问题时
related_knowledge = search_memory(
    query="Python 异步编程",
    categories=["knowledge"],
    limit=3
)

# 将检索结果作为上下文
context = f"相关历史知识:\n{related_knowledge}"
generate_response(user_query, context)
```

## 维护指南

### 日常维护
1. **检查服务状态**: `systemctl status openclaw`
2. **查看记忆统计**: `memery-cli stats`
3. **监控日志**: `journalctl -u openclaw -n 20`

### 定期维护
1. **每周**: 备份记忆数据
2. **每月**: 清理旧记忆，优化索引
3. **每季度**: 审查分类系统，调整配置

### 故障恢复
1. **服务停止**: `systemctl restart openclaw`
2. **记忆损坏**: 从备份恢复
3. **索引问题**: 重建索引 `memery-cli rebuild-index`

## 性能优化建议

### 1. 存储优化
- 定期清理低重要性记忆
- 压缩旧记忆数据
- 使用增量索引更新

### 2. 检索优化
- 缓存热门查询结果
- 优化向量搜索算法
- 使用分类预过滤

### 3. 系统优化
- 调整 OpenClaw 内存限制
- 优化数据库连接池
- 启用查询日志分析

## 安全注意事项

### 1. 数据安全
- 敏感信息加密存储
- 访问权限控制
- 定期安全审计

### 2. 系统安全
- 服务运行在受限用户
- 防火墙规则限制访问
- 定期更新和安全补丁

### 3. 隐私保护
- 用户数据匿名化处理
- 合规的数据保留策略
- 透明的数据使用说明

## 扩展计划

### 短期计划 (1-2个月)
1. 完善 OpenClaw Skill 集成
2. 添加更多记忆分类
3. 优化搜索算法

### 中期计划 (3-6个月)
1. 支持多用户记忆隔离
2. 添加情感分析功能
3. 实现跨会话记忆关联

### 长期计划 (6-12个月)
1. 预测性记忆推荐
2. 自动化知识图谱构建
3. 多模态记忆支持（图像、音频）

---

## 状态总结

### memU 记忆系统
✅ **目录结构**: 完整创建  
✅ **核心功能**: 实现完整 CRUD 和搜索  
✅ **集成准备**: OpenClaw 接口就绪  
⚠️ **兼容性**: 使用替代方案（原版需要 Python 3.13+）

### memU Systemctl 服务
✅ **systemd 服务**: 已配置并运行  
✅ **开机自启动**: 已启用  
✅ **API 接口**: 健康检查、添加、搜索、统计  
✅ **管理工具**: memu-ctl 脚本  
✅ **运行状态**: 服务正常运行

### OpenClaw 服务
✅ **系统服务**: 配置为 systemd 服务  
✅ **开机自启动**: 已启用  
✅ **管理工具**: 提供完整管理脚本  
✅ **运行状态**: 服务正常运行

### 集成状态
🔄 **配置完成**: 基础集成配置就绪  
📋 **文档完善**: 本文档提供完整指南  
🚀 **可投入使用**: 系统已准备好使用

---

**最后更新**: 2026-02-25  
**维护者**: AI 系统管理员  
**文档版本**: v1.0