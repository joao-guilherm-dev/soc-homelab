# Caso 03 — Credenciais trafegando em texto claro (FTP e Telnet)

| Campo | Valor |
|---|---|
| Data | _preencher_ |
| Analista | João Guilherme |
| Severidade | Alta (exposição de credencial) |
| Status | _preencher_ |
| MITRE ATT&CK | [T1040](https://attack.mitre.org/techniques/T1040/) Network Sniffing · [T1078.001](https://attack.mitre.org/techniques/T1078/001/) Default Accounts |
| Origem | _IP do Kali_ |
| Alvo | _IP do Metasploitable_ (FTP 21/tcp, Telnet 23/tcp) |

## 1. Resumo
Logins via FTP e Telnet foram feitos no alvo. Esses protocolos **não usam criptografia**: qualquer um que escute a rede lê usuário e senha. O SOC capturou a senha no próprio alerta. Também houve login FTP **anônimo**, aceito pelo servidor.

> A credencial que aparece nos prints (`msfadmin`) é a credencial padrão e pública do Metasploitable. Em um caso real, a senha seria mascarada no relatório.

## 2. Detecção
| Hora (UTC-3) | Fonte | Alerta / evento | SID |
|---|---|---|---|
| _hh:mm:ss_ | Suricata | LAB T1040 Senha FTP enviada em texto claro | 1000004 |
| _hh:mm:ss_ | Suricata | LAB T1078.001 Login FTP anonimo | 1000005 |
| _hh:mm:ss_ | Suricata | LAB T1040 Sessao Telnet (credenciais em texto claro) | 1000003 |
| _hh:mm:ss_ | syslog (alvo) | _ex.: vsftpd: ... OK LOGIN: Client "<IP_KALI>"_ | — |

<!-- PRINT (o do post!): detalhe do alerta no EveBox com o payload mostrando "PASS msfadmin" -->
![Senha visível no payload](../docs/img/caso-03-payload.png)

## 3. Investigação
- **Quais contas foram usadas?** _msfadmin, anonymous_
- **O login teve sucesso?** _confirmar no log do host_
- **Conta padrão de fábrica em uso?** _sim: msfadmin é default_ → risco de **T1078.001**
- **Outros hosts usando FTP/Telnet na rede?** _filtrar no EveBox por dest_port 21 e 23_

## 4. Linha do tempo
| Hora | Evento |
|---|---|
| _hh:mm_ | Login FTP com msfadmin |
| _hh:mm_ | Login FTP anônimo |
| _hh:mm_ | Sessão Telnet |

## 5. Conclusão
_Verdadeiro positivo de violação de política: uso de protocolo inseguro com credencial padrão._

## 6. Resposta e mitigação
- **Imediato:** trocar a senha das contas expostas (ela deve ser considerada vazada).
- **Correção:** desativar Telnet e FTP, usar SSH/SFTP, desativar o login anônimo e eliminar credenciais padrão.
- **Detecção:** qualquer uso de Telnet/FTP passa a ser alerta de política, mesmo sem ataque.

## 7. Lições aprendidas
_preencher. Ex.: o atacante não precisa "hackear" nada quando a senha passa pela rede em texto puro._
