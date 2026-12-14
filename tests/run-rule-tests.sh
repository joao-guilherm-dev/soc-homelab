#!/usr/bin/env bash
# =====================================================================
#  Testa as regras de config/suricata/local.rules com tráfego real.
#
#  1. Gera tráfego "suspeito" na interface de loopback e grava um pcap
#  2. Gera tráfego normal (benigno) e grava outro pcap
#  3. Passa os dois pelo Suricata e confere:
#     - no suspeito, TODAS as regras do lab disparam
#     - no benigno, NENHUMA dispara (sem falso positivo)
#
#  Requer root (captura e SYN scan): sudo ./tests/run-rule-tests.sh
#  Dependências: suricata, nmap, tcpdump, curl, python3, ping (iputils-ping)
# =====================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RULES="$ROOT/config/suricata/local.rules"
WORK="$(mktemp -d)"
EXPECTED_SIDS=(1000001 1000002 1000003 1000004 1000005 1000006 1000007)
PIDS=()

cleanup() {
    for pid in "${PIDS[@]:-}"; do
        if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
    done
    rm -rf "$WORK"
}
trap cleanup EXIT

log() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }

if [[ $EUID -ne 0 ]]; then
    echo "Rode como root: sudo $0" >&2
    exit 1
fi
for bin in suricata nmap tcpdump curl python3 ping; do
    command -v "$bin" >/dev/null || { echo "Falta o comando: $bin" >&2; exit 1; }
done

# --- Serviços falsos de FTP (21), Telnet (23) e HTTP (8080) em localhost ---
cat > "$WORK/fake_services.py" <<'PY'
import socket, threading, http.server, socketserver

def tcp_service(port, banner):
    srv = socket.socket(); srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", port)); srv.listen()
    while True:
        conn, _ = srv.accept()
        def handle(c=conn):
            try:
                c.sendall(banner)
                while c.recv(1024):
                    c.sendall(b"331 ok\r\n")
            except OSError:
                pass
            finally:
                c.close()
        threading.Thread(target=handle, daemon=True).start()

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

threading.Thread(target=tcp_service, args=(21, b"220 FTP fake\r\n"), daemon=True).start()
threading.Thread(target=tcp_service, args=(23, b"login: "), daemon=True).start()
socketserver.TCPServer.allow_reuse_address = True
socketserver.TCPServer(("127.0.0.1", 8080), Quiet).serve_forever()
PY
python3 "$WORK/fake_services.py" &
PIDS+=($!)
sleep 1

send_tcp() { # send_tcp <porta> <texto...>
    python3 - "$@" <<'PY'
import socket, sys, time
port = int(sys.argv[1])
s = socket.create_connection(("127.0.0.1", port), timeout=3)
time.sleep(0.2)
for line in sys.argv[2:]:
    s.sendall(line.encode() + b"\r\n"); time.sleep(0.2)
s.close()
PY
}

syn_to_ssh() { timeout 1 bash -c 'exec 3<>/dev/tcp/127.0.0.1/22' 2>/dev/null || true; }

capture() { # capture <arquivo.pcap> <função>
    tcpdump -i lo -w "$1" -U -q 2>/dev/null &
    local tpid=$!
    PIDS+=("$tpid")
    sleep 1
    "$2"
    sleep 1
    kill "$tpid"
    wait "$tpid" 2>/dev/null || true
}

suspicious_traffic() {
    ping -c 12 -i 0.2 127.0.0.1 >/dev/null                      # 1000007 ping sweep
    nmap -sS -Pn -p 1-200 127.0.0.1 >/dev/null                  # 1000001 varredura
    for _ in 1 2 3 4 5 6; do syn_to_ssh; done                    # 1000002 SSH repetido
    send_tcp 23 "msfadmin" "msfadmin"                            # 1000003 telnet
    send_tcp 21 "USER anonymous" "PASS teste@lab"                # 1000004/1000005 FTP
    curl -s -o /dev/null -A "Mozilla/5.00 (Nikto/2.5.0) (Evasions:None)" http://127.0.0.1:8080/  # 1000006
}

benign_traffic() {
    ping -c 2 127.0.0.1 >/dev/null
    syn_to_ssh; syn_to_ssh
    curl -s -o /dev/null -A "Mozilla/5.0 (X11; Linux x86_64) Firefox/128.0" http://127.0.0.1:8080/
    curl -s -o /dev/null http://127.0.0.1:8080/
}

run_suricata() { # run_suricata <pcap> <dir saída>
    mkdir -p "$2"
    suricata -r "$1" -S "$RULES" -k none -l "$2" \
        --set 'vars.address-groups.HOME_NET=[127.0.0.0/8]' \
        --set 'vars.address-groups.EXTERNAL_NET=any' >/dev/null 2>"$2/stderr.log" || {
        cat "$2/stderr.log" >&2; exit 1; }
}

sids_in() { # lista os SIDs que alertaram
    python3 - "$1/eve.json" <<'PY'
import json, sys
sids = set()
with open(sys.argv[1]) as f:
    for line in f:
        ev = json.loads(line)
        if ev.get("event_type") == "alert":
            sids.add(ev["alert"]["signature_id"])
print(" ".join(str(s) for s in sorted(sids)))
PY
}

log "Validando sintaxe das regras"
suricata -T -S "$RULES" -l "$WORK" \
    --set 'vars.address-groups.HOME_NET=[127.0.0.0/8]' --set 'vars.address-groups.EXTERNAL_NET=any' >/dev/null
echo "OK"

log "Gerando tráfego suspeito"
capture "$WORK/suspeito.pcap" suspicious_traffic
log "Gerando tráfego benigno"
capture "$WORK/benigno.pcap" benign_traffic

run_suricata "$WORK/suspeito.pcap" "$WORK/out-suspeito"
run_suricata "$WORK/benigno.pcap" "$WORK/out-benigno"

fired="$(sids_in "$WORK/out-suspeito")"
benign="$(sids_in "$WORK/out-benigno")"

log "Resultado"
fail=0
for sid in "${EXPECTED_SIDS[@]}"; do
    msg="$(grep -o "msg:\"[^\"]*\"; .*sid:$sid;" "$RULES" | sed -E 's/^msg:"([^"]*)".*/\1/')"
    if [[ " $fired " == *" $sid "* ]]; then
        printf '  \033[32m[ok]\033[0m   %s  %s\n' "$sid" "$msg"
    else
        printf '  \033[31m[FALHOU]\033[0m %s  %s (não disparou)\n' "$sid" "$msg"
        fail=1
    fi
done
if [[ -n "$benign" ]]; then
    printf '  \033[31m[FALHOU]\033[0m falso positivo no tráfego benigno: %s\n' "$benign"
    fail=1
else
    printf '  \033[32m[ok]\033[0m   tráfego benigno não gerou alertas\n'
fi

exit "$fail"
