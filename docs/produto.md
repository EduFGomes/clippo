# Produto

> **Levantou os braços, o lance está salvo.**

O que o Clippo faz, por quê, e como cada tela se comporta. Como o app parece e soa está em [design.md](design.md); como ele é construído, em [arquitetura.md](arquitetura.md).

**Convenções**
- Documentação em português (PT-BR); código em inglês, com os nomes do [glossário](design.md#glossário).
- **Decisões em aberto** estão marcadas com 🟡. Não trate uma decisão em aberto como fechada: leve para o grupo e implemente de um jeito fácil de mudar.
- Este arquivo descreve **comportamento**. Cores, fontes e tamanhos ficam só no [design.md](design.md).

---

## 1. Visão

### Em uma frase

O Clippo é um app Android que grava continuamente os últimos 30 segundos de uma partida amadora e, quando um jogador faz o gesto **\ o /** para a câmera, salva esse trecho como um *highlight* visível para todos que jogaram juntos.

### O problema

Em peladas, futebol society e jogos casuais, os melhores lances acontecem e ninguém grava. Quando alguém pega o celular, o momento já passou. Gravar a partida inteira gera horas de vídeo que ninguém assiste nem edita.

### A proposta

1. O jogador apoia o próprio celular em algum ponto da quadra, onde quiser — sem tripé ou posição fixa.
2. Inicia uma **sessão**. O app passa a manter na memória, o tempo todo, só os últimos 30 segundos de vídeo.
3. Aconteceu um lance bom? Qualquer jogador olha para o celular e levanta os dois braços abertos em diagonal: **\ o /**.
4. O app reconhece o gesto e salva os 30 segundos anteriores como um **highlight**. Ninguém precisa tocar no celular.
5. Ao fim do jogo, todos os participantes da sessão encontram os highlights no app.

O valor está em **não precisar fazer nada** durante o jogo além do gesto — e em ter só os melhores momentos, não a partida inteira.

### O gesto

- Os **dois braços levantados**, abertos para fora e para cima, em diagonal — como um "Y" ou uma comemoração.
- Braços **não cruzados**. A opção em "X" foi descartada porque, com os braços se sobrepondo, a detecção de pose confunde os lados esquerdo e direito.
- O jogador faz o gesto **de propósito, olhando para a câmera**, o que ajuda a evitar disparos acidentais em comemorações espontâneas.
- A detecção acontece **no próprio celular**, em tempo real, usando um modelo de pose pronto (pontos do corpo) e uma regra geométrica sobre esses pontos — sem treinar um modelo do zero.

### Público

Jogadores amadores que organizam partidas casuais com amigos, em grupo. Não são atletas profissionais nem editores de vídeo; querem algo que funcione sozinho e renda um vídeo para mandar no grupo.

### Personalidade do produto

Escuro, esportivo e vibrante — na linha de Strava e Nike. Referências de experiência: Strava, GymRats, Instagram, YouTube, X. O app precisa reagir com a mesma energia da jogada que acabou de acontecer. Como isso vira visual e texto: [design.md](design.md).

### Escopo do MVP

| Entra | Fica de fora |
|---|---|
| App Android com as telas descritas em [Telas](#4-telas) | Versão iOS *(objetivo de longo prazo; fora do MVP, grupo em 12/11/2026)* |
| Detecção do gesto no aparelho | Edição de vídeo dentro do app |
| Buffer e salvamento automático do highlight (15 a 60 s, com som) | Transmissão ao vivo |
| Sessões compartilhadas entre participantes | Publicação aberta na Play Store (só teste interno) |
| Amigos e perfil | Monetização |
| Documentação e demo ao vivo | |

### Critérios de aceite

O projeto está pronto quando:

- O gesto é reconhecido em **≥ 90 % das tentativas a até 8 m** da câmera (como medir: [`app/lib/core/gesture/README.md`](../app/lib/core/gesture/README.md#roteiro-de-medição-critério-de-aceite--90--a-até-8-m)).
- O highlight é salvo em **até 3 s** depois do gesto.
- O highlight fica **visível para todos os participantes** da sessão.
- A **demo ao vivo** roda do começo ao fim sem falha.

### Premissas e restrições

- Modelo de pose pré-treinado, sem treino de modelo próprio.
- 5 pessoas, cerca de 6 h por semana cada.
- Período: 27/08 a 25/11/2026 (nova data de entrega, grupo em 12/11/2026).
- Só Android no MVP.
- Critério de desempate em qualquer decisão: **o que deixa a demo ao vivo mais convincente** para quem não é técnico.

---

## 2. Conceitos e funcionalidades

Esta seção descreve **o comportamento esperado** do app. Ela não prescreve tecnologia (isso está em [arquitetura.md](arquitetura.md)): quem implementa decide como armazenar, sincronizar e estruturar o código, desde que as regras abaixo sejam respeitadas.

### 2.1 Conceitos

O modelo é **por sessão**: cada jogo é uma sessão, e quem participou dela vê os highlights dela. Não existe "time" ou "grupo fixo".

| Conceito | O que é | Nome no código |
|---|---|---|
| **Usuário** | Pessoa com conta no app. Tem nome, nome de usuário (@), foto e preferências. | `User` |
| **Amigo** | Outro usuário com quem existe uma amizade. É de quem se escolhe os participantes de uma sessão. | `Friend` / `Friendship` |
| **Sessão** | Um jogo gravado. Tem nome, data/hora de início, duração, local, quem gravou e a lista de participantes. Funciona como a "pasta compartilhada". | `Session` |
| **Participante** | Usuário incluído numa sessão. Todo participante vê todos os highlights da sessão. | `Participant` |
| **Highlight** | Trecho de vídeo com som (15, 30, 45 ou 60 s; padrão 30) salvo pelo gesto. Pertence a exatamente uma sessão. Tem vídeo, miniatura, momento em que foi salvo (dentro da sessão) e um título curto, que nasce com um nome padrão (ex.: "Lance 3", pela ordem na sessão) e o dono da sessão pode renomear (R12). | `Highlight` |
| **Gesto** | O movimento **\ o /** que dispara o salvamento. | `Gesture` / `Trigger` |
| **Buffer** | Os últimos segundos de vídeo e som mantidos em memória enquanto a sessão grava (o suficiente para o highlight mais longo). Não é salvo sozinho. | `Buffer` |

```
Usuário ──< Amizade >── Usuário
Usuário ──< Participante >── Sessão ──< Highlight
   (quem gravou também é participante)
```

- Um usuário participa de várias sessões; uma sessão tem vários participantes.
- Uma sessão tem zero ou mais highlights; um highlight pertence a uma única sessão.

### 2.2 Conta e entrada
- Criar conta e entrar, com e-mail e senha ou com **"Continuar com Google"** (desde 23/12/2026).
- Completar o perfil (nome, @usuário, data de nascimento) depois de criar a conta.
- Na primeira vez: pedir permissão de câmera (e de localização, para sugerir o local da sessão) e explicar o gesto **\ o /** de forma visual.
- Sair da conta a partir do Perfil.

### 2.3 Gravar uma sessão
1. **Preparar** — o usuário vê a câmera em tela cheia para posicionar o celular e, opcionalmente, escolhe com quais amigos está jogando ("gravar sozinho" ou "gravar com [amigo]").
2. **Gravar** — ao tocar em iniciar, a tela fica **preta pura** (economia de bateria em telas OLED), com apenas um ponto pulsando indicando que a detecção está ativa. A câmera continua gravando e mantendo o buffer. Um toque na tela mostra por alguns segundos as opções **"Encerrar sessão"** e **"Cancelar gravação"**.
3. **Gesto detectado** — o app salva os últimos segundos (a duração escolhida) como highlight, avisa quem está longe com um bip e um flash da lanterna (e vibração opcional, desligada por padrão), e mostra **"Highlight salvo"** por ~2,6 s. Depois volta sozinho ao estado de gravação, sem exigir toque.
4. **Encerrar** — o usuário encerra a sessão e confirma os dados: nome, data e horário de início–fim (preenchidos automaticamente, editáveis), local (sugerido pela localização, editável) e participantes (pode adicionar mais). **"Salvar sessão"** volta à Início com a sessão nova no topo; **"Descartar"** abandona a sessão.

### 2.4 Ver sessões e highlights
- **Início** lista todas as sessões das quais o usuário participa, da mais recente para a mais antiga.
- **"Ver highlights"** abre a sessão, que mostra seus highlights em ordem cronológica, em lista vertical.
- Tocar num highlight reproduz o vídeo.

### 2.5 Amigos
- Lista de amigos com busca.
- Convidar amigos.
- Menu de ações por amigo (⋮): **Ver perfil** e **Remover** (só esses dois por agora, grupo em 12/11/2026).
- A lista de amigos alimenta o seletor "gravar com" da tela de gravação.

### 2.6 Perfil
- Foto, nome, estatísticas rápidas: nº de sessões, nº de highlights, nº de amigos.
- Editar nome e nome de usuário. **Foto do perfil**: adicionar, trocar (galeria ou câmera) e remover, desde 12/11/2026. Notificações ficam para o futuro e não aparecem na tela.
- Sair da conta (com confirmação).
- Excluir a conta (LGPD): some o perfil, as amizades e as sessões que a pessoa gravou; das sessões dos outros, ela sai.
- **Favoritos** (R18–R22): os lances que a pessoa favoritou, em lista de cards. O perfil de um amigo (aberto em Amigos ou na Sessão) mostra os favoritos dele.

---

## 3. Regras de negócio

Regras marcadas com 🟡 são **propostas ainda não confirmadas pelo grupo** — implemente de forma que seja fácil mudar.

### Gravação e gesto
| # | Regra |
|---|---|
| R1 | O highlight contém os segundos **anteriores** ao momento do gesto, na duração que o usuário escolheu: **15, 30, 45 ou 60 s** (padrão 30). Vale mesmo que o trecho se sobreponha a um highlight anterior: cada um leva a sua duração inteira. 🟡 Onde o usuário escolhe (Preparar ou Perfil) ainda não foi desenhado. |
| R2 | O highlight deve estar salvo em **até 3 s** após o gesto (critério de aceite). |
| R3 | O gesto é válido só com **os dois braços** levantados em diagonal para fora, acima dos ombros, sem cruzar. Um braço só não dispara. |
| R4 | Depois de um disparo, novos gestos são ignorados por **5 s** para não salvar o mesmo lance duas vezes. |
| R5 | Se a sessão tem menos gravação que a duração escolhida quando o gesto acontece, salva o que houver. |
| R6 | O buffer em si (imagem e som) **nunca** é enviado ou guardado — só o que o gesto salvar. |
| R17 | O highlight grava **com som** se o microfone estiver liberado. O microfone é opcional: negado, o highlight sai só com imagem e o app avisa uma vez. |
| R7 | Durante a gravação, a tela não mostra a imagem da câmera (só o ponto pulsante), e o aparelho não deve apagar a tela nem bloquear sozinho. |
| R8 | A detecção acontece no aparelho; não depende de internet. |

### Sessões e visibilidade
| # | Regra |
|---|---|
| R9 | Quem inicia a gravação é o **dono** da sessão e também é participante. |
| R10 | Os participantes são escolhidos **entre os amigos** do dono. |
| R11 | **Todo participante vê todos os highlights** da sessão. Quem não é participante não vê nada da sessão. A única exceção é o lance que um participante **favoritou** (R18): os amigos dele veem só esse lance, no perfil dele, sem a sessão. |
| R12 | Só o dono edita nome/local/data e horário da sessão, renomeia os lances, adiciona ou remove participantes depois da gravação e exclui a sessão (para todos, com os lances e os vídeos). |
| R13 | Um highlight salvo **nunca pode se perder** por falta de internet na quadra: ele fica guardado na pasta interna do app. Ao **"Salvar sessão"**, se houver internet, os vídeos sobem para o banco (a interface mostra que está "enviando") e, quando o envio termina, saem da pasta do app para poupar espaço. Sem internet, os vídeos continuam no app, o usuário pode baixá-los para a galeria, e o app tenta enviar de novo sozinho quando a internet voltar (mesmo com o app fechado). Um vídeo só sai do aparelho depois que o envio for confirmado e o highlight estiver marcado como enviado no banco. |
| R14 | A sessão pode ser abandonada de duas formas: **"Cancelar gravação"** (durante) e **"Descartar"** (na confirmação). As duas **perguntam antes** e, confirmadas, jogam fora todos os highlights da sessão. **Não existe sessão padrão** (grupo, 12/11/2026). Sessão sem nenhum highlight pode ser salva. |

### Favoritos (aprovado em 16/11/2026)
| # | Regra |
|---|---|
| R18 | **Qualquer participante favorita** um lance que já subiu, pelo Player. O lance favoritado aparece no **perfil** de quem favoritou, como uma publicação. |
| R19 | Só os **amigos** de quem favoritou (e a própria pessoa) veem o favorito. Eles **assistem, curtem e comentam**, mesmo sem ter participado da sessão. |
| R20 | O favorito mostra **o vídeo, o título do lance, a data e quem favoritou**. O nome da sessão, o local e os participantes **não** aparecem. |
| R21 | O favorito **some**, com as curtidas e os comentários, quando: quem favoritou desfavorita (o app pergunta antes se houver comentários); o dono apaga o lance ou a sessão; ou quem favoritou sai ou é tirado da sessão. Excluir a conta apaga os favoritos, as curtidas e os comentários da pessoa. |
| R22 | O comentário tem de 1 a 300 caracteres e até 6 linhas. O autor apaga o próprio comentário; quem favoritou apaga qualquer comentário do seu favorito. |

### Amigos
| # | Regra |
|---|---|
| R15 | Amizade é mútua: um convida, o outro aceita. |
| R16 | O contador "X sessões juntos" na lista de amigos conta as sessões em que os dois são participantes. |

### Fluxo principal (caminho feliz da demo)

```
Abrir app ─► Início ─► [Gravar] ─► Preparar (posiciona o celular, escolhe amigos)
          ─► Iniciar ─► Tela preta + ponto pulsante
          ─► jogador faz \ o / ─► "Highlight salvo" (2–3 s) ─► volta à tela preta
          ─► … (repete a cada lance)
          ─► toque na tela ─► Encerrar sessão ─► Confirme a sessão ─► Salvar sessão
          ─► Início (sessão nova no topo, aberta) ─► Ver highlights ─► toca um ─► assiste
          ─► outro participante abre o app e vê a mesma sessão no Início dele
```

Esse é o fluxo que precisa funcionar sem falha na apresentação. Qualquer feature nova não pode atrapalhá-lo.

---

## 4. Telas

Cada tela lista **objetivo, conteúdo, estados e navegação**. A aparência está no [design.md](design.md) e nos canvas do Claude linkados lá. As telas de onboarding já estão desenhadas (direção C); as demais ainda vão ser redesenhadas na C 🟡, e a descrição abaixo vale para o comportamento.

### Mapa de navegação

```
Boas-vindas ─► Como funciona ─► Criar conta ─► Complete seu perfil ─► Início
     └──────────────► Entrar ───────────────────────────────────────► Início

                 ┌──────────── navegação de nível superior ────────────┐
                 │  Início        Gravar          Amigos       Perfil  │
                 └────┬─────────────┬───────────────┬─────────────┬────┘
                      │             │               │             │
              "Ver highlights"   Gravação         (busca,       (editar
                      │          A → B ⇄ C → D    convidar)      campos)
                   Sessão           │
                      │          "Salvar sessão" → volta à Início
                   Player
```

- **Nível superior**: Início, Amigos, Perfil. A forma é a **roda** do protótipo v2 (botão no centro inferior; toque abre, arrastar e soltar escolhe) — decidida em 20/10/2026 e confirmada pelo grupo em 12/11/2026.
- **Gravar** é um destino da navegação, mas abre um fluxo **em tela cheia, sem navegação**.
- **Telas de detalhe** (Sessão, Confirme a sessão, Player) **não** mostram a navegação; têm voltar no topo.
- Ordem dos destinos: **Início · Gravar · Amigos · Perfil**.

### 4.1 Onboarding

O app abre aqui quando ninguém está logado. Quem está logado sem perfil cai direto em **Complete seu perfil**.

| Tela | Objetivo | Conteúdo | Navegação |
|---|---|---|---|
| **Boas-vindas** | Primeira impressão; ensinar o gesto antes de tudo | Nome Clippo, **\ o /** grande, "Levantou os braços, / o lance está salvo." | "Começar" → Como funciona · "Já tenho conta" → Entrar |
| **Como funciona** | O gesto em 3 passos | "Três passos. / Zero toques." e os passos: Apoie o celular · Jogue normalmente · Fez um lance bom? \ o / | Voltar → Boas-vindas · "Criar conta" → Criar conta · "Já tenho conta" → Entrar |
| **Criar conta** | Criar conta com e-mail e senha ou com o Google | E-mail, Senha (com medidor das exigências: 8+ caracteres, maiúscula, minúscula, número), Confirme a senha (✓ quando igual, "Não bate" quando diferente) | Voltar → Como funciona · "Criar conta" → Complete seu perfil · "Continuar com Google" → Complete seu perfil (ou Início, se já tem perfil) · "Já tem conta? Entrar" → Entrar |
| **Entrar** | Entrar com e-mail e senha ou com o Google | E-mail, Senha, "Esqueci a senha" | Voltar → Boas-vindas · "Entrar" → Início · "Continuar com Google" → Início (ou Complete seu perfil, se é novo) · "Esqueci a senha" → Esqueceu a senha · "Ainda não tem conta? Criar conta" → Criar conta |
| **Esqueceu a senha** | Pedir o código para criar outra senha | E-mail (vem preenchido com o que foi digitado em Entrar) | Voltar → Entrar · "Enviar código" → Código |
| **Código** | Provar que o e-mail é da pessoa | Para qual e-mail foi, 6 números (digitados ou colados; o último já confere), "Reenviar código" com contagem de 60 s | Voltar ou "E-mail errado? Corrigir" → Esqueceu a senha · código certo → Senha nova |
| **Senha nova** | Criar a senha nova e entrar | Senha nova (com o medidor de Criar conta), Confirme a senha | Voltar → Esqueceu a senha · "Salvar senha" → Início (ou Complete seu perfil) |
| **Complete seu perfil** | Dados públicos e data de nascimento | Nome (já vem preenchido para quem entrou com o Google, e dá para mudar), Nome de usuário (@), Data de nascimento (digitada, dd/mm/aaaa: as barras entram sozinhas) | "Continuar" → Início · "Sair" → Boas-vindas |

**Estados**
- **Validação:** nada é enviado sem passar pelas regras do app e, de novo, do servidor (e-mail no formato `nome@dominio.tld`; senha nova de 8 a 128 caracteres, com maiúscula, minúscula e número (quem tem conta antiga entra com a senha que tem); nome até 50; @usuário de 3 a 20 com `a–z A–Z 0–9 _ .`, sem espaço, em que `Rafa` e `rafa` são o mesmo nome; data de nascimento entre 1900 e hoje, com pelo menos **13 anos**). Os erros aparecem embaixo de cada campo e somem quando a pessoa corrige.
- **Criar conta:** o botão "Criar conta" fica desabilitado até a senha cumprir as quatro exigências e a confirmação ser igual. O e-mail é conferido ao tocar no botão.
- **Erros** (e-mail já usado, senha errada, sem internet…) aparecem em português abaixo dos campos, com o texto vindo do `AuthRepository`, e o campo do erro fica marcado. Em "E-mail ou senha incorretos.", os dois campos ficam marcados. No Complete seu perfil, o erro de um campo aparece logo abaixo dele.
- **Google:** fechar a escolha de conta volta para a tela, sem erro. Quem já tinha conta com senha no mesmo e-mail entra na mesma conta, mas a senha antiga deixa de valer; "Esqueci a senha" cria outra, e os dois jeitos passam a funcionar.
- **Carregando:** o botão tocado (o primário ou o do Google) mostra que está trabalhando e não aceita um segundo toque.

**Permissões** (grupo, 12/11/2026) — **câmera** (obrigatória) e **microfone** (opcional, para o som dos highlights) são pedidos **só ao entrar na Gravação**, cada um com o porquê em uma frase. **Localização** (opcional) só quando a pessoa toca em "Usar localização atual" no campo Local. Sem tela de permissões no onboarding.

### 4.2 Início

**Objetivo:** ver as sessões de que participei e entrar numa delas.

**Conteúdo**
- Topo: saudação curta ("Boa noite, Gustavo") e o título **"Suas sessões"**; à direita, o avatar do usuário. Ao lado do título, o atalho **"Gravar"** abre a Gravação com um toque (a roda continua: confirmada em 12/11/2026).
- Lista vertical de **cards de sessão em sanfona**, mais recente primeiro:
  - **Fechado:** nome · data · nº de highlights · botão de abrir.
  - **Aberto:** local, avatares dos participantes (até 5 + "+N"), duração, nº de participantes e o botão **"Ver highlights"**.
  - Só um card aberto por vez; o mais recente começa aberto.
- Navegação com **Início** ativo.

**Estados** 🟡
| Estado | O que mostrar |
|---|---|
| Carregando | Esqueletos no formato do card fechado. |
| Vazio | "Nenhuma sessão ainda", uma frase sobre o gesto e botão "Gravar primeira sessão". |
| Erro | Frase curta + "Tentar de novo". |
| Highlight enviando | No card, "enviando…" na linha de informações (ver R13). |
| Sessão ainda só no aparelho | Salva sem internet: aparece na lista assim mesmo, com "sobe quando conectar" (R13). |

**Navegação:** tocar no card alterna aberto/fechado; **"Ver highlights" → Sessão**.

### 4.3 Sessão

**Objetivo:** assistir aos highlights de um jogo.

**Conteúdo**
- **Cabeçalho de impacto** com "‹ Sessões" para voltar, nome da sessão, "data · duração", local, avatares e "10 participantes".
- Seção **"Highlights"** com "7 lances salvos" à direita.
- Lista de **highlights** em ordem cronológica: miniatura com play (um quadro do meio do próprio vídeo), título do lance ("Lance 3" ou o nome que o dono deu) e "00:12:40 · 30s".
- Para o **dono**, um lápis ao lado do título abre **"Editar lance"** (campo "Nome do lance", botão "Salvar nome" e **"Apagar lance"**, que pergunta antes e apaga para todos, com o vídeo). Lances que ainda não chegaram ao servidor não dão para renomear.
- **Sem** navegação de nível superior.

**Estados** 🟡
| Estado | O que mostrar |
|---|---|
| Carregando | Cabeçalho já preenchido; linhas em esqueleto. |
| Sem highlights | "Nenhum lance salvo nessa sessão" + lembrete do gesto. |
| Highlight enviando | Linha com miniatura local e "enviando…" no lugar da duração. |
| Sem miniatura | Lances antigos, miniatura que ainda não subiu ou erro ao carregar: desenho de quadra no lugar da imagem. |

**Navegação:** tocar num highlight → **Player**. 🟡 Menu do dono (editar nome/local, participantes) — a desenhar.

**Excluir sessão** (só o dono, no fim da tela): pergunta antes ("Excluir sessão?", com quantos lances somem), tira a sessão da fila de envio do aparelho, apaga no servidor e volta à Início. Sessão com outra juntada (D18): **decidido em 12/11/2026** que excluir a principal devolve a sessão de origem ao dono dela, com os lances dele (a fazer; hoje ainda é bloqueado com uma mensagem).

### 4.4 Player

Redesenhado em 16/11/2026 no padrão dos players de vídeo conhecidos e revisado com o Gabriel. Como a Gravação, ignora o tema claro/escuro (fundo preto, cores `capture*`).

**Vídeo:** ocupa a tela inteira sobre o preto, sem cortar (faixas pretas quando a proporção não bate). O Player fica **em pé**, como o resto do app; ele só deita na tela cheia.

**Controles por cima do vídeo**, com uma sombra em cima e embaixo para ficarem legíveis:
- **Topo:** ✕ fechar · nome da sessão e "1 de 6" · **baixar** e **compartilhar**, só com ícone, no mesmo estilo do ✕. Enquanto baixa, um anel em volta do ícone mostra o progresso.
- **Meio:** **voltar 5 s** · play/pause · **avançar 5 s**. Os botões de 5 s não passam do começo nem do fim e só aparecem com o vídeo carregado.
- **Embaixo:** título do lance, linha de tempo ("00:04:15 · 30s" ou "enviando…"), barra de progresso (tocar ou arrastar pula; o trecho já baixado aparece atrás). À direita do título, logo acima do fim da barra, fica uma coluna de botões com o mesmo espaço entre eles: curtir e comentários (no favorito aberto do perfil) e **tela cheia** (só com vídeo deitado; em pé, o vídeo já ocupa a tela).
- Com o vídeo tocando, os controles **somem sozinhos** depois de 3,2 s (`playerControls`). Tocar em qualquer ponto do vídeo mostra ou esconde. Pausado, carregando, com erro ou com leitor de tela ligado, ficam à vista.

**Gestos:**
- **Deslizar** para o lance anterior/próximo da mesma sessão (não há setas). O Player **não** passa sozinho para o próximo lance (grupo, 12/11/2026).
- **Segurar o terço direito** da tela toca em **2x** enquanto o dedo estiver lá, com o aviso "2x" no topo (como no Instagram). Soltou, volta a 1x.
- **Pinça** dá zoom de até 4x. Com zoom, arrastar move o vídeo em vez de trocar de lance. Trocar de lance volta ao normal.

**Tela cheia** (só para vídeo deitado, 17/11/2026): deita o celular e esconde as barras do Android. Deitado, os controles ficam na largura do vídeo (não na faixa preta), o play e os 5 s no meio da tela e os botões da direita lado a lado. O "Voltar" do Android sai da tela cheia antes de fechar o Player, e fechar o Player devolve o app para em pé.

**Rotação no app:** só a Gravação gira com o celular; o resto do app fica sempre em pé (`ClippoOrientation`, 16/11/2026).

Os controles e o título cobrem o vídeo enquanto estão à vista. Isso substitui a diretriz antiga de "título sem cobrir o vídeo", porque eles somem sozinhos.

### 4.5 Gravação — 4 estados

A gravação ignora o tema claro/escuro.

**Estado A — Preparar**
- Imagem da câmera em **tela cheia**. A barra de status fica escura.
- Topo: voltar e a dica **"Apoie o celular e enquadre o campo"**.
- Embaixo, rótulo **"Gravar com"** e uma fileira rolável de chips: **"Gravar sozinho"** (padrão) e **"Com Rafa"**, **"Com Bruno"**… (amigos). Na "Confirme a sessão" dá para acrescentar quem faltou, e depois de salva só o dono muda os participantes (R12).
- **Novo plano do grupo (12/11/2026, a fazer):** os chips saem. Um botão no topo, ao lado do de configurações da câmera e no mesmo estilo, abre a lista de amigos para escolher **com quem você está gravando** (cada um com o seu celular). Esse botão serve **só para juntar as sessões** (D18) desses amigos, **sem convite** entre eles. No fim da gravação continua um botão para adicionar mais participantes como **observadores**: eles veem os lances, mas não juntam sessões.
- **Botão de gravar** grande e a legenda "Iniciar detecção de gesto \ o /".
- Sem permissão de câmera: explicar por que é necessária + botão para permitir; se o Android não perguntar mais, **"Abrir configurações"** leva à tela do Clippo nas Configurações e, na volta, a câmera é conferida de novo.
- Sem microfone: o aviso **"Sem microfone · toque para permitir"** pede o microfone ou, negado de vez, abre as Configurações.
- Voltou da "Confirme a sessão" com lances salvos: o botão vira **"Continuar a sessão · N highlights"** e a gravação segue na mesma sessão (mesmo início; os lances novos no momento certo). Encerrar sem querer não perde nada.

**Estado B — Gravando (standby)**
- Tela **preta pura** (nunca cinza escuro: em telas OLED o pixel desliga e economiza bateria), **nenhum** elemento além de um **pequeno ponto pulsando** no centro (ciclo lento de 2,6 s). A barra de status também fica preta.
- Logo depois de ligar, a frase **"Detecção ligada. Toque na tela para encerrar."** aparece embaixo do ponto por alguns segundos e some sozinha, para quem grava pela primeira vez não achar que o app travou.
- **Um toque** na tela mostra, por **3,2 s**, dois botões embaixo: **"Encerrar sessão"** (→ Estado D) e **"Cancelar gravação"** (→ volta ao Estado A). Pergunta antes e, confirmado, **descarta** os highlights; o aviso diz quantos se perdem. Não existe sessão padrão (R14).
- Sair da Gravação com highlights ainda não salvos (voltou da "Confirme a sessão" para a câmera) pergunta antes: **"Voltar e salvar"** ou **"Sair e descartar"**.

**Estado C — Highlight salvo**
- Gesto reconhecido: sobe **"Salvando o lance…"** · "gesto \ o / detectado"; quando o MP4 fica pronto, vira ✓ **"Highlight salvo"** · "últimos 30s · gesto \ o / detectado".
- Se o corte falhar: o aviso mostra o erro e "Faça \ o / de novo para tentar outra vez.", e quem está longe ouve um **bip duplo de falha** (e vibração mais longa, se ligada), sem flash.
- Some sozinho após **~2,6 s** e volta ao Estado B. Não exige toque.
- Aviso de highlight salvo para quem está longe do celular: **bip**, **flash curto da lanterna** e **vibração leve**, cada um com liga/desliga (padrão: bip e flash ligados; vibração desligada para não derrubar o celular apoiado). 🟡 O bip é o do sistema até o design definir o som; onde ficam as chaves ainda não foi desenhado.

**Estado D — Confirme a sessão**
- Cabeçalho: "‹ Voltar à câmera", "Gravação encerrada · 4 highlights" e o título **"Confirme a sessão"**.
- Campos preenchidos automaticamente e editáveis: **Nome da sessão**, **Data** e **Horário** (início – fim), **Local** (vazio, opcional; texto livre, não precisa ser um lugar real; **"Usar localização atual"** pede o GPS só quando tocado e põe o bairro no campo, editável; também no Editar sessão), **Participantes** (inclui "Você") + "+ adicionar".
- Botão primário **"Salvar sessão"** → volta à **Início**, com a nova sessão no topo.
- Link **"Descartar"** → descarta a sessão e todos os highlights dela e volta à câmera (R14).

### 4.6 Amigos

**Objetivo:** gerenciar com quem eu jogo.

**Conteúdo**
- Título **"Amigos"** com o botão **"Convidar"**.
- Busca: "Buscar amigo ou usuário".
- Lista: avatar, nome e linha secundária ("12 sessões juntos", "nenhuma sessão ainda"), com menu **⋮**: Ver perfil e Remover.
- Navegação com **Amigos** ativo.

**Estados** 🟡: vazio ("Adicione quem joga com você" + Convidar); busca sem resultado; convites pendentes (a amizade exige aceite, R15).

### 4.7 Perfil

**Objetivo:** ver meu resumo e ajustar minha conta.

**Conteúdo**
- **Avatar grande**, nome e @usuário (trocar a foto entra em breve).
- **Três estatísticas**: sessões · highlights · amigos.
- Linhas: **Nome ›**, **Usuário ›** (notificações ficam para o futuro).
- **Favoritos**: lista de cards com a miniatura de cada lance favoritado, o título e as contagens de curtidas e comentários. Tocar abre o Player do favorito: a estrela (desfavoritar, só no próprio) fica no topo; curtir e, logo abaixo, os comentários ficam no canto direito, acima da barra, na mesma coluna da tela cheia. Vazio: "Favorite um lance no Player para ele aparecer aqui".
- **"Sair da conta"** (pergunta antes) e **"Excluir conta"** (pergunta antes, com o que some), no fim.
- Navegação com **Perfil** ativo.

### Prioridade para a demo

Início → Sessão → Gravação (A–D) são o núcleo da proposta e precisam do maior acabamento. Amigos, Perfil e onboarding vêm depois.

---

## 5. Decisões em aberto 🟡 de produto

| Tema | Pergunta |
|---|---|
| Plataforma | ~~iOS entra depois do MVP?~~ Só Android por agora; iOS é objetivo de longo prazo (12/11/2026). |
| Cancelar / Descartar | ~~Sessão padrão?~~ Não existe: cancelar pergunta e descarta (R14, 12/11/2026). |
| Participantes na gravação | ~~Chips sem aceite?~~ Novo plano: botão "gravando com" para juntar sessões sem convite, observadores no fim e convite com aceite (12/11/2026, a fazer). |
| Permissões de sessão | ~~Participantes podem sair?~~ Podem; e passam a aceitar o convite, que o dono pode desfazer (12/11/2026). |
| Menu de amigo | ~~Quais ações?~~ Ver perfil e Remover (12/11/2026). |
| Recuperação de senha | Por código no e-mail, toda dentro do app (22/12/2026). Os e-mails saem do Gmail do Clippo ([arquitetura.md](arquitetura.md#recuperação-de-senha-d20)). |
| Tela de permissões | ~~Quando pedir?~~ Câmera e microfone ao entrar na Gravação; localização só no "Usar localização atual" (12/11/2026). |
| Privacidade | Escrever a política de privacidade completa (o cadastro mostra um resumo provisório). |
| Favoritos e retenção | Vídeos apagados depois de 60 dias, menos os favoritos (12/11/2026). Favoritar existe desde 16/11/2026 (R18–R22); falta a limpeza, que deve pular os lances com `favoriteCount > 0`. |
| Telas internas | Início, Sessão, Player, Gravação, Amigos e Perfil ainda vão ser redesenhadas na direção C. |
| Entrega final | ~~04/12/2026?~~ Nova data: 25/11/2026 (12/11/2026). |

---

## 6. Equipe

| Área | Líder | Pacote |
|---|---|---|
| Gerência de projeto | Gabriel Capovilla | Planejamento, acompanhamento, entregas |
| Visão computacional | Eduardo Gomes | Detecção do gesto |
| Mobile | Otávio Rosa | Câmera, buffer de 30 s, salvamento |
| Front-end | Laura Suzuki | Identidade visual e telas |
| Back-end | Henrique Della | Pasta compartilhada, sessões, amigos |

Cada área tem um líder, mas todos passam por todas as áreas, com pareamento e revisão cruzada.
