# 2. VM SOC (Ubuntu Server + Suricata + EveBox)

## 2.1 Criar a VM

1. Baixe o **Ubuntu Server 24.04 LTS** (ISO "live server") em ubuntu.com/download/server.
2. No VirtualBox: **Novo** → nome `SOC` → ISO do Ubuntu → marque **"Pular instalação desassistida"**.
3. Recursos: **2048 MB de RAM, 2 CPUs, disco de 25 GB**.
4. Rede: as duas placas da seção [1.3](01-rede-virtualbox.md#13-vm-soc-duas-placas) (NAT + Host-Only com "Permitir Tudo").

## 2.2 Instalar o Ubuntu Server

- Idioma e teclado: como preferir (teclado **Portuguese (Brazil)** se for ABNT2).
- Tipo: **Ubuntu Server (minimized)** economiza RAM e disco.
- Rede: deixe a placa NAT em DHCP. A outra a gente configura depois.
- Marque **Install OpenSSH server**. Assim você acessa o SOC pelo terminal do Windows e consegue copiar e colar comandos.
- Não marque nenhum "snap" extra.

Depois do reboot, faça login e atualize:

```bash
sudo apt update && sudo apt upgrade -y
```

## 2.3 IP fixo na rede do lab

Veja os nomes das placas:

```bash
ip a
```

Normalmente `enp0s3` é a placa NAT (tem IP 10.0.2.x) e `enp0s8` é a Host-Only (sem IP). Crie o arquivo de rede:

```bash
sudo nano /etc/netplan/50-lab.yaml
```

Cole o conteúdo de [`config/netplan/50-lab.yaml`](../config/netplan/50-lab.yaml), ajustando os nomes das placas se forem diferentes. Depois:

```bash
sudo chmod 600 /etc/netplan/50-lab.yaml
sudo netplan apply
ip a show enp0s8        # deve mostrar 192.168.56.10/24
```

Do Windows, teste: `ping 192.168.56.10`. Se responder, você já pode usar `ssh seu_usuario@192.168.56.10` no terminal do Windows.

## 2.4 Rodar o setup

```bash
sudo apt install -y git
git clone https://github.com/joao-guilherm-dev/soc-homelab.git
cd soc-homelab
sudo ./scripts/setup-soc.sh
```

O script leva uns 5 a 10 minutos e, no final, mostra:

- a **senha inicial do EveBox** (usuário `admin`). **Anote!**
- o endereço do painel: **https://192.168.56.10:5636**

> Se a senha não aparecer: `sudo journalctl -u evebox | grep -i -A2 password`
> Ou defina outra: `sudo evebox config users passwd admin`

## 2.5 Abrir o painel

No navegador do **Windows**, acesse `https://192.168.56.10:5636`. O aviso de "conexão não segura" é esperado, porque o certificado é autoassinado. Clique em **Avançado → Continuar**.

## 2.6 Conferir se está tudo de pé

```bash
sudo ./scripts/check-soc.sh
```

Teste rápido de detecção, rodando **do Kali**:

```bash
ping -c 15 -i 0.2 192.168.56.10
```

Em alguns segundos deve aparecer no EveBox o alerta **"LAB T1018 Varredura ICMP (ping sweep)"**. Se apareceu, o SOC está enxergando a rede. 🎉

## Problemas comuns

| Sintoma | Causa provável | Solução |
|---|---|---|
| Nenhum alerta entre Kali e Metasploitable | Modo promíscuo desligado | VirtualBox → SOC → Rede → Adaptador 2 → Avançado → **Permitir Tudo** (com a VM desligada) |
| `setup-soc.sh` diz que não achou interface | IP fixo não aplicado | Refaça a seção 2.3 ou rode `sudo ./scripts/setup-soc.sh enp0s8` |
| EveBox não abre no navegador | Firewall ou serviço parado | `sudo ./scripts/check-soc.sh`; confira se está usando **https** |
| VM SOC lenta / Suricata reiniciando | Pouca RAM | Feche outros programas no Windows ou reduza as regras ET (`sudo suricata-update --help`) |

Próximo: [3. Logs do Metasploitable](03-metasploitable-logs.md)
