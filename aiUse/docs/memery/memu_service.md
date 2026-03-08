# memU Systemctl 服务配置

## 服务概述

已将 memU 记忆系统配置为可开机自启动的服务，提供 REST API 接口供 OpenClaw 调用。

## 服务架构

### 1. 核心组件
- **memu_server.py**: Flask REST API 服务器
- **start_memu.sh**: 启动脚本
- **stop_memu.sh**: 停止脚本
- **restart_memu.sh**: 重启脚本
- **memu-ctl.sh**: 服务管理脚本

### 2. API 接口
```
GET    /api/health          # 健康检查
POST   /api/memories        # 添加记忆
GET    /api/memories/search # 搜索记忆
GET    /api/memories/stats  # 获取统计
GET    /api/memories/categories # 获取分类
GET    /api/memories/{category}/{id} # 获取特定记忆
DELETE /api/memories/{category}/{id} # 删除记忆
```

## 服务文件

### 1. Systemd 服务文件 (`/root/memu.service`)

```ini
[Unit]
Description=memU Memory System Service
Documentation=https://github.com/NevaMind-AI/memU
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
Group=root
WorkingDirectory=/smpoo_code/aiUse/memery
Environment="PYTHONPATH=/smpoo_code/aiUse/memery"
Environment="MEMU_HOME=/smpoo_code/aiUse/memery"
Environment="FLASK_ENV=production"
Environment="PATH=/usr/local/bin:/usr/bin:/bin"

# 使用启动脚本
ExecStart=/smpoo_code/aiUse/memery/start_server.sh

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
SyslogIdentifier=memu

# 安全设置
PrivateTmp=true
ProtectSystem=full
ReadWritePaths=/smpoo_code/aiUse/memery /tmp

[Install]
WantedBy=multi-user.target
```

### 2. 服务管理脚本 (`/smpoo_code/aiUse/memery/memu-ctl.sh`)

```bash
# 安装服务
./memu-ctl.sh install

# 启动服务
./memu-ctl.sh start

# 停止服务
./memu-ctl.sh stop

# 重启服务
./memu-ctl.sh restart

# 查看状态
./memu-ctl.sh status

# 启用开机自启动
./memu-ctl.sh enable

# 禁用开机自启动
./memu-ctl.sh disable

# 查看日志
./memu-ctl.sh logs

# 测试服务
./memu-ctl.sh test

# 快速安装配置
./memu-ctl.sh setup
```

### 3. 简化管理脚本

```bash
# 启动服务
./start_memu.sh

# 停止服务
./stop_memu.sh

# 重启服务
./restart_memu.sh
```

## 安装步骤

### 方法1: 快速安装（推荐）

```bash
cd /smpoo_code/aiUse/memery
./install_autostart.sh
```

### 方法2: 手动安装

#### 步骤1: 安装依赖
```bash
pip3 install flask flask-cors numpy sentence-transformers
```

#### 步骤2: 测试服务
```bash
./start_memu.sh
```

#### 步骤3: 配置开机自启动
```bash
# 复制服务文件
cp /root/memu.service /etc/systemd/system/

# 重新加载 systemd
systemctl daemon-reload

# 启用服务
systemctl enable memu

# 启动服务
systemctl start memu
```

## 验证服务

### 1. 检查服务状态
```bash
systemctl status memu
# 或
./memu-ctl.sh status
```

### 2. 测试 API 连接
```bash
curl http://localhost:8000/api/health
```

### 3. 添加测试记忆
```bash
curl -X POST http://localhost:8000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "content": "测试记忆内容",
    "category": "conversations",
    "tags": ["测试"],
    "metadata": {"test": true}
  }'
```

### 4. 搜索记忆
```bash
curl "http://localhost:8000/api/memories/search?query=测试"
```

## 开机自启动配置

### 1. Systemd 方式（推荐）
```bash
systemctl enable memu
```

### 2. rc.local 方式
```bash
# 编辑 /etc/rc.local，在 exit 0 前添加：
/smpoo_code/aiUse/memery/start_memu.sh &
```

### 3. Crontab 方式
```bash
# 添加以下行到 crontab
@reboot /smpoo_code/aiUse/memery/start_memu.sh
```

## 服务管理

### 日常管理命令
```bash
# 查看服务状态
./memu-ctl.sh status

# 查看实时日志
./memu-ctl.sh logs

# 重启服务
./memu-ctl.sh restart

# 测试服务连接
./memu-ctl.sh test
```

### 故障排除
```bash
# 1. 检查进程
ps aux | grep memu_server.py

# 2. 检查端口
ss -tlnp | grep 8000

# 3. 检查日志
tail -f /smpoo_code/aiUse/memery/memu_server.log

# 4. 检查依赖
python3 -c "import flask, numpy, sentence_transformers"
```

### 服务监控
```bash
# 监控脚本示例
#!/bin/bash
if ! curl -s http://localhost:8000/api/health > /dev/null; then
    echo "memU 服务异常，尝试重启..."
    ./restart_memu.sh
fi
```

## 配置说明

### 1. 环境变量
- `MEMU_HOME`: memU 主目录
- `PYTHONPATH`: Python 模块路径
- `FLASK_ENV`: Flask 环境（production/development）

### 2. 端口配置
- **默认端口**: 8000
- **修改端口**: 编辑 `memu_server.py` 中的 `PORT` 变量

### 3. 日志配置
- **日志文件**: `/smpoo_code/aiUse/memery/memu_server.log`
- **日志级别**: INFO
- **日志轮转**: 可配置 logrotate

### 4. 性能调优
```python
# 在 memu_server.py 中调整
app.config['JSONIFY_PRETTYPRINT_REGULAR'] = False  # 关闭美化输出
app.config['MAX_CONTENT_LENGTH'] = 16 * 1024 * 1024  # 最大请求大小 16MB
```

