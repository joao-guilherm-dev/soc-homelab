# 4. Exercícios: gerar atividade e investigar no SOC

Cada exercício gera uma atividade **controlada** a partir do Kali. O foco do projeto é o **lado defensivo**: o que o SOC vê, como investigar e como documentar. Cada exercício tem um caso correspondente em [`casos/`](../casos/).

## Regras do lab

- ✅ Tudo acontece **só** na rede Host-Only (192.168.56.0/24).
- ❌ Nunca aponte nada para IPs fora do lab, da sua rede de casa ou da internet.
- 📸 **Antes de começar:** tire um snapshot das três VMs (VirtualBox → Máquina → Tirar Snapshot).
- 🕒 Anote a **hora** de início e fim de cada exercício. Ela vira a linha do tempo do caso.

Nos comandos abaixo, troque `<IP_META>` pelo IP do Metasploitable.

---

## Exercício 1 — Reconhecimento de rede → [Caso 01](../casos/caso-01-reconhecimento.md)

No Kali:

```bash
nmap -sn 192.168.56.0/24              # descoberta de hosts
sudo nmap -sS -sV <IP_META>           # portas abertas e versões dos serviços
```

**No SOC, procure:**
- `LAB T1018 Varredura ICMP (ping sweep)`
- `LAB T1046 Possivel varredura de portas`
- Alertas `ET SCAN ...` das regras ET Open

---

## Exercício 2 — Tentativas de login repetidas → [Caso 02](../casos/caso-02-tentativas-de-login.md)

No Kali, tente entrar via SSH com um **usuário que não existe** e senha errada, umas **6 vezes seguidas**:

```bash
ssh -o KexAlgorithms=+diffie-hellman-group1-sha1 -o HostKeyAlgorithms=+ssh-rsa usuario.teste@<IP_META>
```

> O SSH do Metasploitable é de 2008, por isso as opções de algoritmo antigo. Se o SSH do Kali recusar a negociação mesmo assim, faça as tentativas por **telnet** (`telnet <IP_META>`, usuário e senha errados). As conexões repetidas continuam aparecendo na rede, e as falhas de login aparecem no log do alvo.

**No SOC, procure:**
- Na rede: `LAB T1110.001 Muitas conexoes SSH do mesmo IP`
- No host: `sudo grep -i -E "fail|invalid" /var/log/remote/<IP_META>/*.log`

---

## Exercício 3 — Credenciais em texto claro → [Caso 03](../casos/caso-03-credenciais-texto-claro.md)

No Kali, faça um login **legítimo** com a credencial padrão do lab (`msfadmin` / `msfadmin`):

```bash
ftp <IP_META>          # login msfadmin, depois: ls e bye
ftp <IP_META>          # agora login "anonymous", qualquer senha, depois: bye
telnet <IP_META>       # login msfadmin, depois: exit
```

**No SOC, procure:**
- `LAB T1040 Senha FTP enviada em texto claro`
- `LAB T1078.001 Login FTP anonimo`
- `LAB T1040 Sessao Telnet (credenciais em texto claro)`
- Abra o alerta no EveBox e veja o **payload**: a senha aparece legível. Esse é o print do post. 📸

---

## Exercício 4 — Scanner de vulnerabilidades web → [Caso 04](../casos/caso-04-scanner-web.md)

No Kali:

```bash
nikto -h http://<IP_META>
```

Deixe rodar de 1 a 2 minutos e pare com `Ctrl+C` (não precisa terminar).

**No SOC, procure:**
- `LAB T1595.002 Scanner de vulnerabilidades web (Nikto)`
- A enxurrada de alertas `ET WEB_SERVER ...` / `ET SCAN ...`. Repare como um único IP gera dezenas de alertas em segundos.

---

## Depois de cada exercício

1. **EveBox → Alerts:** filtre pelo IP do Kali (`src_ip`) e pelo horário.
2. **Prints:** a lista de alertas, o detalhe de um alerta e o payload (quando houver).
3. **Log do host:** `sudo grep <IP_KALI> /var/log/remote/todos.log`
4. **Preencha o caso** em `casos/` e salve os prints em `docs/img/`.
5. No EveBox, **arquive** os alertas investigados (botão Archive). Isso também faz parte do trabalho de SOC.
