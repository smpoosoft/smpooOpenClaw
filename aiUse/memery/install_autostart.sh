#!/bin/bash
# 安装 memU 开机自启动

set -e

MEMU_HOME="/smpoo_code/aiUse/memery"
START_SCRIPT="$MEMU_HOME/start_memu.sh"
SERVICE_NAME="memu"

# 颜色定义
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "安装 memU 开机自启动..."

# 检查 root 权限
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}错误: 需要 root 权限${NC}"
    exit 1
fi

# 检查启动脚本
if [ ! -f "$START_SCRIPT" ]; then
    echo -e "${RED}错误: 启动脚本不存在: $START_SCRIPT${NC}"
    exit 1
fi

# 方法1: 尝试使用 systemd
install_systemd() {
    echo "尝试使用 systemd..."
    
    # 创建 systemd 服务文件
    cat > /tmp/memu.service << EOF
[Unit]
Description=memU Memory System Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
Group=root
WorkingDirectory=$MEMU_HOME
Environment="PYTHONPATH=$MEMU_HOME"
Environment="MEMU_HOME=$MEMU_HOME"
Environment="FLASK_ENV=production"

ExecStart=$START_SCRIPT
ExecStop=$MEMU_HOME/stop_memu.sh

Restart=always
RestartSec=10

StandardOutput=journal
StandardError=journal
SyslogIdentifier=memu

[Install]
WantedBy=multi-user.target
EOF
    
    # 复制服务文件
    if [ -d "/etc/systemd/system" ]; then
        cp /tmp/memu.service /etc/systemd/system/
        systemctl daemon-reload
        systemctl enable memu.service
        
        echo -e "${GREEN}✓ systemd 服务安装完成${NC}"
        echo "启动服务: systemctl start memu"
        echo "查看状态: systemctl status memu"
        return 0
    else
        echo -e "${YELLOW}⚠ systemd 目录不可用${NC}"
        return 1
    fi
}

# 方法2: 使用 rc.local
install_rclocal() {
    echo "使用 rc.local 方式..."
    
    # 检查 rc.local
    if [ -f "/etc/rc.local" ]; then
        RCLOCAL="/etc/rc.local"
    elif [ -f "/etc/rc.d/rc.local" ]; then
        RCLOCAL="/etc/rc.d/rc.local"
    else
        echo -e "${YELLOW}⚠ 未找到 rc.local 文件${NC}"
        return 1
    fi
    
    # 检查是否已添加
    if grep -q "$START_SCRIPT" "$RCLOCAL"; then
        echo -e "${YELLOW}⚠ 启动命令已存在于 $RCLOCAL${NC}"
        return 0
    fi
    
    # 备份原文件
    cp "$RCLOCAL" "$RCLOCAL.backup.$(date +%Y%m%d%H%M%S)"
    
    # 添加启动命令（在 exit 0 之前）
    sed -i "/^exit 0/i # memU Memory System\n$START_SCRIPT &\n" "$RCLOCAL"
    
    # 确保 rc.local 可执行
    chmod +x "$RCLOCAL"
    
    echo -e "${GREEN}✓ 已添加到 $RCLOCAL${NC}"
    return 0
}