## 安全配置

### 1. 访问控制
```python
# 添加 API 密钥验证
API_KEYS = {"your-api-key": "client-name"}

@app.before_request
def check_api_key():
    api_key = request.headers.get('X-API-Key')
    if api_key not in API_KEYS:
        return jsonify({"error": "Invalid API key"}), 401
```

### 2. 防火墙规则
```bash
# 只允许本地访问
iptables -A INPUT -p tcp --dport 8000 -s 127.0.0.1 -j ACCEPT
iptables -A INPUT -p tcp --dport 8000 -j DROP
```

### 3. 数据加密
```python
# 敏感数据加密存储
from cryptography.fernet import Fernet

cipher = Fernet(key)
encrypted_data = cipher.encrypt(data.encode())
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
./stop_memu.sh

# 恢复备份
tar -xzf memu_backup_20260225.tar.gz -C /

# 启动服务
./start_memu.sh
```

## 更新与维护

### 1. 服务更新
```bash
# 停止服务
./stop_memu.sh

# 更新代码
git pull origin main  # 如果有 Git 仓库
# 或手动更新文件

# 重启服务
./start_memu.sh
```

### 2. 依赖更新
```bash
pip3 install --upgrade flask flask-cors numpy sentence-transformers
```

### 3. 日志清理
```bash
# 清理旧日志
find /smpoo_code/aiUse/memery -name "*.log" -mtime +30 -delete
```

## 状态监控

### 1. 健康检查端点
```bash
curl -s http://localhost:8000/api/health | jq .
```

### 2. 性能监控
```bash
# 监控内存使用
ps aux | grep memu_server.py | awk '{print $4,$5}'

# 监控响应时间
time curl -s http://localhost:8000/api/health > /dev/null
```

### 3. 错误监控
```bash
# 监控错误日志
tail -f /smpoo_code/aiUse/memery/memu_server.log | grep -i error
```

## 集成测试

### 1. 功能测试
```bash
# 测试添加记忆
./test_memory_add.sh

# 测试搜索功能
./test_memory_search.sh

# 测试统计功能
./test_memory_stats.sh
```

### 2. 压力测试
```bash
# 使用 ab 进行压力测试
ab -n 1000 -c 10 http://localhost:8000/api/health
```

### 3. 集成测试
```bash
# 测试 OpenClaw 集成
curl -X POST http://localhost:8000/api/memories \
  -H "Content-Type: application/json" \
  -d '{
    "content": "OpenClaw 集成测试",
    "category": "conversations",
    "metadata": {"source": "openclaw"}
  }'
```

## 故障恢复

### 1. 服务无法启动
```bash
# 检查错误
tail -f /smpoo_code/aiUse/memery/memu_server.log

# 检查依赖
pip3 list | grep -E "flask|numpy|sentence"

# 检查端口占用
lsof -i :8000
```

### 2. API 无响应
```bash
# 重启服务
./restart_memu.sh

# 检查网络
curl -v http://localhost:8000/api/health

# 检查防火墙
iptables -L -n | grep 8000
```

### 3. 数据损坏
```bash
# 从备份恢复
cp /backup/memu_latest.tar.gz .
tar -xzf memu_latest.tar.gz

# 重建索引
python3 rebuild_index.py
```

## 扩展配置

### 1. 多实例部署
```bash
# 启动多个实例（不同端口）
PORT=8001 ./start_memu.sh
PORT=8002 ./start_memu.sh

# 使用负载均衡
upstream memu_servers {
    server 127.0.0.1:8001;
    server 127.0.0.1:8002;
}
```

### 2. 数据库后端
```python
# 支持 PostgreSQL/MySQL
# 修改 memu_server.py 使用数据库连接
import psycopg2
conn = psycopg2.connect(database="memu", user="memu")
```

### 3. 缓存配置
```python
# 添加 Redis 缓存
import redis
cache = redis.Redis(host='localhost', port=6379, db=0)
```

## 服务状态

✅ **服务文件**: 已创建完整服务配置  
✅ **API 服务器**: Flask REST API 实现完成  
✅ **管理脚本**: 提供完整管理工具  
✅ **开机自启动**: 支持多种自启动方式  
✅ **监控功能**: 健康检查和状态监控  
✅ **备份恢复**: 数据备份和恢复方案  
🚀 **就绪状态**: 可投入生产使用

## 快速开始

```bash
# 1. 进入目录
cd /smpoo_code/aiUse/memery

# 2. 安装依赖
pip3 install flask flask-cors numpy sentence-transformers

# 3. 启动服务
./start_memu.sh

# 4. 测试服务
curl http://localhost:8000/api/health

# 5. 配置开机自启动
./install_autostart.sh
```

## 文件列表

```
/smpoo_code/aiUse/memery/
├── memu_server.py          # 主服务器文件
├── start_memu.sh          # 启动脚本
├── stop_memu.sh           # 停止脚本
├── restart_memu.sh        # 重启脚本
├── memu-ctl.sh            # 服务管理脚本
├── install_autostart.sh   # 开机自启动安装脚本
├── start_server.sh        # 详细启动脚本
├── memu_server.log        # 日志文件（运行时生成）
├── memu.pid               # PID 文件（运行时生成）
└── README.md              # 本文档
```

## 技术支持

如有问题，请检查：
1. 日志文件: `tail -f memu_server.log`
2. 服务状态: `./memu-ctl.sh status`
3. 网络连接: `curl -v http://localhost:8000/api/health`

---

**最后更新**: 2026-02-25  
**版本**: v1.0  
**状态**: ✅ 生产就绪