# Caso NN — <título curto>

| Campo | Valor |
|---|---|
| Data | AAAA-MM-DD |
| Analista | João Guilherme |
| Severidade | Baixa / Média / Alta |
| Status | Em análise / Encerrado |
| MITRE ATT&CK | Txxxx — nome da técnica |
| Origem | IP do Kali |
| Alvo | IP do Metasploitable |

## 1. Resumo
Duas ou três frases: o que aconteceu, como foi detectado e a conclusão.

## 2. Detecção
| Hora (UTC-3) | Fonte | Alerta / evento | SID |
|---|---|---|---|
| hh:mm:ss | Suricata | ... | 1000xxx |
| hh:mm:ss | syslog (alvo) | ... | — |

<!-- PRINT: lista de alertas no EveBox filtrada pelo IP de origem -->
![Alertas no EveBox](../docs/img/caso-NN-alertas.png)

## 3. Investigação
Perguntas que o analista responde:
- Quem é a origem? É um ativo conhecido?
- Quais alvos e portas foram tocados?
- Foi só tentativa ou houve sucesso? (o que o log do host mostra?)
- Existe atividade da mesma origem antes ou depois?

<!-- PRINT: detalhe do alerta / payload -->

## 4. Linha do tempo
| Hora | Evento |
|---|---|
| hh:mm | ... |

## 5. Conclusão
Verdadeiro positivo / falso positivo, e por quê.

## 6. Resposta e mitigação
- Contenção imediata:
- Correção definitiva:
- Melhoria de detecção:

## 7. Lições aprendidas
O que eu faria diferente, o que a regra não pegou, o que surpreendeu.
