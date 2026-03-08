#!/bin/bash
# memU 记忆系统停止脚本

MEMU_HOME="$(cd "$(dirname "$0")" && pwd)"
PID_FILE="$MEMU_HOME/memu.pid"

# 颜色定义
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "停止 memU 服务..."

# 检查 PID 文件
if [ ! -f "$PID_FILE" ]; then
    echo -e "${YELLOW}PID 文件不存在，尝试查找进程...${NC}"
    
    # 查找 memu 进程
    PIDS=$(pgrep -f "memu_server.py" 2>/dev/null || echo "")
    
    if [ -z "$PIDS" ]; then
        echo -e "${YELLOW}memU 服务未运行${NC}"
        exit 0
    fi
    
    echo "找到进程: $PIDS"
    for PID in $PIDS; do
        kill "$PID" 2>/dev/null && echo "已发送停止信号到进程 $PID"
    done
    
    # 等待进程结束
    sleep 2
    
    # 检查是否还有进程运行
    if pgrep -f "memu_server.py" > /dev/null 2>&1; then
        echo -e "${YELLOW}进程仍在运行，发送强制停止信号...${NC}"
        pkill -9 -f "memu_server.py" 2>/dev/null
    fi
    
else
    # 使用 PID 文件
    PID=$(cat "$PID_FILE" 2>/dev/null)
    
    if [ -n "$PID" ] && ps -p "$PID" > /dev/null 2>&1; then
        echo "停止进程 $PID..."
        kill "$PID" 2>/dev/null
        
        # 等待进程结束
        for i in {1..10}; do
            if ! ps -p "$PID" > /dev/null 2>&1; then
                break
            fi
            sleep 1
        done
        
        # 如果进程还在，强制停止
        if ps -p "$PID" > /dev/null 2>&1; then
            echo -e "${YELLOW}进程未响应，强制停止...${NC}"
            kill -9 "$PID" 2>/dev/null
        fi
    fi
    
    # 删除 PID 文件
    rm -f "$PID_FILE"
fi

# 最终检查
if pgrep -f "memu_server.py" > /dev/null 2>&1; then
    echo -e "${RED}✗ 无法停止所有 memU 进程${NC}"
    echo "请手动检查: ps aux | grep memu_server.py"
    exit 1
else
    echo -e "${GREEN}✓ memU 服务已停止${NC}"
fi