#!/bin/bash
# memU 记忆系统启动脚本（简化版）

set -e

# 设置环境
cd "$(dirname "$0")"
MEMU_HOME="$(pwd)"
LOG_FILE="$MEMU_HOME/memu_server.log"
PID_FILE="$MEMU_HOME/memu.pid"

# 颜色定义
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 检查是否已运行
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if ps -p "$PID" > /dev/null 2>&1; then
        echo -e "${YELLOW}memU 服务已在运行 (PID: $PID)${NC}"
        exit 0
    else
        # 清理旧的 PID 文件
        rm -f "$PID_FILE"
    fi
fi

# 检查 Python 环境
if ! command -v python3 > /dev/null 2>&1; then
    echo -e "${RED}错误: Python3 未安装${NC}"
    exit 1
fi

# 检查依赖
echo "检查 Python 依赖..."
python3 -c "import flask, numpy, sentence_transformers" 2>/dev/null || {
    echo "安装依赖..."
    pip3 install flask flask-cors numpy sentence-transformers 2>/dev/null || {
        echo -e "${RED}依赖安装失败${NC}"
        exit 1
    }
}

# 启动服务器
echo -e "${GREEN}启动 memU 记忆系统服务器...${NC}"
echo "数据目录: $MEMU_HOME"
echo "服务端口: 8000"
echo "日志文件: $LOG_FILE"

# 启动服务
nohup python3 memu_server.py > "$LOG_FILE" 2>&1 &
SERVER_PID=$!

# 保存 PID
echo $SERVER_PID > "$PID_FILE"

# 等待启动
sleep 3

# 检查是否启动成功
if ps -p "$SERVER_PID" > /dev/null 2>&1; then
    echo -e "${GREEN}✓ memU 服务启动成功 (PID: $SERVER_PID)${NC}"
    
    # 测试连接
    if command -v curl > /dev/null 2>&1; then
        sleep 2
        if curl -s http://localhost:8000/api/health > /dev/null 2>&1; then
            echo -e "${GREEN}✓ API 服务正常${NC}"
        else
            echo -e "${YELLOW}⚠ API 服务可能未就绪，请稍后重试${NC}"
        fi
    fi
    
    echo ""
    echo "服务信息:"
    echo "  - PID 文件: $PID_FILE"
    echo "  - 日志文件: $LOG_FILE"
    echo "  - API 地址: http://localhost:8000"
    echo ""
    echo "停止服务: ./stop_memu.sh"
    echo "查看日志: tail -f $LOG_FILE"
else
    echo -e "${RED}✗ memU 服务启动失败${NC}"
    echo "查看日志: tail -f $LOG_FILE"
    exit 1
fi