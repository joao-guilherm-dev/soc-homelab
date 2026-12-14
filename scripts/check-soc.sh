#!/usr/bin/env bash
# =====================================================================
#  soc-homelab — checagem rápida da saúde do SOC
#  Uso: sudo ./scripts/check-soc.sh
# =====================================================================
set -uo pipefail

EVE="${EVE:-/var/log/suricata/eve.json}"
green() { printf '\033[32m%s\033[0m' "$*"; }
red()   { printf '\033[31m%s\033[0m' "$*"; }

svc() {
    if systemctl is-active --quiet "$1" 2>/dev/null; then
        printf '  %-10s %s\n' "$1" "$(green ativo)"
    else
        printf '  %-10s %s  (veja: sudo journalctl -u %s -n 30)\n' "$1" "$(red PARADO)" "$1"
    fi
}

echo "Serviços"
svc suricata
svc evebox
svc rsyslog

iface="$(grep -A1 '^af-packet:' /etc/suricata/suricata.yaml 2>/dev/null | awk '/- interface:/{print $3}')"
echo
echo "Captura"
if [[ -n "$iface" ]]; then
    if ip link show "$iface" 2>/dev/null | grep -q PROMISC; then
        echo "  $iface em modo promíscuo: $(green sim)"
    else
        echo "  $iface em modo promíscuo: $(red não) (o Suricata ativa ao rodar; confira também o VirtualBox: 'Permitir Tudo')"
    fi
fi

echo
echo "Alertas (eve.json)"
if [[ -r "$EVE" ]]; then
    total="$(grep -c '"event_type":"alert"' "$EVE" || true)"
    echo "  total no arquivo atual: $total"
    if [[ "$total" -gt 0 ]] && command -v jq >/dev/null; then
        echo "  top 5 assinaturas:"
        grep '"event_type":"alert"' "$EVE" | jq -r '.alert.signature' | sort | uniq -c | sort -rn | head -5 | sed 's/^/    /'
        echo "  último alerta:"
        grep '"event_type":"alert"' "$EVE" | tail -1 | jq -r '"    \(.timestamp)  \(.src_ip) -> \(.dest_ip):\(.dest_port)  \(.alert.signature)"'
    fi
    echo "  tamanho: $(du -h "$EVE" | cut -f1)"
else
    echo "  $(red "sem acesso a $EVE")"
fi

echo
echo "Logs remotos (rsyslog)"
if [[ -d /var/log/remote ]]; then
    found=0
    for d in /var/log/remote/*/; do
        [[ -d "$d" ]] || continue
        found=1
        echo "  $(basename "$d"): $(find "$d" -type f | wc -l) arquivo(s), último em $(stat -c %y "$d" | cut -d. -f1)"
    done
    [[ $found -eq 1 ]] || echo "  nenhum host enviou log ainda (docs/03-metasploitable-logs.md)"
fi

echo
echo "Recursos"
free -h | awk '/^Mem:/{print "  RAM: " $3 " usados de " $2}'
df -h / | awk 'NR==2{print "  Disco: " $3 " usados de " $2 " (" $5 ")"}'
