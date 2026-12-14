# 3. Enviando os logs do Metasploitable para o SOC

O Suricata vê a **rede**. Para ver o que acontece **dentro** do alvo (logins com falha, sessões abertas), o Metasploitable manda os logs dele por syslog para o SOC. Juntar as duas visões é o que um analista faz no dia a dia: **correlação**.

> O Metasploitable 2 é baseado no Ubuntu 8.04 (de 2008): não roda agente moderno de SIEM. Syslog é o caminho, e é exatamente o que se faz com equipamento legado em empresa de verdade.

## 3.1 No Metasploitable

Login padrão do lab: `msfadmin` / `msfadmin` (credencial pública, documentada pelo próprio projeto).

```bash
ifconfig eth0                         # anote o IP do Metasploitable
sudo nano /etc/syslog.conf
```

Adicione **no final** do arquivo (entre `*.*` e o `@` use **TAB**, não espaço):

```
*.*	@192.168.56.10
```

Salve (`Ctrl+O`, Enter, `Ctrl+X`) e reinicie o serviço:

```bash
sudo /etc/init.d/sysklogd restart
logger "teste do soc-homelab"
```

## 3.2 No SOC

```bash
sudo ls /var/log/remote/
sudo tail -f /var/log/remote/todos.log
```

Deve aparecer uma pasta com o IP do Metasploitable e a linha `teste do soc-homelab`.

Os arquivos ficam separados por programa: `sshd.log`, `login.log`, `vsftpd.log` etc. O `todos.log` junta tudo com o IP de origem, que é ótimo para montar a linha do tempo de um caso.

## Problemas comuns

| Sintoma | Solução |
|---|---|
| Nada chega no SOC | No Metasploitable: `ping 192.168.56.10`. No SOC: `sudo ufw status` deve mostrar `514/udp ALLOW 192.168.56.0/24` |
| Chega no SOC mas não aparece pasta | `sudo journalctl -u rsyslog -n 30` |
| Linha no syslog.conf ignorada | Use TAB entre `*.*` e `@192.168.56.10` |

Próximo: [4. Exercícios](04-exercicios.md)
