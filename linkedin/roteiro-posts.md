# Série de posts no LinkedIn — soc-homelab

**Ritmo:** um post a cada 3 ou 4 dias (terça a quinta de manhã costuma ter mais alcance).
**Formato:** imagem ou carrossel (PDF com 4 a 6 telas). Vídeo curto (15–40 s) no post 1 e no 4.
**Regra de ouro:** todo número entre `[colchetes]` sai do SEU lab. Não publique número inventado: alguém vai perguntar.
**Sempre** deixe claro que é um **lab isolado**. Isso conta a favor.

---

## Post 1 — O anúncio (arquitetura)

**Imagem:** `docs/img/arquitetura.png` + print do EveBox com alertas.

> Montei um SOC num PC de 8 GB de RAM. 🛡️
>
> Todo mundo posta "invadi a máquina vulnerável". Eu quis ver o outro lado: **o que o time de segurança enxerga** quando isso acontece.
>
> O lab (tudo isolado numa rede interna do VirtualBox):
> 🐉 Kali → gera a atividade suspeita
> 🎯 Metasploitable 2 → o alvo
> 👀 SOC com Suricata (IDS) + EveBox (painel de alertas) + rsyslog
>
> O Wazuh pede 8 GB só pra ele, então adaptei a arquitetura ao hardware que eu tinha. Empresa pequena vive exatamente isso.
>
> Nos próximos posts: cada ataque, o alerta que ele gerou e como eu investiguei.
>
> Repo com scripts, regras e testes automatizados: [link]
>
> #SOC #CyberSecurity #BlueTeam #Suricata #HomeLab

---

## Post 2 — Caso 01: reconhecimento

**Imagem:** EveBox com os alertas de varredura do mesmo IP.

> Antes de atacar, todo atacante faz a mesma pergunta: **o que tem nessa rede?**
>
> Rodei uma varredura a partir do Kali e o SOC registrou [N] alertas em [X] segundos.
>
> O que me chamou atenção:
> 🔹 Um humano não abre [N] conexões por segundo: o padrão de volume denuncia a ferramenta.
> 🔹 O alvo quase não registrou nada nos próprios logs. Sem visão de rede, essa varredura seria invisível.
>
> Na vida real, um host **interno** varrendo a rede é sinal de que alguém já entrou.
>
> MITRE ATT&CK: T1046 / T1018
> Caso completo: [link do caso-01]

---

## Post 3 — Caso 02: correlação (o meu favorito)

**Carrossel:** (1) alerta de rede → (2) log de falha de login do alvo → (3) a pergunta "funcionou?"

> O alerta disparou: "muitas conexões SSH do mesmo IP".
>
> Primeira pergunta de um analista: **funcionou?**
>
> O IDS vê a rede, mas não sabe se o login deu certo. Por isso configurei o alvo pra mandar os logs pro SOC.
>
> Juntando as duas visões:
> ✅ [N] tentativas com usuário inexistente
> ✅ nenhum "Accepted password"
> → tentativa sem sucesso. Severidade média, não alta.
>
> Rede diz **o que** aconteceu. Log do host diz **se deu certo**. Isso é correlação, e é metade do trabalho num SOC.
>
> MITRE: T1110.001

---

## Post 4 — Caso 03: senha em texto claro (o que mais chama atenção)

**Imagem/vídeo:** print do payload no EveBox com a senha visível.

> Essa é a senha que acabou de passar pela rede. 👇
>
> Não precisei quebrar nada. Fiz um login normal via FTP no alvo do meu lab e o IDS capturou usuário e senha **em texto puro**.
>
> FTP e Telnet não têm criptografia. Qualquer um escutando a rede lê tudo.
>
> E ainda tinha:
> ⚠️ login FTP anônimo aceito
> ⚠️ conta padrão de fábrica ativa
>
> Ainda é comum encontrar isso em impressora, câmera IP e sistema legado.
>
> Correção: SSH/SFTP, desativar FTP anônimo e trocar senha padrão. Simples assim.
>
> (Credencial pública do Metasploitable, lab isolado 😉)
>
> MITRE: T1040 / T1078.001

---

## Post 5 — Caso 04 + relatório de incidente

**Carrossel:** volume de alertas → agrupamento → capa do relatório de incidente.

> [N] alertas em [X] minutos. Quantos incidentes?
>
> **Um.**
>
> Rodei um scanner de vulnerabilidades web contra o alvo e o SOC "explodiu". Mas todos vinham do mesmo IP, na mesma janela de tempo e com o mesmo User-Agent.
>
> Triagem não é ler alerta por alerta: é **agrupar** e achar a história.
>
> Fechei a série escrevendo um relatório de incidente no formato que empresas usam: sumário executivo, linha do tempo, IOCs, MITRE e recomendações.
>
> MITRE: T1595.002

---

## Post 6 — O que aprendi

> O que aprendi montando um SOC caseiro:
>
> 1️⃣ Detecção sem contexto é ruído. O alerta sozinho não diz se o ataque funcionou.
> 2️⃣ Regra boa também precisa provar que **não** dispara à toa. Meu repo testa as duas coisas automaticamente a cada commit.
> 3️⃣ Equipamento legado não roda agente moderno → syslog salva.
> 4️⃣ Hardware limitado obriga a escolher bem a ferramenta.
> 5️⃣ Documentar é metade do trabalho.
>
> Próximo passo: [v2 com Wazuh / mais casos / o que você decidir].
>
> Repo completo: [link]
> Se você trabalha com SOC, qual seria o próximo caso que você colocaria aqui? 👇

---

## Dicas de produção

- **Prints:** zoom de 125% no navegador, tema escuro, recorte só o que importa. Esconda o que não for do lab.
- **Vídeo:** grave com a Xbox Game Bar (`Win + Alt + R`): Kali de um lado e EveBox do outro, alerta aparecendo em tempo real.
- **Carrossel:** monte no Canva em 1080×1350 e exporte como PDF (o LinkedIn mostra como slides).
- **Link do repo:** coloque no primeiro comentário. Posts com link no corpo costumam ter menos alcance.
- **Responda todo comentário** nas primeiras 2 horas.
