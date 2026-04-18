#!/bin/bash

# 植物大战僵尸游戏服务 - 持久化运行脚本
# 使用方法：./run.sh start|stop|restart|status

PID_FILE="/tmp/pvz-game.pid"
LOG_FILE="/tmp/pvz-game.log"
PORT=3000
GAME_DIR="/root/.openclaw/workspace/pvz-game"

start() {
    # 检查是否已在运行
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if ps -p $PID > /dev/null 2>&1; then
            echo "⚠️  服务已在运行 (PID: $PID)"
            echo "🌐 访问地址：http://localhost:$PORT"
            return 0
        fi
        rm -f "$PID_FILE"
    fi
    
    # 检查端口是否被占用
    if lsof -i:$PORT > /dev/null 2>&1; then
        echo "⚠️  端口 $PORT 已被占用，正在清理..."
        lsof -t -i:$PORT | xargs kill -9 2>/dev/null
        sleep 1
    fi
    
    cd "$GAME_DIR"
    
    # 启动服务
    nohup python3 -m http.server $PORT > "$LOG_FILE" 2>&1 &
    PID=$!
    echo $PID > "$PID_FILE"
    
    # 等待启动
    sleep 2
    
    # 检查是否启动成功
    if ps -p $PID > /dev/null 2>&1; then
        echo "✅ 服务已启动 (PID: $PID)"
        echo "🌐 访问地址：http://localhost:$PORT"
        echo "📝 日志文件：$LOG_FILE"
        echo ""
        echo "💡 提示：使用 './run.sh stop' 停止服务"
        return 0
    else
        echo "❌ 服务启动失败"
        cat "$LOG_FILE"
        rm -f "$PID_FILE"
        return 1
    fi
}

stop() {
    echo "🛑 正在停止服务..."
    
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if ps -p $PID > /dev/null 2>&1; then
            kill $PID 2>/dev/null
            sleep 1
            if ps -p $PID > /dev/null 2>&1; then
                kill -9 $PID 2>/dev/null
            fi
            echo "✅ 服务已停止 (PID: $PID)"
        else
            echo "⚠️  服务未运行"
        fi
        rm -f "$PID_FILE"
    else
        # 尝试通过端口查找
        PID=$(lsof -t -i:$PORT 2>/dev/null)
        if [ -n "$PID" ]; then
            kill -9 $PID 2>/dev/null
            echo "✅ 服务已停止"
        else
            echo "⚠️  服务未运行"
        fi
    fi
}

restart() {
    stop
    sleep 1
    start
}

status() {
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if ps -p $PID > /dev/null 2>&1; then
            echo "✅ 服务运行中 (PID: $PID)"
            echo "🌐 访问地址：http://localhost:$PORT"
            echo "📝 日志文件：$LOG_FILE"
            return 0
        fi
    fi
    
    # 检查端口
    if lsof -i:$PORT > /dev/null 2>&1; then
        echo "✅ 服务运行中 (端口 $PORT)"
        return 0
    fi
    
    echo "❌ 服务未运行"
    return 1
}

# 自动重启守护进程
daemon() {
    echo "🔄 启动守护进程..."
    while true; do
        if ! status > /dev/null 2>&1; then
            echo "⚠️  服务已停止，正在重启..."
            start
        fi
        sleep 10
    done
}

case "$1" in
    start)
        start
        ;;
    stop)
        stop
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    daemon)
        daemon
        ;;
    *)
        echo "🌻 植物大战僵尸游戏服务 🧟"
        echo "================================"
        echo "用法：$0 {start|stop|restart|status|daemon}"
        echo ""
        echo "命令说明:"
        echo "  start    - 启动服务"
        echo "  stop     - 停止服务"
        echo "  restart  - 重启服务"
        echo "  status   - 查看状态"
        echo "  daemon   - 守护进程模式（自动重启）"
        echo ""
        echo "🌐 访问地址：http://localhost:$PORT"
        echo "📝 日志文件：$LOG_FILE"
        exit 1
        ;;
esac
