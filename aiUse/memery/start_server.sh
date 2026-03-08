#!/bin/bash
# memU 记忆系统启动脚本

set -e

# 设置环境变量
export PYTHONPATH="/smpoo_code/aiUse/memery:$PYTHONPATH"
export MEMU_HOME="/smpoo_code/aiUse/memery"
export FLASK_ENV="production"

# 检查 Python 环境
if ! command -v python3 &> /dev/null; then
    echo "错误: Python3 未安装"
    exit 1
fi

# 检查依赖
echo "检查 Python 依赖..."
python3 -c "import flask, numpy, sentence_transformers" 2>/dev/null || {
    echo "安装依赖..."
    pip3 install flask flask-cors numpy sentence-transformers --quiet
}

# 切换到工作目录
cd "$MEMU_HOME"

# 启动服务器
echo "启动 memU 记忆系统服务器..."
echo "数据目录: $MEMU_HOME"
echo "服务端口: 8000"
echo "日志文件: $MEMU_HOME/memu_server.log"

exec python3 memu_server.py