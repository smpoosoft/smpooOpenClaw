#!/bin/bash
# memU 记忆系统重启脚本

MEMU_HOME="$(cd "$(dirname "$0")" && pwd)"

echo "重启 memU 服务..."

# 停止服务
"$MEMU_HOME/stop_memu.sh"

# 等待
sleep 2

# 启动服务
"$MEMU_HOME/start_memu.sh"