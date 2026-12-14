#!/usr/bin/env bash
# =====================================================================
#  soc-homelab — instalação da VM SOC (Ubuntu Server 24.04)
#
#  Instala e configura:
#    - Suricata (IDS) escutando a rede Host-Only do lab
#    - Regras locais do lab (config/suricata/local.rules) + ET Open
#    - EveBox (painel web dos alertas) em https://<IP_DO_SOC>:5636
#    - rsyslog recebendo logs dos outros hosts do lab (UDP 514)
#    - Firewall (ufw) liberando só o necessário para a rede do lab
#
#  Uso (dentro da VM SOC, na pasta do repositório):
#    sudo ./scripts/setup-soc.sh               # detecta a interface do lab
#    sudo ./scripts/setup-soc.sh enp0s8        # ou informe a interface
#
#  Variáveis opcionais:
#    LAB_NET=192.168.56.0/24   rede Host-Only do VirtualBox
# =====================================================================
set -euo pipefail

LAB_NET="${LAB_NET:-192.168.56.0/24}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SURICATA_YAML="${SURICATA_YAML:-/etc/suricata/suricata.yaml}"
LOCAL_RULES_DEST="/etc/suricata/rules/local.rules"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!\033[0m %s\n' "$*"; }
die()  { printf '\n\033[31mERRO:\033[0m %s\n' "$*" >&2; exit 1; }

lab_prefix() { # 192.168.56.0/24 -> 192.168.56.
    local net="${LAB_NET%/*}"
    echo "${net%.*}."
}

detect_iface() {
    local prefix
    prefix="$(lab_prefix)"
    ip -o -4 addr show | awk -v p="$prefix" 'index($4, p) == 1 { print $2; exit }'
}

# ---------------------------------------------------------------------
# Ajusta o suricata.yaml. Separado em função para poder ser testado
# contra uma cópia do arquivo (SURICATA_YAML=/caminho ./setup-soc.sh --only-config <iface>).
# ---------------------------------------------------------------------
configure_suricata_yaml() {
    local yaml="$1" iface="$2"
    [[ -f "$yaml" ]] || die "Não achei $yaml"
    [[ -f "$yaml.orig" ]] || cp "$yaml" "$yaml.orig"

    # Rede do lab. O Kali fica DENTRO do HOME_NET, então EXTERNAL_NET vira "any"
    # (senão as regras ET com $EXTERNAL_NET -> $HOME_NET nunca disparam no lab).
    sed -i -E "s|^(\s*HOME_NET:).*|\1 \"[$LAB_NET]\"|" "$yaml"
    sed -i -E 's|^(\s*EXTERNAL_NET:).*|\1 "any"|' "$yaml"

    # Primeira interface da seção af-packet = interface do lab.
    sed -i -E "/^af-packet:/,/- interface:/ s|(- interface:).*|\1 $iface|" "$yaml"

    # Mostra o conteúdo do pacote no alerta (é o que deixa a senha em texto claro visível no EveBox).
    sed -i -E '0,/# payload-printable: yes/ s|# payload-printable: yes|payload-printable: yes|' "$yaml"

    # Community ID: mesmo ID de fluxo em ferramentas diferentes (útil para correlacionar).
    sed -i -E '0,/community-id: false/ s|community-id: false|community-id: true|' "$yaml"

    # Regras locais do lab.
    if ! grep -qF "$LOCAL_RULES_DEST" "$yaml"; then
        sed -i -E "/^rule-files:/a\\  - $LOCAL_RULES_DEST" "$yaml"
    fi
}

if [[ "${1:-}" == "--only-config" ]]; then
    configure_suricata_yaml "$SURICATA_YAML" "${2:?informe a interface}"
    exit 0
fi

# =====================================================================
[[ $EUID -eq 0 ]] || die "Rode como root: sudo $0"
[[ -f "$REPO/config/suricata/local.rules" ]] || die "Rode a partir do repositório soc-homelab."

IFACE="${1:-$(detect_iface)}"
[[ -n "$IFACE" ]] || die "Nenhuma interface com IP em $LAB_NET. Configure o IP fixo (docs/02-vm-soc.md) ou passe a interface: sudo $0 enp0s8"
ip link show "$IFACE" >/dev/null 2>&1 || die "A interface $IFACE não existe."
SOC_IP="$(ip -o -4 addr show "$IFACE" | awk '{print $4}' | cut -d/ -f1 | head -n1)"

step "Lab: rede $LAB_NET | interface $IFACE | IP do SOC ${SOC_IP:-?}"

step "Pacotes base"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q software-properties-common curl jq ethtool ufw rsyslog
ok "curl, jq, ethtool, ufw, rsyslog"

step "Suricata (PPA oficial da OISF)"
if ! grep -rqs "oisf/suricata-stable" /etc/apt/sources.list.d/; then
    add-apt-repository -y ppa:oisf/suricata-stable
fi
apt-get update -q
apt-get install -y -q suricata
ok "$(suricata -V)"

step "Configurando o Suricata"
install -D -m 0644 "$REPO/config/suricata/local.rules" "$LOCAL_RULES_DEST"
configure_suricata_yaml "$SURICATA_YAML" "$IFACE"
ok "HOME_NET=$LAB_NET, EXTERNAL_NET=any, af-packet=$IFACE, payload legível, regras locais"

# Offload da placa junta pacotes e atrapalha a inspeção: desliga antes de subir o serviço.
mkdir -p /etc/systemd/system/suricata.service.d
cat > /etc/systemd/system/suricata.service.d/10-lab.conf <<EOF
[Service]
ExecStartPre=-/usr/sbin/ethtool -K $IFACE gro off lro off
EOF
ok "offload GRO/LRO desligado em $IFACE"

step "Baixando regras ET Open (suricata-update)"
suricata-update -q || warn "suricata-update falhou (sem internet?). As regras locais funcionam mesmo assim."
if [[ ! -f /var/lib/suricata/rules/suricata.rules ]]; then
    install -D -m 0644 /dev/null /var/lib/suricata/rules/suricata.rules
    warn "Sem regras ET Open por enquanto. Com internet, rode: sudo suricata-update && sudo systemctl restart suricata"
fi

step "Validando a configuração"
suricata -T -c "$SURICATA_YAML" >/dev/null || die "Configuração inválida. Veja: suricata -T -c $SURICATA_YAML -v"
ok "configuração válida"

systemctl daemon-reload
systemctl enable suricata >/dev/null 2>&1
systemctl restart suricata
ok "suricata ativo"

if ! grep -rqs "/var/log/suricata" /etc/logrotate.d/; then
    cat > /etc/logrotate.d/suricata-lab <<'EOF'
/var/log/suricata/*.log /var/log/suricata/*.json {
    daily
    rotate 7
    missingok
    compress
    delaycompress
    copytruncate
    notifempty
}
EOF
    ok "logrotate: 7 dias de logs do Suricata"
fi

step "rsyslog: recebendo logs do lab em UDP 514"
install -d -o syslog -g adm -m 0750 /var/log/remote
sed "s|__LAB_NET__|$LAB_NET|g" "$REPO/config/rsyslog/10-lab-remoto.conf" > /etc/rsyslog.d/10-lab-remoto.conf
rsyslogd -N1 >/dev/null 2>&1 || die "Configuração do rsyslog inválida (rsyslogd -N1)."
systemctl restart rsyslog
ok "logs remotos em /var/log/remote/<ip>/"

step "EveBox (painel de alertas)"
if ! command -v evebox >/dev/null; then
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL https://evebox.org/files/evebox.asc -o /etc/apt/keyrings/evebox.asc
    echo "deb [signed-by=/etc/apt/keyrings/evebox.asc] https://evebox.org/files/debian stable main" \
        > /etc/apt/sources.list.d/evebox.list
    apt-get update -q
    apt-get install -y -q evebox
fi
echo 'EVEBOX_OPTS="--host 0.0.0.0 --database sqlite /var/log/suricata/eve.json"' > /etc/default/evebox
# O pacote vem com o login desligado em /etc/evebox/evebox.yaml. Liga: com o login ativo e
# nenhum usuário cadastrado, o EveBox cria o "admin" no próximo start e registra a senha no journal.
if [[ -f /etc/evebox/evebox.yaml ]]; then
    sed -i '/^authentication:/,/required:/ s/required: false/required: true/' /etc/evebox/evebox.yaml
    # Também vem com HTTPS desligado (tls.enabled: false). Liga: o EveBox gera um certificado autoassinado.
    sed -i '/^\s*tls:/,/enabled:/ s/enabled: false/enabled: true/' /etc/evebox/evebox.yaml
fi
if getent group suricata >/dev/null; then
    usermod -a -G suricata evebox
else
    warn "grupo 'suricata' não existe; garantindo leitura do eve.json pelo EveBox"
    chmod o+rx /var/log/suricata
fi
systemctl enable evebox >/dev/null 2>&1
systemctl restart evebox
ok "evebox ativo"

step "Firewall (ufw)"
ufw allow 22/tcp >/dev/null
ufw allow from "$LAB_NET" to any port 514 proto udp >/dev/null
ufw allow from "$LAB_NET" to any port 5636 proto tcp >/dev/null
ufw --force enable >/dev/null
ok "liberado: SSH, syslog (514/udp) e EveBox (5636/tcp) só para $LAB_NET"

step "Senha inicial do EveBox"
password_line=""
for _ in $(seq 1 15); do
    password_line="$(journalctl -u evebox --no-pager 2>/dev/null | grep -i -m1 -A2 'administrator username and password' || true)"
    [[ -n "$password_line" ]] && break
    sleep 2
done
if [[ -n "$password_line" ]]; then
    echo "$password_line"
else
    warn "Não achei a senha no log ainda. Rode: sudo journalctl -u evebox | grep -i -A2 password"
    warn "Ou defina uma nova: sudo evebox config users passwd admin"
fi

printf '\n\033[1;32m%s\033[0m\n' 'SOC pronto!'
cat <<EOF

  Painel EveBox ....  https://${SOC_IP:-<IP_DO_SOC>}:5636   (usuário: admin)
                      O navegador vai avisar do certificado autoassinado: é esperado.
  Alertas brutos ...  sudo tail -f /var/log/suricata/fast.log
  Logs remotos .....  sudo ls /var/log/remote/
  Saúde do SOC .....  sudo ./scripts/check-soc.sh

  Próximo passo: docs/03-metasploitable-logs.md
EOF
