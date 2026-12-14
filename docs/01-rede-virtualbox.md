# 1. Rede do lab no VirtualBox

Objetivo: as três VMs conversam numa rede **Host-Only** isolada, e a VM SOC enxerga **todo** o tráfego entre o Kali e o Metasploitable.

```
             ┌──────────── Rede Host-Only 192.168.56.0/24 (isolada) ────────────┐
             │                                                                  │
   ┌─────────┴────────┐        ┌───────────────────┐        ┌───────────────────┴┐
   │ Kali             │ ─────▶ │ Metasploitable 2  │        │ SOC (Ubuntu Server) │
   │ 192.168.56.1xx   │        │ 192.168.56.1xx    │ ─log─▶ │ 192.168.56.10       │
   │ origem           │        │ alvo              │        │ Suricata + EveBox   │
   └──────────────────┘        └───────────────────┘        │ modo promíscuo 👀   │
                                                            └─────────────────────┘
```

## 1.1 Confira a rede Host-Only

No VirtualBox: **Arquivo → Ferramentas → Gerenciador de Rede → aba "Redes Host-Only"**.

- Deve existir uma rede (no Windows aparece como *VirtualBox Host-Only Ethernet Adapter*) com IP **192.168.56.1/24**.
- O **servidor DHCP** pode ficar ligado: o Kali e o Metasploitable recebem IP automático (geralmente a partir de .101). O SOC usa IP fixo **.10**, fora dessa faixa.

> Se a sua rede usa outra faixa, ajuste `LAB_NET` ao rodar o setup (`sudo LAB_NET=10.0.5.0/24 ./scripts/setup-soc.sh`).

## 1.2 Kali e Metasploitable

Você provavelmente já fez isso: **Configurações → Rede → Adaptador 1 → "Placa de rede exclusiva de hospedeiro (Host-Only)"** nas duas VMs.

> ⚠️ O Metasploitable 2 é vulnerável de propósito. **Ele nunca deve ter placa em NAT ou em modo Bridge.** Só Host-Only.

## 1.3 VM SOC: duas placas

| Adaptador | Conectado a | Para quê |
|---|---|---|
| 1 | **NAT** | Internet para instalar os pacotes e baixar as regras |
| 2 | **Placa de rede exclusiva de hospedeiro** | Rede do lab |

No **Adaptador 2**, abra **Avançado** e configure:

- **Modo Promíscuo: Permitir Tudo** ← sem isso o SOC só vê o tráfego endereçado a ele mesmo e não detecta nada entre o Kali e o Metasploitable.

## 1.4 Orçamento de RAM (PC com 8 GB)

| VM | RAM | CPUs |
|---|---|---|
| SOC | 2048 MB | 2 |
| Kali | 2048 MB | 2 |
| Metasploitable 2 | 512 MB | 1 |
| **Total nas VMs** | **~4,5 GB** | |

Sobram ~3,5 GB para o Windows. Feche o navegador pesado e outros programas enquanto o lab estiver ligado.

Próximo: [2. VM SOC](02-vm-soc.md)
