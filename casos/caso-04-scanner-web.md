# Caso 04 — Scanner de vulnerabilidades web

| Campo | Valor |
|---|---|
| Data | _preencher_ |
| Analista | João Guilherme |
| Severidade | Média |
| Status | _preencher_ |
| MITRE ATT&CK | [T1595.002](https://attack.mitre.org/techniques/T1595/002/) Active Scanning: Vulnerability Scanning |
| Origem | _IP do Kali_ |
| Alvo | _IP do Metasploitable_ (HTTP 80/tcp) |

## 1. Resumo
Um único IP fez centenas de requisições HTTP ao servidor web do alvo em poucos minutos, procurando arquivos e falhas conhecidas. A ferramenta se identificou no User-Agent como **Nikto**. O caso mostra como lidar com **volume**: muitos alertas, um único incidente.

## 2. Detecção
| Hora (UTC-3) | Fonte | Alerta / evento | SID |
|---|---|---|---|
| _hh:mm:ss_ | Suricata | LAB T1595.002 Scanner de vulnerabilidades web (Nikto) | 1000006 |
| _hh:mm:ss_ | Suricata (ET Open) | _ET SCAN Nikto ... / ET WEB_SERVER ... (anotar)_ | _sid_ |

**Contagem:** _N alertas em X minutos_. A regra local `1000006` dispara **uma vez por minuto** por origem, de propósito, pra não afogar o analista.

<!-- PRINT: EveBox mostrando o volume de alertas de um único IP -->
![Volume de alertas](../docs/img/caso-04-volume.png)

## 3. Investigação
- **Agrupar:** os _N_ alertas vêm todos do mesmo IP, num intervalo curto → **um incidente**, não _N_.
- **Ferramenta:** o User-Agent diz Nikto. Atacante real costuma trocar o User-Agent; o padrão de volume continua igual.
- **Alguma requisição teve sucesso?** Olhe os códigos HTTP nos eventos `http` do EveBox: respostas 200 em caminhos sensíveis merecem atenção. _anotar_
- **Respostas do servidor revelam versões?** _anotar_

## 4. Linha do tempo
| Hora | Evento |
|---|---|
| _hh:mm_ | Primeira requisição do scanner |
| _hh:mm_ | Pico de alertas |
| _hh:mm_ | Fim (interrompido) |

## 5. Conclusão
_Verdadeiro positivo: varredura de vulnerabilidades web (exercício controlado)._

## 6. Resposta e mitigação
- **Contenção:** bloquear a origem no firewall ou no WAF.
- **Correção:** atualizar o servidor web, remover páginas de exemplo e de administração expostas e esconder versões nos cabeçalhos.
- **Detecção:** agrupar alertas por origem e janela de tempo (no EveBox: visão agregada por IP).

## 7. Lições aprendidas
_preencher. Ex.: triagem é sobre agrupar. 300 alertas podem ser um evento só._