# 方法3: 使用 crontab
install_crontab() {
    echo "使用 crontab 方式..."
    
    # 创建启动脚本
    STARTUP_SCRIPT="/etc/init.d/memu"
    
    cat > "$STARTUP_SCRIPT" << EOF
#!/bin/bash
### BEGIN INIT INFO
# Provides:          memu
# Required-Start:    \$network \$local_fs \$remote_fs
# Required-Stop:     \$network \$local_fs \$remote_fs
# Default-Start:     2 3 4 5
# Default-Stop:      0 1 6
# Short-Description: memU Memory System
# Description:       memU Memory System Service
### END INIT INFO

MEMU_HOME="$MEMU_HOME"
START_SCRIPT="\$MEMU_HOME/start_memu.sh"
STOP_SCRIPT="\$MEMU_HOME/stop_memu.sh"
PID_FILE="\$MEMU_HOME/memu.pid"

case "\$1" in
    start)
        echo "启动 memU 服务..."
        if [ -f "\$PID_FILE" ] && ps -p \$(cat "\$PID_FILE") > /dev/null 2>&1; then
            echo "服务已在运行"
        else
            cd "\$MEMU_HOME"
            \$START_SCRIPT
        fi
        ;;
    stop)
        echo "停止 memU 服务..."
        \$STOP_SCRIPT
        ;;
    restart)
        echo "重启 memU 服务..."
        \$STOP_SCRIPT
        sleep 2
        \$START_SCRIPT
        ;;
    status)
        if [ -f "\$PID_FILE" ]; then
            PID=\$(cat "\$PID_FILE")
            if ps -p "\$PID" > /dev/null 2>&1; then
                echo "memU 服务正在运行 (PID: \$PID)"
                exit 0
            else
                echo "memU 服务已停止"
                exit 1
            fi
        else
            echo "memU 服务未运行"
            exit 3
        fi
        ;;
    *)
        echo "用法: \$0 {start|stop|restart|status}"
        exit 1
        ;;
esac

exit 0
EOF
    
    chmod +x "$STARTUP_SCRIPT"
    
    # 添加到启动项
    if command -v update-rc.d > /dev/null 2>&1; then
        update-rc.d memu defaults
        echo -e "${GREEN}✓ 已添加到 init.d 启动项${NC}"
        return 0
    elif command -v chkconfig > /dev/null 2>&1; then
        chkconfig --add memu
        echo -e "${GREEN}✓ 已添加到 chkconfig 启动项${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠ 无法添加到系统启动项${NC}"
        return 1
    fi
}

# 方法4: 使用 profile 或 bashrc
install_profile() {
    echo "使用 profile 方式（用户登录时启动）..."
    
    # 创建启动脚本
    STARTUP_ENTRY="
# memU Memory System Auto-start
if [ -f '$START_SCRIPT' ]; then
    echo '启动 memU 服务...'
    '$START_SCRIPT' &
fi"
    
    # 添加到 profile
    for PROFILE in "/etc/profile" "/etc/bash.bashrc" "$HOME/.bashrc" "$HOME/.profile"; do
        if [ -f "$PROFILE" ] && [ -w "$PROFILE" ]; then
            if ! grep -q "memU Memory System" "$PROFILE"; then
                echo "$STARTUP_ENTRY" >> "$PROFILE"
                echo -e "${GREEN}✓ 已添加到 $PROFILE${NC}"
                return 0
            fi
        fi
    done
    
    echo -e "${YELLOW}⚠ 无法添加到 profile 文件${NC}"
    return 1
}

# 主安装流程
echo "选择安装方式:"
echo "1. systemd (推荐)"
echo "2. rc.local"
echo "3. init.d/crontab"
echo "4. profile/bashrc"
echo "5. 全部尝试"
echo -n "请选择 [1-5]: "
read -r choice

case $choice in
    1)
        install_systemd
        ;;
    2)
        install_rclocal
        ;;
    3)
        install_crontab
        ;;
    4)
        install_profile
        ;;
    5)
        install_systemd || install_rclocal || install_crontab || install_profile
        ;;
    *)
        echo -e "${RED}无效选择${NC}"
        exit 1
        ;;
esac

# 创建管理脚本链接
if [ ! -f "/usr/local/bin/memu-ctl" ]; then
    ln -sf "$MEMU_HOME/memu-ctl.sh" /usr/local/bin/memu-ctl 2>/dev/null || \
    echo -e "${YELLOW}⚠ 无法创建 /usr/local/bin/memu-ctl 链接${NC}"
fi

echo ""
echo -e "${GREEN}安装完成！${NC}"
echo ""
echo "管理命令:"
echo "  启动: $START_SCRIPT"
echo "  停止: $MEMU_HOME/stop_memu.sh"
echo "  重启: $MEMU_HOME/restart_memu.sh"
echo "  状态: $MEMU_HOME/memu-ctl.sh status"
echo ""
echo "服务地址: http://localhost:8000"
echo "API 文档: http://localhost:8000/api/health"