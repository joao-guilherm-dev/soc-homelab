# soc-homelab

[![CI](https://github.com/joao-guilherm-dev/soc-homelab/actions/workflows/ci.yml/badge.svg)](https://github.com/joao-guilherm-dev/soc-homelab/actions/workflows/ci.yml)
![Suricata](https://img.shields.io/badge/IDS-Suricata-ef6c00)
![MITRE ATT&CK](https://img.shields.io/badge/MITRE-ATT%26CK-red)
![RAM](https://img.shields.io/badge/roda%20em-8%20GB%20de%20RAM-3ddc97)

**Um SOC funcional dentro de um PC de 8 GB.** Um Kali gera atividade suspeita, um Metasploitable 2 serve de alvo, e uma VM de defesa detecta, registra e mostra tudo num painel. Cada exercício vira um **caso de investigação** documentado e mapeado no MITRE ATT&CK.

> *EN: Budget SOC home lab (8 GB RAM host): Suricata IDS + EveBox + rsyslog watching an isolated VirtualBox network. Custom detection rules tested in CI against generated traffic, plus documented investigation cases mapped to MITRE ATT&CK.*

![Arquitetura do lab](docs/img/arquitetura.png)

## Por que este projeto

Quase todo lab de segurança mostra o lado de quem ataca. Este aqui mostra o outro lado: **o que o time de defesa enxerga**, como investiga e como documenta. É o dia a dia de um Analista SOC.

E ele foi feito para hardware comum. O Wazuh, por exemplo, recomenda 8 GB só para ele. Aqui, as três VMs somam ~4,5 GB.

## O que tem aqui

| | |
|---|---|
| 🛡️ **SOC em um comando** | `scripts/setup-soc.sh` instala e configura Suricata, EveBox, rsyslog e firewall |
| 🎯 **7 regras próprias** + ET Open | Cada uma com técnica MITRE no metadata |
| ✅ **Regras testadas no CI** | O GitHub Actions gera tráfego real, passa pelo Suricata e confere que toda regra dispara **e** que tráfego normal não dispara nada |
| 🔎 **4 casos de investigação** | Detecção, investigação, linha do tempo, conclusão e mitigação |
| 📝 **Relatório de incidente** | Template no formato usado em empresas |
| 🔗 **Correlação rede + host** | Alertas de rede (Suricata) + logs do alvo (syslog) |

## Detecções

| SID | Regra | MITRE ATT&CK | Caso |
|---|---|---|---|
| 1000007 | Varredura ICMP (ping sweep) | [T1018](https://attack.mitre.org/techniques/T1018/) | [01](casos/caso-01-reconhecimento.md) |
| 1000001 | Varredura de portas (muitos SYN do mesmo IP) | [T1046](https://attack.mitre.org/techniques/T1046/) | [01](casos/caso-01-reconhecimento.md) |
| 1000002 | Muitas conexões SSH do mesmo IP | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) | [02](casos/caso-02-tentativas-de-login.md) |
| 1000004 | Senha FTP em texto claro | [T1040](https://attack.mitre.org/techniques/T1040/) | [03](casos/caso-03-credenciais-texto-claro.md) |
| 1000005 | Login FTP anônimo | [T1078.001](https://attack.mitre.org/techniques/T1078/001/) | [03](casos/caso-03-credenciais-texto-claro.md) |
| 1000003 | Sessão Telnet (credenciais em texto claro) | [T1040](https://attack.mitre.org/techniques/T1040/) | [03](casos/caso-03-credenciais-texto-claro.md) |
| 1000006 | Scanner de vulnerabilidades web (Nikto) | [T1595.002](https://attack.mitre.org/techniques/T1595/002/) | [04](casos/caso-04-scanner-web.md) |

As regras estão em [`config/suricata/local.rules`](config/suricata/local.rules), com limites de contagem por origem e tempo para não afogar o analista em alertas repetidos.

## Montando o lab

| Passo | Guia |
|---|---|
| 1 | [Rede Host-Only no VirtualBox](docs/01-rede-virtualbox.md) |
| 2 | [VM SOC: Ubuntu Server + `setup-soc.sh`](docs/02-vm-soc.md) |
| 3 | [Logs do Metasploitable → SOC](docs/03-metasploitable-logs.md) |
| 4 | [Exercícios e investigação](docs/04-exercicios.md) |

Resumo do passo 2, dentro da VM SOC:

```bash
git clone https://github.com/joao-guilherm-dev/soc-homelab.git
cd soc-homelab
sudo ./scripts/setup-soc.sh      # instala tudo e mostra a senha do painel
sudo ./scripts/check-soc.sh      # confere a saúde do SOC
```

Painel: `https://192.168.56.10:5636`

## Testes

```bash
sudo ./tests/run-rule-tests.sh
```

O teste sobe serviços falsos (FTP, Telnet, HTTP) em localhost, gera tráfego suspeito e tráfego normal, grava os dois em pcap e passa pelo Suricata:

```
==> Resultado
  [ok]   1000001  LAB T1046 Possivel varredura de portas (muitos SYN do mesmo IP)
  [ok]   1000002  LAB T1110.001 Muitas conexoes SSH do mesmo IP (possivel tentativa de senha)
  [ok]   1000003  LAB T1040 Sessao Telnet (credenciais em texto claro)
  [ok]   1000004  LAB T1040 Senha FTP enviada em texto claro
  [ok]   1000005  LAB T1078.001 Login FTP anonimo
  [ok]   1000006  LAB T1595.002 Scanner de vulnerabilidades web (Nikto)
  [ok]   1000007  LAB T1018 Varredura ICMP (ping sweep)
  [ok]   tráfego benigno não gerou alertas
```

O CI também roda ShellCheck nos scripts e valida o `suricata.yaml` gerado pelo setup.

## Estrutura

```
soc-homelab/
├── config/
│   ├── suricata/local.rules      # regras do lab
│   ├── rsyslog/10-lab-remoto.conf
│   └── netplan/50-lab.yaml       # IP fixo do SOC
├── scripts/
│   ├── setup-soc.sh              # instala e configura o SOC
│   └── check-soc.sh              # saúde do SOC
├── tests/run-rule-tests.sh       # tráfego real → Suricata → confere alertas
├── docs/                         # guias passo a passo
├── casos/                        # investigações documentadas
├── relatorios/                   # relatório de incidente
└── linkedin/roteiro-posts.md     # série de posts sobre o projeto
```

## Uso responsável

- A rede do lab é **Host-Only**: sem acesso à internet nem à rede de casa. O Metasploitable **nunca** deve ficar em NAT ou Bridge.
- Toda a atividade é gerada contra máquinas do próprio lab. Não use nada daqui contra sistemas que não são seus.
- A credencial que aparece nos casos (`msfadmin`) é a padrão e pública do Metasploitable 2.

## Faz parte de uma trilogia

| Projeto | Papel |
|---|---|
| [ADShield](https://github.com/joao-guilherm-dev/ADShield) | **Prevenir:** acha as brechas de configuração no Active Directory |
| [wazuh-ad-detections](https://github.com/joao-guilherm-dev/wazuh-ad-detections) | **Detectar:** regras para os ataques que exploram essas brechas |
| **soc-homelab** | **Responder:** detecção, investigação e documentação num lab de verdade |

## Roadmap

- [ ] v2 com Wazuh lendo o `eve.json` do Suricata (quando houver RAM)
- [ ] Caso 05: tráfego de *reverse shell*
- [ ] Dashboard com estatísticas dos alertas por técnica MITRE
- [ ] Alvo Windows com Sysmon

## Autor

**João Guilherme**, sysadmin Windows em São Luís/MA, com foco em automação, segurança e dados.
[github.com/joao-guilherm-dev](https://github.com/joao-guilherm-dev)

Licença [MIT](LICENSE).
