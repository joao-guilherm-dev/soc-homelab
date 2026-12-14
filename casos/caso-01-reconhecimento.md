# Caso 01 — Reconhecimento de rede (descoberta de hosts e varredura de portas)

| Campo | Valor |
|---|---|
| Data | _preencher_ |
| Analista | João Guilherme |
| Severidade | Média |
| Status | _preencher_ |
| MITRE ATT&CK | [T1018](https://attack.mitre.org/techniques/T1018/) Remote System Discovery · [T1046](https://attack.mitre.org/techniques/T1046/) Network Service Discovery |
| Origem | _IP do Kali_ |
| Alvo | 192.168.56.0/24 e _IP do Metasploitable_ |

## 1. Resumo
Um host interno fez uma varredura ICMP em toda a rede do lab e, em seguida, uma varredura de portas TCP no Metasploitable. É o primeiro passo típico de um atacante já dentro da rede: descobrir **quem existe** e **o que está exposto**.

## 2. Detecção
| Hora (UTC-3) | Fonte | Alerta / evento | SID |
|---|---|---|---|
| _hh:mm:ss_ | Suricata | LAB T1018 Varredura ICMP (ping sweep) | 1000007 |
| _hh:mm:ss_ | Suricata | LAB T1046 Possivel varredura de portas (muitos SYN do mesmo IP) | 1000001 |
| _hh:mm:ss_ | Suricata (ET Open) | _ET SCAN ... (anotar os que aparecerem)_ | _sid_ |

**Como as regras locais funcionam:**
- `1000007`: 10 ou mais *echo requests* do mesmo IP em 10 segundos.
- `1000001`: 20 ou mais pacotes SYN do mesmo IP em 10 segundos, em qualquer porta.

<!-- PRINT: EveBox filtrado pelo IP do Kali, mostrando os alertas de varredura -->
![Alertas de reconhecimento](../docs/img/caso-01-alertas.png)

## 3. Investigação
- **Origem:** _IP do Kali_. Não é servidor nem estação conhecida do lab.
- **Volume:** _N_ alertas em _X_ segundos. Um ser humano não abre centenas de conexões por segundo: é ferramenta automatizada.
- **Alcance:** _quantas portas e hosts foram tocados (ver flows no EveBox)_.
- **Houve conexão completa?** Uma varredura SYN não completa o *handshake*. Confira os flows: _sim/não_.
- **Logs do alvo:** _o Metasploitable registrou algo? (normalmente quase nada, por isso a visão de rede é essencial)_

## 4. Linha do tempo
| Hora | Evento |
|---|---|
| _hh:mm_ | Início da descoberta ICMP |
| _hh:mm_ | Início da varredura de portas no alvo |
| _hh:mm_ | Fim da atividade |

## 5. Conclusão
_Verdadeiro positivo: atividade de reconhecimento a partir de host interno (exercício controlado do lab)._

## 6. Resposta e mitigação
- **Contenção:** isolar o host de origem e verificar se ele foi comprometido (no mundo real, um host interno varrendo a rede é sinal de que alguém já está dentro).
- **Correção:** segmentar a rede (estações não deveriam alcançar todas as portas de servidores) e reduzir os serviços expostos no alvo.
- **Detecção:** criar exceção para scanners autorizados (ex.: o scanner de vulnerabilidades da empresa), para não gerar ruído.

## 7. Lições aprendidas
_preencher depois de rodar o exercício_
