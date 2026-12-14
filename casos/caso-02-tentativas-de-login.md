# Caso 02 — Tentativas de login repetidas (rede + log do host)

| Campo | Valor |
|---|---|
| Data | _preencher_ |
| Analista | João Guilherme |
| Severidade | Média (Alta se houver login com sucesso) |
| Status | _preencher_ |
| MITRE ATT&CK | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) Brute Force: Password Guessing |
| Origem | _IP do Kali_ |
| Alvo | _IP do Metasploitable_ (SSH 22/tcp ou Telnet 23/tcp) |

## 1. Resumo
O mesmo IP abriu várias conexões de autenticação no alvo em menos de um minuto, com usuário inexistente e senha errada. O caso mostra **correlação**: o Suricata vê o padrão na rede e o log do Metasploitable confirma as falhas de login.

## 2. Detecção
| Hora (UTC-3) | Fonte | Alerta / evento | SID |
|---|---|---|---|
| _hh:mm:ss_ | Suricata | LAB T1110.001 Muitas conexoes SSH do mesmo IP | 1000002 |
| _hh:mm:ss_ | syslog (alvo) | _ex.: sshd: Invalid user usuario.teste from <IP_KALI>_ | — |
| _hh:mm:ss_ | syslog (alvo) | _ex.: Failed password for invalid user ..._ | — |

**Regra `1000002`:** 5 ou mais novas conexões (SYN) para a porta 22 vindas do mesmo IP em 60 segundos.

Comando usado no SOC para os logs do host:
```bash
sudo grep -i -E "invalid|fail" /var/log/remote/<IP_META>/*.log
```

<!-- PRINT 1: alerta no EveBox -->
<!-- PRINT 2: terminal do SOC com as linhas de falha de login do alvo -->
![Rede + host](../docs/img/caso-02-correlacao.png)

## 3. Investigação
- **Usuários tentados:** _listar (no log do host)_. Usuário inexistente sugere tentativa às cegas, e não alguém que errou a própria senha.
- **Quantidade e intervalo:** _N tentativas em X segundos_.
- **Houve sucesso?** Procure `Accepted password` ou uma sessão aberta para o mesmo IP: _sim/não_. **Essa é a pergunta mais importante do caso.**
- **Outras origens fazendo o mesmo?** _sim/não_

## 4. Linha do tempo
| Hora | Evento |
|---|---|
| _hh:mm_ | Primeira conexão |
| _hh:mm_ | Alerta de rede disparado (5ª conexão) |
| _hh:mm_ | Última tentativa |

## 5. Conclusão
_Verdadeiro positivo: tentativas de senha sem sucesso (exercício controlado)._

## 6. Resposta e mitigação
- **Contenção:** bloquear temporariamente a origem (ex.: fail2ban ou regra no firewall).
- **Correção:** desabilitar login por senha no SSH (usar chave), bloquear o acesso direto do root e limitar o SSH a uma rede de gerência.
- **Detecção:** alertar com severidade **alta** quando houver falhas seguidas de **sucesso** a partir do mesmo IP.

## 7. Lições aprendidas
_preencher. Ex.: só a rede mostraria "muitas conexões", mas não diria se o login funcionou. O log do host fecha a história._
