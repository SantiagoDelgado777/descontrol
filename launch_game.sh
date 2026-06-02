#!/bin/bash

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

GAME_PATH="/home/oem/Desktop/nuevo-proyecto-de-juego"
GODOT_EXEC="godot"

show_help() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}🎮 MODO COOPERATIVO - COMANDOS DE TERMINAL${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo -e "${YELLOW}📋 USO:${NC}"
    echo "   ./launch_game.sh server [puerto]"
    echo "   ./launch_game.sh client [ip] [puerto]"
    echo "   ./launch_game.sh local [num_jugadores]"
    echo "   ./launch_game.sh status"
    echo "   ./launch_game.sh stop"
    echo ""
}

start_server() {
    local port=${1:-9999}
    echo -e "${GREEN}🚀 Iniciando SERVIDOR en puerto $port...${NC}"
    cd "$GAME_PATH"
    $GODOT_EXEC --path "$GAME_PATH" --server $port &
    echo $! > /tmp/godot_server.pid
    echo -e "${GREEN}✅ Servidor iniciado (PID: $(cat /tmp/godot_server.pid))${NC}"
}

start_client() {
    local ip=${1:-127.0.0.1}
    local port=${2:-9999}
    echo -e "${BLUE}🔌 Conectando a $ip:$port...${NC}"
    cd "$GAME_PATH"
    $GODOT_EXEC --path "$GAME_PATH" --client $ip $port &
}

start_local_multiplayer() {
    local num=${1:-2}
    echo -e "${GREEN}🎮 Iniciando partida local con $num jugadores...${NC}"
    
    start_server 9999
    sleep 2
    
    for i in $(seq 2 $num); do
        echo -e "${BLUE}🟢 Jugador $i...${NC}"
        $GODOT_EXEC --path "$GAME_PATH" --client 127.0.0.1 9999 --name "Player$i" &
        sleep 1
    done
}

check_status() {
    if [ -f /tmp/godot_server.pid ]; then
        PID=$(cat /tmp/godot_server.pid)
        if ps -p $PID > /dev/null 2>&1; then
            echo -e "${GREEN}✅ Servidor activo (PID: $PID)${NC}"
            echo -e "${YELLOW}📡 Puertos en uso:${NC}"
            netstat -tuln | grep 9999 || echo "   No detectado"
        else
            echo -e "${RED}❌ Servidor no está corriendo${NC}"
            rm /tmp/godot_server.pid
        fi
    else
        echo -e "${RED}❌ No hay servidor activo${NC}"
    fi
}

stop_server() {
    if [ -f /tmp/godot_server.pid ]; then
        PID=$(cat /tmp/godot_server.pid)
        kill $PID 2>/dev/null
        rm /tmp/godot_server.pid
        echo -e "${RED}🛑 Servidor detenido${NC}"
    else
        echo -e "${YELLOW}⚠️ No hay servidor activo${NC}"
    fi
    
    # Matar cualquier instancia restante
    pkill -f "godot.*--client" 2>/dev/null
}

case "$1" in
    server)
        start_server $2
        ;;
    client)
        start_client $2 $3
        ;;
    local)
        start_local_multiplayer $2
        ;;
    status)
        check_status
        ;;
    stop)
        stop_server
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo -e "${RED}❌ Comando no reconocido: $1${NC}"
        show_help
        exit 1
        ;;
esac
