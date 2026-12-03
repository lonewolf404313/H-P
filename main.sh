#!/data/data/com.termux/files/usr/bin/bash

cd "$(dirname "$0")" || exit 1

RED='\033[1;31m'
GREEN='\033[1;32m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
RESET='\033[0m'

SERVER_PID=""
NGROK_PID=""

ENGINE_PID=""

banner() {
    clear
    echo -e "${RED}"
    cat <<'EOF'
██████╗ ███████╗███████╗
██╔══██╗██╔════╝╚══███╔╝
██║  ██║█████╗    ███╔╝
██║  ██║██╔══╝   ███╔╝
██████╔╝███████╗███████╗
╚═════╝ ╚══════╝╚══════╝
EOF
    echo -e "${RESET}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${RED}              ⚠ DEZ WEB ⚠${RESET}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo
}

stop_all() {
    echo
    echo -e "${RED}[*] Stopping DEZ WEB...${RESET}"

    if [ -n "$SERVER_PID" ]; then
        kill "$SERVER_PID" 2>/dev/null
    fi

    if [ -n "$NGROK_PID" ]; then
        kill "$NGROK_PID" 2>/dev/null
    fi

    if [ -n "$ENGINE_PID" ]; then
        kill -INT "$ENGINE_PID" 2>/dev/null
        wait "$ENGINE_PID" 2>/dev/null
    fi

    echo -e "${GREEN}[✓] All services stopped${RESET}"
    exit 0
}

start_engine() {
    echo -e "${WHITE}[*] Starting Engine...${RESET}"

    python -u -c '
import engine
import threading
import atexit

engine.start_backup()

def cleanup():
    engine.stop_backup()

atexit.register(cleanup)

threading.Event().wait()
' &

    ENGINE_PID=$!

    sleep 2

    if kill -0 "$ENGINE_PID" 2>/dev/null; then
        echo -e "${GREEN}[✓] ENGINE ONLINE${RESET}"
    else
        echo -e "${RED}[!] ENGINE FAILED${RESET}"
        ENGINE_PID=""
    fi
}

start_server() {
    read -p "Enter port [8080]: " PORT
    PORT=${PORT:-8080}

    echo -e "${WHITE}[*] Starting server...${RESET}"

    python -m http.server "$PORT" > server.log 2>&1 &
    SERVER_PID=$!

    sleep 2

    if kill -0 "$SERVER_PID" 2>/dev/null; then
        echo -e "${GREEN}[✓] Server ONLINE${RESET}"
        echo -e "${GREEN}http://127.0.0.1:$PORT${RESET}"
        echo -e "${GRAY}Press Ctrl+C to stop.${RESET}"

        wait "$SERVER_PID"
        SERVER_PID=""
    else
        echo -e "${RED}[!] Server failed!${RESET}"
        cat server.log
    fi
}

start_ngrok() {
    read -p "Enter port [8080]: " PORT
    PORT=${PORT:-8080}

    python -m http.server "$PORT" > server.log 2>&1 &
    SERVER_PID=$!

    sleep 2

    if ! kill -0 "$SERVER_PID" 2>/dev/null; then
        echo -e "${RED}[!] Server failed!${RESET}"
        cat server.log
        SERVER_PID=""
        return
    fi

    ngrok http "$PORT" > ngrok.log 2>&1 &
    NGROK_PID=$!

    sleep 5

    URL=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null |
        grep -o 'https://[^"]*' | head -n 1)

    echo -e "${GREEN}[✓] LOCAL SERVER ONLINE${RESET}"
    echo -e "${GREEN}http://127.0.0.1:$PORT${RESET}"

    if [ -n "$URL" ]; then
        echo -e "${GREEN}[✓] NGROK ONLINE${RESET}"
        echo -e "${RED}$URL${RESET}"
    else
        echo -e "${RED}[!] Ngrok URL পাওয়া যায়নি${RESET}"
        tail -n 10 ngrok.log
    fi

    wait "$NGROK_PID"

    kill "$SERVER_PID" 2>/dev/null
    SERVER_PID=""
    NGROK_PID=""
}

trap stop_all INT TERM

banner

echo -e "${WHITE}[*] Initializing DEZ WEB...${RESET}"

start_engine

echo
echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${GREEN}[✓] DEZ WEB READY${RESET}"
echo -e "${GREEN}[✓] ENGINE RUNNING IN BACKGROUND${RESET}"
echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

while true
do
    echo
    echo -e "${WHITE}[1]${RESET} Start Local Server"
    echo -e "${RED}[2]${RESET} Start Local + NGROK"
    echo -e "${WHITE}[3]${RESET} Exit"
    echo
    read -p "Select option: " OPTION

    case "$OPTION" in
        1)
            start_server
            ;;
        2)
            start_ngrok
            ;;
        3)
            stop_all
            ;;
        *)
            echo -e "${RED}[!] Invalid option!${RESET}"
            ;;
    esac
done
