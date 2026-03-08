#!/bin/bash
# memU 服务管理脚本

SERVICE_NAME="memu"
SERVICE_FILE="/root/memu.service"
LOG_FILE="/smpoo_code/aiUse/memery/memu_server.log"
PORT=8000

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

show_help() {
    echo "memU 记忆系统服务管理脚本"
    echo ""
    echo "用法: $0 <命令>"
    echo ""
    echo "命令:"
    echo "  install    安装 systemd 服务"
    echo "  uninstall  卸载 systemd 服务"
    echo "  start      启动 memU 服务"
    echo "  stop       停止 memU 服务"
    echo "  restart    重启 memU 服务"
    echo "  status     查看服务状态"
    echo "  enable     启用开机自启动"
    echo "  disable    禁用开机自启动"
    echo "  logs       查看服务日志"
    echo "  test       测试服务连接"
    echo "  setup      快速安装和配置"
    echo "  help       显示此帮助信息"
    echo ""
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}错误: 此命令需要 root 权限${NC}"
        exit 1
    fi
}

check_dependencies() {
    echo -e "${BLUE}检查依赖...${NC}"
    
    # 检查 Python3
    if ! command -v python3 &> /dev/null; then
        echo -e "${RED}✗ Python3 未安装${NC}"
        echo "请安装: apt-get install python3 python3-pip"
        return 1
    fi
    echo -e "${GREEN}✓ Python3 已安装${NC}"
    
    # 检查 pip3
    if ! command -v pip3 &> /dev/null; then
        echo -e "${YELLOW}⚠ pip3 未安装，尝试安装...${NC}"
        apt-get update && apt-get install -y python3-pip 2>/dev/null || {
            echo -e "${RED}✗ 无法安装 pip3${NC}"
            return 1
        }
    fi
    echo -e "${GREEN}✓ pip3 已安装${NC}"
    
    # 检查 Python 包
    echo -e "${BLUE}检查 Python 依赖包...${NC}"
    local missing_packages=()
    for package in flask flask_cors numpy sentence_transformers; do
        if ! python3 -c "import $package" 2>/dev/null; then
            missing_packages+=($package)
        fi
    done
    
    if [ ${#missing_packages[@]} -gt 0 ]; then
        echo -e "${YELLOW}安装 Python 依赖: ${missing_packages[*]}${NC}"
        pip3 install ${missing_packages[@]} 2>/dev/null || {
            echo -e "${RED}✗ 依赖安装失败${NC}"
            echo "请手动安装: pip3 install ${missing_packages[*]}"
            return 1
        }
        echo -e "${GREEN}✓ Python 依赖安装完成${NC}"
    else
        echo -e "${GREEN}✓ 所有 Python 依赖已安装${NC}"
    fi
    
    return 0
}

install_service() {
    check_root
    
    echo -e "${BLUE}安装 memU systemd 服务...${NC}"
    
    # 检查服务文件
    if [ ! -f "$SERVICE_FILE" ]; then
        echo -e "${RED}错误: 服务文件不存在: $SERVICE_FILE${NC}"
        return 1
    fi
    
    # 尝试复制到 systemd 目录
    if [ -d "/etc/systemd/system" ] && [ -w "/etc/systemd/system" ]; then
        cp "$SERVICE_FILE" "/etc/systemd/system/$SERVICE_NAME.service"
        echo -e "${GREEN}✓ 服务文件已复制到 /etc/systemd/system/${NC}"
        
        # 重新加载 systemd
        systemctl daemon-reload 2>/dev/null && \
        echo -e "${GREEN}✓ systemd 配置已重新加载${NC}"
    else
        echo -e "${YELLOW}⚠ 无法复制到 /etc/systemd/system/ (目录不可写)${NC}"
        echo -e "${YELLOW}请手动复制: cp $SERVICE_FILE /etc/systemd/system/${NC}"
        echo -e "${YELLOW}然后运行: systemctl daemon-reload${NC}"
    fi
    
    echo -e "${GREEN}✓ memU systemd 服务安装完成${NC}"
}

start_service_direct() {
    echo -e "${BLUE}直接启动 memU 服务...${NC}"
    
    # 检查是否已在运行
    if pgrep -f "memu_server.py" > /dev/null; then
        echo -e "${YELLOW}⚠ memU 服务已在运行${NC}"
        return 0
    fi
    
    # 检查启动脚本
    START_SCRIPT="/smpoo_code/aiUse/memery/start_server.sh"
    if [ ! -f "$START_SCRIPT" ]; then
        echo -e "${RED}错误: 启动脚本不存在: $START_SCRIPT${NC}"
        return 1
    fi
    
    # 启动服务
    cd "/smpoo_code/aiUse/memery"
    nohup python3 memu_server.py > memu_server.log 2>&1 &
    SERVER_PID=$!
    
    sleep 2
    
    if ps -p $SERVER_PID > /dev/null; then
        echo -e "${GREEN}✓ memU 服务已启动 (PID: $SERVER_PID)${NC}"
        echo $SERVER_PID > memu.pid
    else
        echo -e "${RED}✗ memU 服务启动失败${NC}"
        return 1
    fi
}

stop_service_direct() {
    echo -e "${BLUE}停止 memU 服务...${NC}"
    
    # 查找进程
    if pgrep -f "memu_server.py" > /dev/null; then
        pkill -f "memu_server.py"
        sleep 1
        
        if pgrep -f "memu_server.py" > /dev/null; then
            echo -e "${YELLOW}⚠ 服务停止失败，尝试强制停止...${NC}"
            pkill -9 -f "memu_server.py"
        fi
        
        echo -e "${GREEN}✓ memU 服务已停止${NC}"
        
        # 删除 PID 文件
        rm -f "/smpoo_code/aiUse/memery/memu.pid" 2>/dev/null
    else
        echo -e "${YELLOW}⚠ memU 服务未运行${NC}"
    fi
}

start_service() {
    check_root
    
    echo -e "${BLUE}启动 memU 服务...${NC}"
    
    # 尝试使用 systemd
    if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
        if systemctl start "$SERVICE_NAME" 2>/dev/null; then
            echo -e "${GREEN}✓ 通过 systemd 启动 memU 服务${NC}"
            sleep 2
            return 0
        fi
    fi
    
    # 回退到直接启动
    echo -e "${YELLOW}⚠ 无法通过 systemd 启动，尝试直接启动...${NC}"
    start_service_direct
}

stop_service() {
    check_root
    
    echo -e "${BLUE}停止 memU 服务...${NC}"
    
    # 尝试使用 systemd
    if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
        if systemctl stop "$SERVICE_NAME" 2>/dev/null; then
            echo -e "${GREEN}✓ 通过 systemd 停止 memU 服务${NC}"
            return 0
        fi
    fi
    
    # 回退到直接停止
    echo -e "${YELLOW}⚠ 无法通过 systemd 停止，尝试直接停止...${NC}"
    stop_service_direct
}

restart_service() {
    check_root
    
    echo -e "${BLUE}重启 memU 服务...${NC}"
    
    stop_service
    sleep 1
    start_service
}

status_service() {
    echo -e "${BLUE}memU 服务状态:${NC}"
    
    # 检查 systemd 服务
    if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
        echo -e "${BLUE}systemd 服务状态:${NC}"
        systemctl status "$SERVICE_NAME" --no-pager -l 2>/dev/null || {
            echo -e "${YELLOW}systemctl 命令不可用${NC}"
        }
    fi
    
    # 检查进程
    if pgrep -f "memu_server.py" > /dev/null; then
        echo -e "${GREEN}✓ memU 进程正在运行${NC}"
        
        # 显示进程信息
        echo -e "${BLUE}进程信息:${NC}"
        ps aux | grep "memu_server.py" | grep -v grep
    else
        echo -e "${YELLOW}⚠ memU 进程未运行${NC}"
    fi
    
    # 检查端口
    if command -v ss > /dev/null; then
        if ss -tlnp | grep ":8000" > /dev/null; then
            echo -e "${GREEN}✓ 端口 8000 正在监听${NC}"
        else
            echo -e "${YELLOW}⚠ 端口 8000 未监听${NC}"
        fi
    elif command -v netstat > /dev/null; then
        if netstat -tlnp | grep ":8000" > /dev/null; then
            echo -e "${GREEN}✓ 端口 8000 正在监听${NC}"
        else
            echo -e "${YELLOW}⚠ 端口 8000 未监听${NC}"
        fi
    fi
    
    # 检查日志文件
    if [ -f "$LOG_FILE" ]; then
        LOG_SIZE=$(stat -c%s "$LOG_FILE" 2>/dev/null || echo "未知")
        echo -e "${BLUE}日志文件: $LOG_FILE (大小: $LOG_SIZE 字节)${NC}"
    fi
}

enable_service() {
    check_root
    
    echo -e "${BLUE}启用 memU 开机自启动...${NC}"
    
    if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
        if systemctl enable "$SERVICE_NAME" 2>/dev/null; then
            echo -e "${GREEN}✓ memU 开机自启动已启用${NC}"
        else
            echo -e "${YELLOW}⚠ 无法通过 systemctl 启用${NC}"
        fi
    else
        echo -e "${YELLOW}⚠ systemd 服务文件不存在，无法启用开机自启动${NC}"
        echo -e "${YELLOW}请先运行: $0 install${NC}"
    fi
}

disable_service() {
    check_root
    
    echo -e "${BLUE}禁用 memU 开机自启动...${NC}"
    
    if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
        if systemctl disable "$SERVICE_NAME" 2>/dev/null; then
            echo -e "${GREEN}✓ memU 开机自启动已禁用${NC}"
        else
            echo -e "${YELLOW}⚠ 无法通过 systemctl 禁用${NC}"
        fi
    else
        echo -e "${YELLOW}⚠ systemd 服务文件不存在${NC}"
    fi
}

show_logs() {
    echo -e "${BLUE}memU 服务日志:${NC}"
    
    if [ -f "$LOG_FILE" ]; then
        tail -50 "$LOG_FILE"
        echo ""
        echo -e "${BLUE}查看实时日志请使用: tail -f $LOG_FILE${NC}"
    else
        echo -e "${YELLOW}日志文件不存在: $LOG_FILE${NC}"
        echo -e "${YELLOW}服务可能尚未启动或日志路径不同${NC}"
    fi
}

test_service() {
    echo -e "${BLUE}测试 memU 服务连接...${NC}"
    
    # 检查进程
    if pgrep -f "memu_server.py" > /dev/null; then
        echo -e "${GREEN}✓ memU 进程正在运行${NC}"
    else
        echo -e "${RED}✗ memU 进程未运行${NC}"
        return 1
    fi
    
    # 检查端口
    if command -v nc > /dev/null; then
        if nc -z localhost 8000 2>/dev/null; then
            echo -e "${GREEN}✓ 端口 8000 正在监听${NC}"
        else
            echo -e "${RED}✗ 端口 8000 未监听${NC}"
            return 1
        fi
    fi
    
    # 测试 API 连接
    echo -e "${BLUE}测试 API 连接...${NC}"
    if command -v curl > /dev/null; then
        response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/api/health 2>/dev/null || echo "000")
        if [ "$response" = "200" ]; then
            echo -e "${GREEN}✓ API 健康检查通过 (HTTP $response)${NC}"
            
            # 获取详细状态
            echo -e "${BLUE}服务状态:${NC}"
            curl -s http://localhost:8000/api/health | python3 -m json.tool 2>/dev/null || \
            curl -s http://localhost:8000/api/health
        else
            echo -e "${RED}✗ API 健康检查失败 (HTTP $response)${NC}"
            return 1
        fi
    else
        echo -e "${YELLOW}⚠ curl 未安装，跳过 API 测试${NC}"
    fi
    
    echo -e "${GREEN}✓ memU 服务测试通过${NC}"
}

setup_service() {
    check_root
    
    echo -e "${BLUE}快速安装和配置 memU 服务...${NC}"
    echo -e "${BLUE}================================${NC}"
    
    # 1. 检查依赖
    check_dependencies || {
        echo -e "${RED}✗ 依赖检查失败${NC}"
        return 1
    }
    
    # 2. 安装服务
    install_service
    
    # 3. 启用开机自启动
    enable_service
    
    # 4. 启动服务
    start_service
    
    # 5. 测试服务
    test_service
    
    echo -e "${BLUE}================================${NC}"
    echo -e "${GREEN}✓ memU 服务安装和配置完成${NC}"
    echo ""
    echo "服务信息:"
    echo "  - 服务名称: memu"
    echo "  - 监听端口: 8000"
    echo "  - API 地址: http://localhost:8000"
    echo "  - 数据目录: /smpoo_code/aiUse/memery"
    echo "  - 日志文件: $LOG_FILE"
    echo ""
    echo "管理命令:"
    echo "  $0 status    # 查看状态"
    echo "  $0 logs      # 查看日志"
    echo "  $0 restart   # 重启服务"
    echo "  $0 stop      # 停止服务"
}

# 主程序
case "$1" in
    install)
        install_service
        ;;
    uninstall)
        echo -e "${YELLOW}此功能需要手动操作:${NC}"
        echo "1. 停止服务: $0 stop"
        echo "2. 删除服务文件: rm -f /etc/systemd/system/memu.service"
        echo "3. 重新加载 systemd: systemctl daemon-reload"
        ;;
    start)
        start_service
        ;;
    stop)
        stop_service
        ;;
    restart)
        restart_service
        ;;
    status)
        status_service
        ;;
    enable)
        enable_service
        ;;
    disable)
        disable_service
        ;;
    logs)
        show_logs
        ;;
    test)
        test_service
        ;;
    setup)
        setup_service
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        if [ -z "$1" ]; then
            show_help
        else
            echo -e "${RED}错误: 未知命令 '$1'${NC}"
            echo ""
            show_help
            exit 1
        fi
        ;;
esac