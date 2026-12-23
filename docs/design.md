# Design

Como o Clippo parece e soa, e como criar componentes no padrão. O que o app faz está em [produto.md](produto.md); como ele é construído, em [arquitetura.md](arquitetura.md).

Direção visual atual: **C**, aprovada em 14/10/2026. Os valores vivem em **um lugar só**: [`app/lib/core/theme/clippo_tokens.dart`](../app/lib/core/theme/clippo_tokens.dart). As tabelas abaixo explicam esses valores; se as duas divergirem, vale o código, e quem mudou um corrige o outro no mesmo PR.

> Unidades: `dp` para tamanhos e espaços, `sp` para texto (padrão Android). Largura de referência: 412 dp.

---

## 1. Princípios

O visual é esportivo e minimalista: um título condensado e forte por tela, todo o resto quieto, controles redondos e a cor da marca entrando e saindo com suavidade.

1. **Um grito por tela.** Só o título (`displayL`) é alto. Descrições, rótulos e links ficam em Archivo, discretos.
2. **Tudo que se toca é redondo.** Botões, voltar, passos, traços do medidor e o ✓ usam `radiusPill`. Campos usam `radiusField`. Não existe botão de canto reto.
3. **A marca é uma tela, não um enfeite.** O vinho ocupa a boas-vindas inteira e depois vira só um brilho no topo das outras telas (`backgroundGlow`). Nada de tarjas, selos ou faixas vinho espalhadas.
4. **Dois modos, a mesma voz.** O app segue o tema do sistema. Só fundo, superfície, texto e `accent` trocam; `wine`, `peach` e a tipografia ficam iguais.
5. **Funciona a 8 metros e no sol.** Texto principal com contraste alto, alvos de toque de 48 dp ou mais, frases curtas.
6. **O lance é o herói.** As imagens do app são os próprios lances: sem fotos de banco, ilustrações genéricas ou emojis decorativos.

---

## 2. Voz e texto

Todo texto do app (botões, avisos, estados vazios, erros, notificações) segue esta seção.

### Tom de voz

O Clippo fala como **um amigo do time que entende de tecnologia**: direto, animado na hora certa, nunca técnico.

| Somos | Não somos |
|---|---|
| **Curtos.** Quem lê está suado, na quadra, a metros do celular. | Explicativos, com parágrafos. |
| **Diretos.** Verbo na frente: "Gravar", "Salvar sessão". | Passivos: "A sessão foi salva com sucesso pelo sistema". |
| **Energéticos no momento do lance.** "Highlight salvo". | Eufóricos o tempo todo, com exclamações e emojis em tudo. |
| **Informais, em PT-BR.** Tratamos por "você". | Formais ("o usuário deverá…") ou com gírias forçadas. |
| **Claros sobre problemas.** "Sem internet. Seus highlights sobem quando conectar." | Técnicos ("Erro 503", "Falha na sincronização do bucket"). |

### Regras de escrita

- **Títulos de tela em MAIÚSCULAS, em duas linhas, com ponto final**: "TRÊS PASSOS. / ZERO TOQUES.", "CRIAR / CONTA.". É o único lugar com maiúsculas. No código, escreva o texto normal e aplique `.toUpperCase()` (o `ClippoScreenTitle` já faz isso).
- Fora do título, **frase normal**, não Título Com Cada Palavra Maiúscula.
- **Botões com verbo**, 1 a 3 palavras: "Começar", "Criar conta", "Gravar", "Salvar sessão", "Tentar de novo".
- **Sem ponto final** em botões, chips e avisos curtos. Com ponto final em frases completas e nos títulos de tela.
- **Erros dizem o que fazer**: "E-mail ou senha incorretos.", "Não bate".
- O gesto se escreve **\ o /** no texto corrido e **\O/** quando é marca gigante em Anton.
- **Números em algarismos**: "3 sessões juntos", "7 highlights". Durações: "1h 42min", "58min"; menos de um minuto, "45s".
- **Datas**: "11 set 2026"; horários "19:30 – 21:12". Em listas e cabeçalhos, sessões de hoje e de ontem aparecem como **"Hoje"** e **"Ontem"** (`clippoRelativeDate`; grupo, 12/11/2026). Campos de formulário mostram a data exata (`clippoDate`).
- **Momento dentro da sessão**: "00:12:40" (horas:minutos:segundos desde o início da gravação), seguido da duração do trecho: "00:12:40 · 30s".
- Evite exclamação; no máximo uma, e só em comemoração. Sem emojis na interface.
- Separador de informações na mesma linha: ponto médio com espaços ( · ).

### Highlight, lance e sessão

- **Highlight** é o nome do trecho salvo — em botões, avisos e contadores ("Ver highlights", "Highlight salvo", "7 highlights"). Não use "clipe".
- **Lance** é a palavra do jogo, usada só em frases ("7 lances salvos", "Nenhum lance salvo nessa sessão").
- **Sessão** é o jogo gravado. Não use "partida", "jogo" ou "pasta" na interface.

### Microcopy de referência

Use exatamente assim.

**Onboarding (direção C)**

| Onde | Texto |
|---|---|
| Boas-vindas — marca | CLIPPO · \O/ |
| Boas-vindas — frase | LEVANTOU OS BRAÇOS, / O LANCE ESTÁ SALVO. |
| Boas-vindas — ações | Começar · Já tenho conta |
| Como funciona — título | TRÊS PASSOS. / ZERO TOQUES. |
| Como funciona — passos | Apoie o celular · Em qualquer canto da quadra, de frente para o jogo. / Jogue normalmente · O Clippo guarda sempre os últimos 30 segundos. / Fez um lance bom? \ o / · Levante os dois braços para a câmera e o lance fica salvo. |
| Como funciona — ações | Criar conta · Já tenho conta |
| Criar conta — título | CRIAR / CONTA. · Seus lances ficam guardados na sua conta. |
| Criar conta — campos | E-mail (voce@email.com) · Senha (mínimo de 8 caracteres) · Confirme a senha (repita a senha) |
| Medidor de senha | 8+ caracteres → falta maiúscula → falta minúscula → falta número → Pronto |
| Confirmação diferente | Não bate |
| Criar conta — rodapé | Criar conta · Já tem conta? Entrar |
| Entrar — título | DE VOLTA / AO JOGO. · Seus highlights estão te esperando. |
| Entrar — campos | E-mail (voce@email.com) · Senha (sua senha) |
| Entrar — erro | E-mail ou senha incorretos. |
| Entrar — link | Esqueci a senha |
| Entrar — rodapé | Entrar · Ainda não tem conta? Criar conta |
| Entrar e Criar conta — Google | Continuar com Google |
| Google — erros | Não deu para entrar com o Google. Confira a internet e tente de novo. · Não deu para entrar com o Google. Tente de novo. · Essa conta foi desativada. *(cancelou: nenhum texto)* |
| Esqueceu a senha — título | ESQUECEU / A SENHA? · Mandamos um código para o seu e-mail. |
| Esqueceu a senha — campo e botão | E-mail (voce@email.com) · Enviar código |
| Código — título | CONFIRA / SEU E-MAIL. · Se voce@email.com tem conta no Clippo, o código já foi. Ele vale por 10 minutos. |
| Código — reenviar | Não chegou? Olhe também o spam. · Reenviar código em 42s · Reenviar código · Enviando… · Código novo enviado. O anterior não vale mais. |
| Código — rodapé | Continuar · E-mail errado? Corrigir |
| Código — erros | Código errado. Confira o e-mail mais recente. · Esse código não vale mais. Peça outro. · Muitas tentativas erradas. Peça outro código. · Você pediu muitos códigos. Espere um pouco e tente de novo. · Não deu para enviar o e-mail. Tente de novo daqui a pouco. |
| Senha nova — título | SENHA / NOVA. · Salvou, você já entra no Clippo. |
| Senha nova — campos e botão | Senha nova (mínimo de 8 caracteres) · Confirme a senha (repita a senha) · Salvar senha *(trocou, mas não entrou: Entrar)* |
| Senha nova — erros | O tempo para trocar a senha acabou. Volte e peça outro código. · Senha trocada, mas não deu para entrar. *(+ o motivo)* |
| E-mail do código | Seu código para criar outra senha · Digite no app. Ele vale por 10 minutos. · Não passe este código para ninguém. O Clippo nunca vai pedir isso por mensagem. · Se não foi você, ignore este e-mail: sua senha continua a mesma. |
| Completar perfil — título | QUASE / LÁ. · Escolha como seus amigos vão te achar. |
| Completar perfil — campos | Nome · Nome de usuário (@, letras, números, "_" e ".") · Data de nascimento (dd/mm/aaaa, digitada; teclado numérico) |
| Completar perfil — nota da data | Não aparece no seu perfil. Usamos só para estatísticas gerais. |
| Completar perfil — ações | Continuar · Sair |
| Olho da senha (acessibilidade) | Mostrar senha · Ocultar senha |
| Voltar (acessibilidade) | Voltar |

**Erros de validação** (iguais no app e no servidor; aparecem embaixo do campo, em `label` / `error`)

| Campo | Texto |
|---|---|
| E-mail | Informe seu e-mail. · Esse e-mail não parece válido. |
| Senha | Informe a senha. · Use uma senha com pelo menos 8 caracteres. · Use letra maiúscula, minúscula e número na senha. · A senha pode ter até 128 caracteres. |
| Confirmação | Repita a senha. · As senhas não são iguais. |
| Código da senha | Digite o código que chegou no e-mail. · O código tem 6 números. |
| Nome | Informe seu nome. · O nome pode ter até 50 caracteres. |
| Nome de usuário | Escolha um nome de usuário. · O nome de usuário precisa ter de 3 a 20 caracteres. · Use só letras sem acento, números, "_" e ".". · O ponto não pode ficar no começo, no fim ou repetido. |
| Data de nascimento | Informe a data de nascimento. · Data de nascimento inválida. |
| Nome da sessão | Informe o nome da sessão. · O nome da sessão pode ter até 50 caracteres. |
| Local | O local pode ter até 80 caracteres. |

**Telas internas** (vindas do protótipo v1; revisar quando forem redesenhadas na C)

| Onde | Texto |
|---|---|
| Início — saudação | Boa noite, Gustavo *(Bom dia / Boa tarde / Boa noite + primeiro nome)* |
| Início — título | Suas sessões |
| Início — atalho ao lado do título | Gravar *(leitor de tela: Gravar uma sessão)* |
| Card de sessão | 11 set 2026 · 7 highlights |
| Card aberto — botão | Ver highlights |
| Participantes | 10 participantes |
| Sessão — voltar | Sessões |
| Sessão — seção | Highlights · 7 lances salvos |
| Linha de highlight | 00:12:40 · 30s |
| Gravação — dica | Apoie o celular e enquadre o campo |
| Gravação — rótulo dos chips | Gravar com |
| Chip padrão | Gravar sozinho |
| Chip de amigo | Com Rafa *(primeiro nome)* |
| Legenda do botão de gravar | Iniciar detecção de gesto \ o / *(voltou da confirmação com lances: Continuar a sessão · 2 highlights)* |
| Aviso ao salvar | **Salvando o lance…** · gesto \ o / detectado → **Highlight salvo** · últimos 30s · gesto \ o / detectado |
| Aviso de falha ao salvar | *(o erro, ex.: Não foi possível salvar o lance.)* · Faça \ o / de novo para tentar outra vez. |
| Sem microfone (sobre a câmera) | Sem microfone · toque para permitir |
| Microfone negado (configurações da gravação) | Sem permissão. Toque aqui para liberar nas configurações. |
| Standby — ao ligar (some sozinho) | Detecção ligada. Toque na tela para encerrar. |
| Controles do standby | Encerrar sessão · Cancelar gravação |
| Cancelar gravação — aviso | Cancelar gravação? · Você perde 3 highlights desta gravação. Para guardar, continue e toque em "Encerrar sessão". · Parar e descartar · Continuar gravando *(sem lances: A gravação para e você volta para a câmera. · Parar gravação)* |
| Sair com lances não salvos — aviso | Sair sem salvar? · Você perde 3 highlights desta sessão. · Voltar e salvar · Sair e descartar |
| Fim — voltar | Voltar à câmera |
| Fim — resumo | Gravação encerrada · 4 highlights |
| Fim — título | Confirme a sessão |
| Editar lance — título | EDITAR / LANCE. · Todos da sessão veem o nome novo. |
| Editar lance — campo e botões | Nome do lance · Ex.: Voleio do Rafa · Salvar nome · Apagar lance |
| Apagar lance | Apagar lance? · Lance 3 some para todos da sessão, com o vídeo. Não dá para desfazer. · Apagar lance · Manter lance · Lance apagado. |
| Renomear lance — confirmação | Lance renomeado. |
| Renomear lance — erros | Dê um nome ao lance. · O nome do lance pode ter até 50 caracteres. · Só quem gravou a sessão renomeia os lances. |
| Fim — rótulos | Nome da sessão · Data · Horário · Local (Ex.: Quadra do Parque) · Participantes |
| Fim — seletores | Data da sessão · Começou às · Terminou às *(Material em PT-BR: Cancelar · OK, relógio de 24 h)* |
| Fim — participante você | Você |
| Fim — adicionar | + adicionar |
| Fim — ações | Salvar sessão · Descartar |
| Sessão — excluir (dono) | Excluir sessão · Excluir sessão? · Pelada de quinta e 7 highlights somem para todos os participantes. Não dá para desfazer. · Excluir sessão · Manter sessão · Sessão excluída. |
| Amigos — botão | Convidar |
| Amigos — busca | Buscar amigo ou usuário |
| Amigos — linha secundária | 12 sessões juntos · nenhuma sessão ainda |
| Perfil — estatísticas | sessões · highlights · amigos |
| Perfil — linhas | Nome · Usuário |
| Sair | Sair da conta · Sair da conta? · Lances que ainda não subiram ficam guardados neste celular e sobem quando você entrar de novo. · Sair · Ficar |
| Excluir conta | Excluir conta · Excluir sua conta? · Seu perfil, suas amizades e as sessões que você gravou somem para todo mundo, com os lances. Das sessões dos outros, você sai. Não dá para desfazer. · Excluir conta · Manter conta |

**Estados** 🟡

| Onde | Texto |
|---|---|
| Início vazio — título | Nenhuma sessão ainda |
| Início vazio — texto | Posicione o celular, comece a gravar e faça \ o / quando rolar um lance bom. |
| Início vazio — botão | Gravar primeira sessão |
| Sessão sem highlights | Nenhum lance salvo nessa sessão |
| Highlight ainda subindo | enviando… |
| Nome padrão do lance | Lance 3 *(pela ordem na sessão; antes, o app sorteava nomes "criativos", que trocavam de lance quando a lista mudava)* |
| Card de sessão ainda no aparelho | 11 set 2026 · 7 highlights · enviando… *(sem internet: sobe quando conectar; recusada pelo servidor: envio parado)* |
| Sem internet | Sem internet. Seus highlights sobem quando conectar. |
| Erro genérico | Algo deu errado. |
| Botão de erro | Tentar de novo |
| Amigos vazio | Adicione quem joga com você |
| Permissão de câmera | O Clippo precisa da câmera para gravar os lances. · Permitir câmera *(negada de vez: Abrir configurações)* |
| Permissão de localização | Usamos sua localização só para sugerir o local da sessão. |
| Frase-assinatura | Levantou os braços, o lance está salvo. |

### Glossário

Termo na interface (PT-BR) → nome no código (EN). Use sempre o nome em inglês em classes, variáveis, campos, rotas e coleções.

| Interface | Código | Observação |
|---|---|---|
| Usuário / você | `User` | |
| Perfil | `Profile` | Tela e dados públicos do usuário. |
| Nome de usuário (@) | `username` | |
| Amigo | `Friend` | |
| Amizade / convite | `Friendship` / `FriendInvite` | |
| Sessão | `Session` | Um jogo gravado; é a "pasta compartilhada". |
| Dono da sessão | `owner` | Quem iniciou a gravação. |
| Participante | `Participant` | |
| Highlight | `Highlight` | Trecho salvo pelo gesto. |
| Miniatura | `thumbnail` | |
| "00:12:40" | `offset` | Momento do highlight dentro da sessão. |
| Local | `location` | |
| Duração | `duration` | |
| Gesto \ o / | `Gesture` | |
| Disparo do gesto | `trigger` | |
| Buffer de 30 s | `Buffer` / `ringBuffer` | |
| Gravação (tela/fluxo) | `Capture` | Estados: `preparing`, `recording`, `saved`, `finishing`. |
| Início (tela) | `Home` | |
| Amigos (tela) | `Friends` | |
| Entrada (telas) | `onboarding` | Boas-vindas `Welcome`, Como funciona `HowItWorks`, Criar conta `SignUp`, Entrar `SignIn`, Esqueceu a senha `ForgotPassword`, Código `ResetCode`, Senha nova `NewPassword`, Complete seu perfil `CompleteProfile`. |

---

## 3. Cor, tipografia, espaço, forma e movimento

Todos os valores estão em [`clippo_tokens.dart`](../app/lib/core/theme/clippo_tokens.dart). Cores de tema se leem com `ClippoColors.of(context)` (atalho para `Theme.of(context).extension<ClippoColors>()!`).

### 3.1 Cores de marca (`ClippoBrand`, iguais nos dois temas)

| Token | Valor | Uso |
|---|---|---|
| `wine` | `#741A2F` | Fundo da boas-vindas; botão primário e destaque no modo claro |
| `wineDeep` | `#5C1425` | Pressionado de tudo que é vinho |
| `peach` | `#FFC6A8` | Accent: `\O/` e 2ª linha da boas-vindas; botão primário e destaque no modo escuro |
| `onWine` | `#FFF1E8` | Texto sobre vinho |
| `onPeach` | `#241014` | Texto sobre pêssego |
| `peachPressed` | `#FFC6A8` a 85 % | Pressionado de tudo que é pêssego |

**Gravação** (ignora o tema; continuam do design anterior até a gravação ser redesenhada na C)

| Token | Valor | Uso |
|---|---|---|
| `captureBackground` | `#000000` | Estados B e C. **Preto puro** — em telas OLED o pixel desliga. Nunca cinza escuro. |
| `captureOverlay` | `#141013` a 60 % | Voltar e dica flutuando sobre a câmera |
| `captureScrim` | `#141013` a 85 % | Fundo de rótulo pequeno sobre a câmera ("Gravar com", aviso de amigos): 4,5:1 até sobre imagem branca. Desde 11/11/2026 |
| `captureChip` / `captureChipBorder` | `onWine` a 12 % / 22 % | Chip não selecionado sobre a câmera |
| `captureTextMuted` | `onWine` a 70 % | Legendas sobre a câmera |
| `captureRecordRing` | `onWine` a 35 % | Anel do botão de gravar |
| `captureGhostBorder` | `onWine` a 32 % | Botão contornado sobre o preto ("Cancelar gravação") |

**Botão do Google** (`ClippoGoogleColors`; valores fixados pelas [regras de marca do Google](https://developers.google.com/identity/branding-guidelines). Só no `ClippoGoogleButton`)

| Token | Claro | Escuro | Uso |
|---|---|---|---|
| `fill` | `#FFFFFF` | `#131314` | Fundo do botão |
| `border` | `#747775` | `#8E918F` | Contorno |
| `text` | `#1F1F1F` | `#E3E3E3` | "Continuar com Google" |

### 3.2 Cores de tema (`ClippoColors.dark` / `ClippoColors.light`)

| Token | Escuro | Claro | Uso |
|---|---|---|---|
| `background` | `#160A0D` | `#FBF4F0` | Fundo de tela (abaixo do brilho) |
| `backgroundGlow` | `#4A1220` | `#EED8D5` | Topo do degradê de fundo |
| `surface` | `#1E1719` | `#FFFFFF` | Campos de texto |
| `text` | `#FFF1E8` | `#241014` | Texto principal e ícones |
| `textMuted` | `#FFF1E8` a 62 % | `#241014` a 64 % | Subtítulos e descrições |
| `textLabel` | `#FFF1E8` a 55 % | `#241014` a 58 % | Rótulo dentro do campo, ícone do olho |
| `placeholder` | `#FFF1E8` a 50 % | `#241014` a 60 % | Texto de exemplo no campo (4,8:1 sobre `surface`; era 32 % / 36 %, abaixo de 3:1, até 11/11/2026) |
| `accent` | `#FFC6A8` | `#741A2F` | 2ª linha do título, links, borda de foco, medidor, passo em destaque, ✓ |
| `accentSoft` | `accent` a 18 % | `accent` a 14 % | Sem uso no momento (era a fatia acesa da roda de navegação) |
| `primary` | `#FFC6A8` | `#741A2F` | Fundo do botão primário |
| `primaryPressed` | `peachPressed` | `wineDeep` | Botão primário pressionado |
| `onPrimary` | `#241014` | `#FFF1E8` | Texto sobre `primary` / `accent` preenchido |
| `controlSoft` | `#FFF1E8` a 10 % | `#241014` a 7 % | Fundo do círculo de voltar |
| `line` | `#FFF1E8` a 14 % | `#241014` a 12 % | Linha entre passos, traço vazio do medidor |
| `outline` | `#FFF1E8` a 30 % | `#241014` a 25 % | Contorno do círculo de passo |
| `error` | `#F2B8B5` | `#B3261E` | Erros de formulário (sempre com texto) |

O app segue o tema do sistema. O fundo da boas-vindas é sempre `wine`.

### 3.3 Tipografia (`ClippoText`)

Famílias: **Anton** (display) e **Archivo** (resto), embutidas em `app/assets/fonts/` (licença OFL). Nenhuma outra.

| Token | Família · peso | Tamanho | Altura de linha | Espaçamento | Uso |
|---|---|---|---|---|---|
| `heroMark` | Anton 400 | 184 | 0,82 | +1 % | `\O/` da boas-vindas |
| `displayL` | Anton 400 | 48 | 1,3 | +1 % | Título de tela (MAIÚSCULAS, 2 linhas) |
| `displayM` | Anton 400 | 40 | 1,3 | +1 % | Frase da boas-vindas; título que não cabe em `displayL` |
| `displayS` | Anton 400 | 32 | 1,3 | +1 % | Título longo que não cabe em `displayM` (`ClippoScreenTitle`, desde 12/11/2026) |
| `wordmark` | Anton 400 | 20 | 1,0 | +14 % | "CLIPPO" no topo da boas-vindas |
| `titleS` | Archivo 700 | 19 | 1,2 | 0 | Título de passo/item |
| `input` | Archivo 500 | 18 | 1,25 | 0 | Valor digitado |
| `button` | Archivo 700 | 17 | 1,2 | 0 | Botão primário |
| `bodyL` | Archivo 400 | 16 | 1,4 | 0 | Subtítulo do título |
| `link` | Archivo 600 | 16 | 1,2 | 0 | Botão de texto e link |
| `body` | Archivo 400 | 15 | 1,45 | 0 | Descrições |
| `label` | Archivo 600 | 13 | 1,3 | 0 | Rótulo do campo, legenda, erro |
| `linkStrong` | Archivo 700 | 16 | 1,2 | 0 | Ação da `ClippoLinkLine` ("Entrar", "Criar conta") |
| `linkS` | Archivo 600 | 15 | 1,2 | 0 | Link ao lado de um erro ("Esqueci a senha") |
| `stepNumber` | Archivo 600 | 15 | 1,0 | 0 | Número no círculo de passo |
| `errorInline` | Archivo 600 | 14 | 1,3 | 0 | Erro na linha do "Esqueci a senha" |

Números que mudam (contadores, tempo) usam algarismos de largura fixa (`ClippoText.tabular`).

Títulos em Anton com mais de uma linha usam altura de linha **1,3** (era 1,0 no design C). Os acentos das maiúsculas sobem até 1,10 da altura da fonte e a cedilha desce 0,31; com menos que isso, "QUASE / LÁ." e "BRAÇOS, / O LANCE" se encostam. Só uma cedilha exatamente em cima de uma letra acentuada ainda pode tocar; evite essa combinação em títulos novos. Ajustado em 14/10/2026 depois do teste no emulador.

### 3.4 Espaço, forma e tamanhos (`ClippoSpace`, `ClippoRadius`, `ClippoSize`)

| Token | Valor | Uso |
|---|---|---|
| `spaceXs` | 4 | Entre traços do medidor |
| `spaceS` | 6 | Entre botão primário e botão de texto |
| `spaceM` | 10 | Entre campos |
| `spaceL` | 18 | Círculo do passo → texto; respiro lateral do campo |
| `gutter` | 28 | Margem lateral das telas |
| `section` | 32 | Voltar → título; subtítulo → 1º campo |
| `sectionL` | 48 | Topo → voltar; título → lista de passos |
| `screenBottom` | 34 | Último botão → base (+ área segura) |
| `titleToSubtitle` | 12 | Título → subtítulo |
| `labelToValue` | 3 | Rótulo do campo → valor |
| `fieldPaddingV` | 12 | Respiro vertical do campo |
| `fieldPaddingEndWithAction` | 8 | Respiro à direita do campo com botão (olho, ✓) |
| `stepGap` | 36 | Entre passos da `ClippoStepList` |
| `avatarOverlap` | 10 | Quanto um avatar cobre o anterior na fileira |
| `cardPadding` | 18 | Respiro interno do card de sessão |
| `cardGap` | 10 | Entre cards da lista da Início |
| `welcomeTop` · `welcomeHeroToPhrase` · `welcomePhraseToActions` | 60 · 26 · 56 | Boas-vindas: topo → "CLIPPO"; \O/ → frase; frase → botões |
| `radiusField` | 18 | Campos |
| `radiusPill` | 999 | Botões, círculos, traços do medidor |
| `buttonHeight` | 58 | Botão primário |
| `textButtonHeight` | 48 | Botão de texto |
| `control` | 44 | Desenho do círculo de voltar e do botão do olho |
| `minTouchTarget` | 48 | Área de toque mínima de qualquer controle, mesmo quando o desenho é menor |
| `step` | 36 | Círculo de passo |
| `avatar` | 32 | Avatar de participante na lista |
| `avatarLarge` · `avatarProfile` | 44 · 88 | Avatar do usuário no topo da Início · avatar grande no perfil de participante |
| `qrCode` | 200 | Código QR para compartilhar sessão |
| `check` | 26 | Círculo do ✓ |
| `meter` | 4 | Espessura do traço do medidor |
| `glowHeight` | 460 | Altura do degradê do topo |
| `icon` | 24 | Ícone da marca (grade 24) |
| `navButton` · `navRing` | 56 · 4 | Botão da roda de navegação · anel em volta dele: da cor do fundo no tema claro, `accent` no escuro (vinho sobre o fundo escuro tem ~1,8:1) |
| `navItem` · `navRadius` | 56 · 118 | Círculo de cada seção · raio do arco onde elas pousam |
| `navBottom` · `navClearance` | 28 · 130 | Botão até a base (+ área segura) · folga no fim da tela para a roda não cobrir |
| `navMagnetRange` · `navMagnetPull` | 110 · 10 | Roda: até onde o dedo atrai e amplia as seções (até +16 %) · quanto a seção acesa é puxada na direção do dedo |
| `navPreviewWidth` · `navPreviewHeight` | 64 · 60 | Balão acima da seção sob o dedo na roda (ícone `icon` + nome, raio `radiusField`, `spaceS` acima do ícone) |
| `skeletonCard` | 80 | Esqueleto no formato do card de sessão fechado |
| `recordButton` · `recordRing` · `recordIcon` | 80 · 4 · 34 | Gravação: botão de gravar · anel em volta · câmera dentro |
| `captureChip` · `pulseDot` | 40 · 14 | Gravação: altura do chip (toque continua 48) · ponto pulsante do standby |
| `thumbnailWidth` · `thumbnailHeight` | 108 · 96 | Largura de referência · altura da miniatura no card de highlight (`ClippoHighlightTile`) |
| `playBadge` · `playerPlayButton` | 32 · 72 | Círculo do play sobre a miniatura · botão central de reproduzir/pausar no Player |
| `backIcon` · `fieldIcon` · `checkIcon` | 22 · 20 · 16 | Chevron do voltar · olho no campo · ✓ no círculo |
| `spinner` | 20 | Indicador de carregando dentro do botão |
| `iconStroke` · `checkStroke` | 1,8 · 3 | Traço dos ícones de controle · traço do ✓ |
| `border` | 1,5 | Borda de foco/erro do campo, contorno e linha dos passos |

Espaços ficam em `ClippoSpace` (`spaceXs`…`screenBottom` e os demais respiros), raios em `ClippoRadius` (`radiusField`, `radiusPill`) e tamanhos em `ClippoSize`.

**Opacidades** (`ClippoOpacity`): `disabled` 45 % (controle desabilitado) · `textButton` 85 % (botão de texto) · `pressed` 60 % (chip, pílula, voltar e ícone enquanto o dedo está em cima, no `ClippoPressable`).

Sem sombras, vidro ou desfoque. Profundidade vem de `surface` sobre `background` e do degradê do topo.

### 3.5 Movimento (`ClippoMotion`)

| Token | Valor | Uso |
|---|---|---|
| `standard` | `Cubic(0.2, 0.8, 0.2, 1)` | Curva padrão: sai rápido e assenta devagar |
| `pop` | `Cubic(0.2, 1.3, 0.35, 1)` | Passa um pouco do alvo e volta: as seções saindo do botão da roda |
| `pageSlide` · `pageSlideRecede` | 320 ms · 25 % da largura | Troca de tela na entrada (`ClippoSlideRoute`): duração · quanto a tela que sai recua (22/12/2026) |
| `focus` | 160 ms | Borda de foco do campo, traço do medidor |
| `enable` | 200 ms | Botão desabilitado → habilitado |
| `wheelOpen` · `wheelClose` | 360 ms · 180 ms | Roda de navegação abrindo · fechando |
| `navPreview` | 90 ms | Balão acima da seção surgindo na roda (com a curva `pop`) |
| `press` | 80 ms | Apagar ao tocar (`ClippoPressable`) |
| `searchDebounce` | 400 ms | Busca de Amigos: parou de digitar → procura o @ exato no Clippo |
| `standbyPulse` · `savedBanner` · `stopControls` | 2,6 s · 2,6 s · 3,2 s | Gravação: ciclo do ponto pulsante · aviso "Highlight salvo" · controles após um toque |
| `playerControls` | 3,2 s | Player: tempo até os controles sumirem com o vídeo tocando (16/11/2026) |

Entre as telas de entrada (Boas-vindas, Como funciona, Entrar, Criar conta e as três de Esqueci a senha), a troca é um deslize para o lado: a tela nova entra pela direita e a atual recua um pouco para a esquerda; voltar faz o inverso. Substituiu em 22/12/2026 a camada vinho que se desfazia em 700 ms. O resto do app usa a transição normal do Android. Com "reduzir movimento" (`MediaQuery.disableAnimations`), a troca da entrada é direta.

### 3.6 Ícones

- **Outline**, traço de 1,6–1,8 na grade de 24, pontas e junções arredondadas, **sem preenchimento** em nenhum estado.
- Cor: `text` por padrão, `textLabel` dentro de campos, `onPrimary` sobre `primary`.
- Desenhados em código, no `ClippoIcon`: voltar (chevron para a esquerda, traço 1,8, 22 dp), **chevron para baixo** (sanfona do card de sessão, 22 dp), olho / olho cortado (20 dp), ✓ (traço 3, dentro do círculo `check`).
- SVGs da marca em [`app/assets/icons/`](../app/assets/icons/) (grade 24, `stroke="currentColor"`, traço 1,6): `home`, `capture`, `friends`, `profile`, `play`, `pause`, `share`, `download`, `back-5`, `forward-5`, `fast-forward`, `fullscreen`, `fullscreen-exit`, `star`, `star-filled` (favoritar), `heart`, `heart-filled` (curtir), `comment`, `clock`, `map-pin`, `search`, `plus`, `check`, `chevron-left`, `chevron-right`, `chevron-down`, `more-vertical`, `edit`, `logout`, `tripod`, `close`, `highlights`. Registrados no `pubspec.yaml` e desenhados pelo **`ClippoSvgIcon`** (pacote `flutter_svg`, adicionado em 20/10/2026 para a roda de navegação).
- Precisa de outro ícone? **Lucide** ou **Phosphor (Light)** combinam; ajuste o traço e adicione o SVG à pasta.

### 3.7 Marca

- **Abertura** (12/11/2026): o Android abre em `wine` com o **\O/** em `peach` no meio (`launch_background` e, do Android 12 em diante, `windowSplashScreenBackground` + `splash_mark`, gerado por `app/tool/make_launcher_icons.py`; desde 24/11/2026), e o app continua no mesmo vinho com o **\O/** em `displayL` / `peach` e **CLIPPO** em `wordmark` / `onWine` enquanto descobre quem está logado (`StartupLoading` em `app.dart`). Se a abertura não conseguir seguir (sem internet na primeira vez num celular), `StartupProblem` explica, tenta de novo e deixa sair da conta. O logotipo entra no centro quando existir.
- Ainda **não há logotipo** 🟡. O nome aparece como texto: **CLIPPO** em `wordmark`.
- Ícone do app: 🟡 provisório desde 24/11/2026, com a sugestão do design system: fundo `wine` sólido com **\O/** em `peach` (Anton). O Clippo Lab inverte as cores e leva **LAB** embaixo. Gerado por `app/tool/make_launcher_icons.py` (ícone adaptativo, monocromático e o PNG antigo); para trocar, edite o script e rode de novo.
- Frase-assinatura: **"Levantou os braços, o lance está salvo."**

---

## 4. Componentes

Ficam em [`app/lib/core/widgets/`](../app/lib/core/widgets/), um arquivo por componente. Os componentes do onboarding foram feitos pelo Gabriel; em 20/10/2026 ele passou os das telas internas para quem estiver fazendo cada tela. Vale a mesma regra de sempre: **procure antes de criar**, e componente novo nasce aqui, nunca dentro de uma feature. A seção 5 é o padrão que quem cria componentes segue.

- **`ClippoScreenGround`** — fundo de toda tela depois da boas-vindas: degradê vertical de `backgroundGlow` para `background` nos primeiros `glowHeight`, depois `background` liso. Padding `gutter` nas laterais, `sectionL` no topo (abaixo da área segura) e `screenBottom` + área segura embaixo. Recebe o conteúdo em `child` e a pilha de ações em `footer`, que fica presa no rodapé e rola junto quando não cabe (fonte grande, teclado aberto). Já inclui o `Scaffold` e a cor dos ícones da barra de status. **`ClippoScreenGround.slivers(slivers)`** (12/11/2026): o mesmo fundo e margens com o conteúdo em slivers, para telas com lista que cresce (Início, Sessão): só os itens à vista são montados (`SliverList.builder`); partes fixas em `SliverToBoxAdapter`; sem rodapé preso.
- **`ClippoSlideRoute(builder)`** — a rota da entrada: `Navigator.of(context).push(ClippoSlideRoute<void>(builder: ...))` no lugar de `MaterialPageRoute`. Desliza a tela nova da direita em `pageSlide` (`standard`), com a de baixo recuando `pageSlideRecede`, também quando a de baixo é a `home` do app. Respeita "reduzir movimento". Sem sombra na borda (22/12/2026).
- **`ClippoPressable(onTap, child)`** — base de tudo que é tocável e não é botão primário (chips, pílulas, voltar, ✕, ícones do Player): enquanto o dedo está em cima, o conteúdo fica a `pressed` (60 %), em `press`. O app é plano, sem ripple; é assim que a pessoa vê que o toque pegou. Quem usa garante a área de `minTouchTarget`. Adotado em 11/11/2026.
- **`showClippoMessage(message)`** — o aviso depois de uma ação, em todas as telas fora da Gravação: faixa `wine` no rodapé com texto `label` / `onWine`, some em `savedBanner`; um aviso novo troca o anterior. Região viva para o leitor de tela. Ver **Avisos** abaixo. Adotado em 11/11/2026 (antes, Início, Perfil e Amigos avisavam cada uma de um jeito).
- **`ClippoBackButton`** — círculo `control` com fundo `controlSoft` e chevron para a esquerda (traço 1,8, 22 dp, `text`). Área de toque `minTouchTarget`. Semântica "Voltar".
- **`ClippoScreenTitle(line1, line2, subtitle?)`** — `displayL` em MAIÚSCULAS, linha 1 em `text`, linha 2 em `accent`; subtítulo em `bodyL` / `textMuted` 12 dp abaixo. Fica `section` abaixo do voltar. Linha que não cabe na largura desce para `displayM` e depois `displayS` (nome de sessão longo não vira várias linhas). `line1` vazio = uma linha só, em `accent` (sessão de nome com uma palavra: "PELADA.", não "SESSÃO / PELADA."). Desde 12/11/2026.
- **`ClippoPrimaryButton(label, onPressed, enabled, loading)`** — largura total, altura `buttonHeight`, `radiusPill`, fundo `primary` (pressionado `primaryPressed`), texto `button` em `onPrimary`. Desabilitado = 45 % de opacidade, animando em `enable`. `loading` mostra um indicador e ignora toques. Variante `ClippoPrimaryButton.onWine` para a boas-vindas: fundo `peach` (pressionado `peachPressed`), texto `onPeach`.
- **`ClippoGoogleButton(onPressed, loading)`** — "Continuar com Google", `spaceM` abaixo do botão primário em Entrar e Criar conta. Mesma largura, altura (`buttonHeight`) e forma (`radiusPill`) do primário, com fundo, contorno `border` e texto `button` nas cores de `ClippoGoogleColors`; o "G" em `icon`, `spaceM` antes do texto. Toque pelo `ClippoPressable`; `loading` mostra um indicador e ignora toques. **Regras do Google:** o "G" é o arquivo oficial (`assets/images/google-g.png`), nunca recolorido, esticado, redesenhado ou sozinho; o texto diz a ação, nunca só "Google". Única diferença: o texto fica em Archivo, a fonte do app, e o Google pede a dele. Desde 23/12/2026.
- **`ClippoPrimaryButton.danger(label, onPressed)`** — o mesmo botão com fundo `error` e texto `onPrimary` (pressionado: `error` a 85 %). Só para confirmar o que apaga ou não tem volta ("Excluir sessão", "Remover", "Apagar lance"); a saída segura fica no `ClippoTextButton` embaixo. Adotado em 10/11/2026.
- **`ClippoPillButton(label, icon, onPressed)`** — atalho em pílula ao lado do título da tela: contorno 1,5 e texto `label` em `accent` sobre `accentSoft`, ícone `checkIcon`, toque `minTouchTarget`. "Convidar" em Amigos, "Gravar" na Início.
- **`ClippoLocationButton(onPlace, onError)`** — "Usar localização atual" embaixo do campo Local (Confirme a sessão e Editar sessão): `ClippoTextButton` que só pede o GPS quando tocado ("Buscando onde você está…" enquanto procura). Achou: `onPlace` recebe o bairro (sem bairro, a cidade; cabe em `locationMax`) e a tela põe no campo, editável. Não deu: `onError` recebe a frase para ir embaixo do campo. Desde 12/11/2026.
- **`showClippoNotice(title, message, closeLabel)`** — o mesmo diálogo do `showClippoConfirm`, com um botão só ("Entendi"): explica algo sem pedir decisão ("Seus dados no Clippo", ao lado da data de nascimento). Adotado em 11/11/2026.
- **`showClippoConfirm(title, message, confirmLabel, cancelLabel, destructive)`** — diálogo de confirmação sobre `surface` com `radiusField`: título `titleS`, mensagem `body` / `textMuted`, ação principal (`ClippoPrimaryButton`, ou `.danger` com `destructive`) e saída em `ClippoTextButton`. Devolve true só se a pessoa confirmou.
- **`ClippoTextButton(label)`** — sem fundo, altura `textButtonHeight`, `link` em `text` a 85 % (na boas-vindas, `ClippoTextButton.onWine`: `onWine` a 85 %).
- **`ClippoLinkLine(prefix, action, onPressed)`** — centralizado, altura `textButtonHeight`: `prefix` em `bodyL` / `textMuted` + `action` em `linkStrong` / `accent`. A linha inteira é tocável. Ex.: "Já tem conta?" + "Entrar".
- **`ClippoTextField(label, hint, …)`** — bloco `surface`, `radiusField`, padding 12 · 18 (direita 8 quando há botão), sem borda em repouso, borda 1,5 em `accent` com foco (`focus`), em `error` com erro. Rótulo `label` / `textLabel` em cima; valor `input` / `text` 3 dp abaixo; hint em `placeholder`; cursor `accent`. Também aceita `prefixText` (o "@" do usuário), `readOnly` + `onTap` (campo que abre o seletor de data), `hasError` (só a borda) e `errorText` (borda + mensagem em `label` / `error` logo abaixo).
  - **Senha** (`ClippoTextField.password`): botão do olho à direita (`control`, transparente, ícone 20 em `textLabel`) alterna mostrar/ocultar, com a semântica "Mostrar senha" / "Ocultar senha".
  - **Confirmação** (`ClippoTextField.confirmation`, recebe o controller da senha): à direita, círculo `check` em `accent` com ✓ (traço 3) em `onPrimary` quando igual à senha; "Não bate" em `label` / `error` quando o tamanho já alcançou o da senha e é diferente.
  - **Mensagem de erro geral:** `label` / `error`, abaixo dos campos.
- **`ClippoCodeField(controller, length, onCompleted, errorText)`** — código curto que chega por e-mail, um número por caixa: caixas `surface` de altura `buttonHeight`, `radiusField`, `spaceS` entre elas, número em `titleS` com algarismos de largura fixa. Borda 1,5 em `accent` na caixa da vez, em `error` em todas com erro (mensagem em `label` / `error` embaixo). Por baixo é um campo só: aceita colar ("Seu código: 004 217"), abre o teclado numérico e avisa em `onCompleted` quando o último número entra. Leitor de tela: "Código de 6 números". Desde 22/12/2026.
- **`ClippoPasswordMeter(password)`** — 4 traços de espessura `meter`, largura flexível, `radiusPill`, `spaceXs` entre eles, um por exigência da senha nova (8+ caracteres, maiúscula, minúscula, número): aceso em `accent` quando cumprida, em `line` quando não. Legenda à direita em `label`, com o que falta ("8+ caracteres", "falta maiúscula"…) em `textMuted` ou "Pronto" em `accent`; a legenda é região viva para o leitor de tela. Fica 10 dp abaixo do campo de senha, com recuo lateral de 6.
- **`ClippoStepList(steps, highlightIndex)`** — uma linha por passo: círculo `step` com número em Archivo 600 15 e contorno 1,5 em `outline`; o destacado é preenchido em `accent`, número em `onPrimary`; linha vertical 1,5 em `line` ligando os círculos; texto a `spaceL`: título `titleS`, descrição `body` / `textMuted` 6 dp abaixo; 36 dp entre passos. Cada passo é um `ClippoStep(title, description, titleAccent)`; `titleAccent` é o trecho final do título em `accent` (o "\ o /").
- **`ClippoAvatar(name, photoUrl?, size, ring?)`** — foto redonda de uma pessoa. Sem foto, mostra a inicial do nome em `textMuted` sobre `controlSoft`; a inicial fica atrás da foto, então ela reaparece se a imagem não carregar. `ring` desenha um anel da cor do fundo, para separar avatares sobrepostos. Tamanhos: `avatar` na lista, `avatarLarge` no topo da Início.
- **`ClippoAvatarRow(people, hidden, size, ring?)`** — os participantes de uma sessão, cada um cobrindo o anterior em `avatarOverlap`, com um círculo **"+N"** no fim quando sobra gente (a Início mostra até 5). Recebe `ClippoAvatarPerson(name, photoUrl?)`, não o modelo de dados. A fileira inteira tem um único rótulo de acessibilidade com os nomes.
- **`ClippoSessionCard(title, summary, expanded, onToggle, …)`** — um jogo na lista da Início, em sanfona sobre `surface` com `radiusField` e respiro `cardPadding`. Fechado: nome em `titleS` e `summary` em `label` / `textMuted` ("11 set 2026 · 7 highlights"), com o chevron apontando para baixo. Aberto: local, `ClippoAvatarRow`, `details` ("1h 42min · 10 participantes") e um `ClippoPrimaryButton` ("Ver highlights"; sem `onAction`, o botão não aparece); o chevron gira meia volta. Com `onAction`, tocar no card já faz a ação (um toque da Início até os highlights) e o chevron vira um botão próprio de `minTouchTarget` ("Mostrar detalhes de …") que abre e fecha; sem `onAction`, o card inteiro abre e fecha. Desde 11/11/2026. Quem decide qual card está aberto é a tela — só um por vez —, por isso `expanded` e `onToggle` vêm de fora. Recebe texto já formatado (ver `core/format/clippo_format.dart`), não o modelo.
- **`ClippoHighlightTile(title, timing, onTap, thumbnail?, uploading, onRename?)`** — um card de highlight na tela Sessão sobre `surface` com `radiusField`. Miniatura com altura `thumbnailHeight` em cima, com botão de play circular (`playBadge`) sobreposto; embaixo, título em `titleS` e linha de tempo (`clock` + "00:12:40 · 30s" ou "00:12:40 · enviando…") em `label` tabular (`accent` quando `uploading`). `thumbnail` é um `ImageProvider` (no app, um `FileImage` da miniatura no aparelho); sem ele, enquanto carrega ou se a imagem não abrir, aparece o desenho de quadra. `onRename` (só o dono da sessão) mostra o ícone `edit` em `textMuted` ao lado do título, com área de toque `minTouchTarget`, e uma ação "Renomear lance" para o leitor de tela.
- **`ClippoFavoritesSection(ownerId, onOpen, emptyText)`** — "Favoritos" de um perfil (R18–R20, 16/11/2026): título `titleS` e os favoritos da pessoa como `ClippoHighlightTile`, com a linha "11 set 2026 · 3 curtidas · 1 comentário" (`clippoFavoriteLine`) e a miniatura da cópia do favorito. Carregando: indicador `spinner`; vazio: `emptyText` em `body`/`textMuted`. Usado no Perfil, no perfil de amigo (Amigos) e no de participante (Sessão), só para a própria pessoa e os amigos dela.
- **`ClippoRadialNav(items, currentIndex, onSelected)`** — a navegação de nível superior: um botão vinho no centro inferior com o ícone da seção atual. Toque abre a roda; segurar e arrastar (do botão ou de uma seção) faz as seções reagirem ao dedo como um ímã com lupa — crescem até +16 % conforme ele se aproxima (`navMagnetRange`) e a seção acesa é puxada até `navMagnetPull` na direção dele, tudo calculado direto da posição do dedo, sem atraso; ao soltar, voltam ao lugar em `focus` — e soltar confirma; soltar perto do botão cancela; "Voltar" do Android fecha. Enquanto o dedo está em cima do ícone de uma seção, um balão vinho pequeno, sem ponta, aparece preso logo acima dela com o ícone e o nome, como a tecla do teclado; saiu do ícone, ele some (com "reduzir movimento", some só a animação, não o balão). As seções pousam num arco de 144° a `navRadius` do botão, com o nome embaixo, sem linha-guia e sem texto de dica acima. Fica por cima do conteúdo, e a tela embaixo precisa de `navClearance` de folga no fim — o `AppShell` faz isso aumentando a área segura, então nenhuma tela precisa saber da roda. O `ClippoScreenGround` põe essa área segura como espaço no fim da rolagem (a lista passa por trás da roda até a base da tela), não como corte. Com o teclado aberto a roda some, a folga também, e só a tela encolhe para o teclado (o `AppShell` não). Desde 11/11/2026. Baseado no protótipo v2, adotado em 20/10/2026.
- **`ClippoSvgIcon(name, color, size)`** — desenha um SVG de `assets/icons/`. Passe só o nome, sem pasta nem extensão. Para os ícones dos controles (voltar, olho, ✓), use o `ClippoIcon`, que desenha em código e não depende de asset.
- **`ClippoIcon(shape, size, color)`** — apoio dos componentes: chevron, olho, olho cortado e ✓ desenhados em código na grade de 24, com os traços dos SVGs da marca. Telas não usam direto.

**Gravação** (ignoram o tema, sempre sobre a câmera ou o preto; adotados em 29/10/2026 🟡 até a gravação ser redesenhada na C):

- **`ClippoRecordButton(caption, onPressed)`** — círculo `recordButton` em `wine` (pressionado `wineDeep`) com o ícone `capture` em `onWine` (`recordIcon`), anel `recordRing` em `captureRecordRing`; legenda em `label` / `captureTextMuted` `spaceM` abaixo. A legenda é o rótulo de acessibilidade.
- **`ClippoCaptureChip(label, selected, onPressed)`** — pílula de altura `captureChip` (toque `minTouchTarget`), texto `label`. Não selecionado: `captureChip` com borda 1,5 em `captureChipBorder`, texto `onWine`. Selecionado: `peach`, texto `onPeach`. A troca anima em `focus`. Semântica com o estado "selecionado". **`ClippoCaptureChip.themed`** (12/11/2026): o mesmo chip fora da câmera ("Confirme a sessão"), seguindo o tema: selecionado em `primary` / `onPrimary`, senão `surface` com borda `outline` e texto `text`.
- **`ClippoPulseDot()`** — ponto `pulseDot` em `peach` que acende e apaga num ciclo de `standbyPulse` (de 45 % a 100 %). Era `wine` até 10/11/2026; vinho sobre o preto tem contraste de ~1,9:1 e sumia no sol. Parado com "reduzir movimento". Semântica "Detecção do gesto ligada".
- **`ClippoCaptureToast(title, detail?, success)`** — aviso centralizado: círculo `check` em `peach` com ✓ em `onPeach` (só quando `success`), título em `titleS` / `onWine`, detalhe em `label` / `captureTextMuted`. Região viva para o leitor de tela. Sem fundo nem tarja.
- **`ClippoGhostButton(label, onPressed)`** — pílula contornada de altura `buttonHeight`, borda 1,5 em `captureGhostBorder`, texto `button` em `onWine` a 85 %. Ação que desfaz sobre o preto ("Cancelar gravação"); a ação principal ao lado é o `ClippoPrimaryButton.onWine`.

Para ver todos os componentes nos dois temas: catálogo do app › **Componentes** (`app/lib/dev/component_gallery.dart`), com botão para trocar o tema.

🟡 **Componentes das telas internas que ainda faltam** (cabeçalho de impacto da Sessão, linha de highlight, chips fora da gravação, switch, estatísticas): desenhe na direção C, nesta pasta, seguindo a seção 5. Card de sessão, avatares, a roda de navegação e os componentes da gravação já estão prontos. A especificação antiga (direção v1) está no histórico do Git, no `docs/04-design-system.md` do commit `51247d6`, só para consulta.

---

### Avisos

Três lugares, cada um para uma coisa:

- **Resultado de uma ação** ("Pedido enviado.", "Lance apagado.", erro do servidor numa ação): `showClippoMessage`, no rodapé. Nunca uma linha no topo da lista.
- **Erro de formulário**: embaixo do campo (`ClippoTextField.errorText`), e o erro geral embaixo do botão de enviar.
- **Gravação**: `ClippoCaptureToast` sobre o preto, porque a pessoa está longe do celular.

Um estado que continua valendo (sem internet, lista que não carregou) não é aviso: fica na própria tela, no lugar do conteúdo.

## 5. Como criar um componente no padrão Clippo

1. **Procure antes de criar.** Veja se um componente de `app/lib/core/widgets/` já resolve, talvez com um parâmetro a mais. Componente novo só quando nenhum serve.
2. **Só tokens.** Cores de `ClippoColors` (via `Theme.of(context).extension<ClippoColors>()`), textos de `ClippoText`, espaços de `ClippoSpace`, raios de `ClippoRadius`, tamanhos de `ClippoSize`, animações de `ClippoMotion`. Precisa de um valor que não existe? Adicione o token em `clippo_tokens.dart` e na tabela deste arquivo no mesmo PR.
3. **Siga as formas.** Tudo que se toca é redondo (`radiusPill`); blocos de conteúdo e campos usam `radiusField`. Sem sombra, vidro ou desfoque. Área de toque de pelo menos 48 dp (`minTouchTarget`).
4. **Siga a tipografia.** Anton só para o título da tela e para a marca. Todo o resto em Archivo, com os estilos da tabela.
5. **Use `accent` para o destaque desenhado** (pêssego no escuro, vinho no claro). Nunca pêssego como texto no claro nem vinho como texto no escuro.
6. **Dois temas, sempre.** Abra o componente nos dois modos antes do PR.
7. **Estados.** Desenhe repouso, pressionado, desabilitado (45 % de opacidade), foco e erro quando fizerem sentido.
8. **Acessibilidade.** Rótulo de semântica em todo botão só com ícone; erro nunca só pela cor; nada corta com a fonte do sistema a 130 %.
9. **Um arquivo por componente**, nome `Clippo<Nome>`, em `app/lib/core/widgets/`, com um comentário de uma linha dizendo quando usar.
10. **Registre.** Adicione o componente à lista "Componentes" deste arquivo e à galeria `app/lib/dev/component_gallery.dart` (aberta pelo catálogo `screen_catalog.dart`), e escreva um teste em `app/test/core_widgets_test.dart`.

### Regras

- Um título em Anton por tela; Anton nunca em botão, rótulo ou texto corrido.
- Todo controle é redondo (`radiusPill`); campos usam `radiusField`. Sem canto reto em botão.
- Sem sombras, vidro ou desfoque. O único degradê é o do `ClippoScreenGround`.
- `peach` nunca como texto sobre fundo claro; vinho nunca como texto no escuro (use `accent`).
- Sem indicadores decorativos (REC, relógio, contadores) fora da gravação.
- Preto puro (`captureBackground`) na gravação, nunca cinza escuro.
- Lista vertical para sessões e highlights, sem grade estilo Instagram.
- Textos da interface em PT-BR, na voz da seção 2.

### Acessibilidade

- Texto normal com contraste ≥ **4,5:1**; texto grande (24 dp ou mais), ícones, bordas de controle e anel de foco ≥ **3:1**, nos dois temas.
- Alvos de toque ≥ **48 dp**, mesmo quando o desenho é menor (o círculo de voltar tem 44 dp desenhados dentro de 48 de toque).
- Ícone sem texto tem rótulo de acessibilidade.
- Cor nunca é o único sinal (erro sempre com texto).
- Layouts aguentam fonte do sistema **130 %** maior sem cortar.

---

## 6. Checklist de tela nova

Confira antes de abrir o PR. Se algum item não fecha, converse com o grupo antes de inventar.

**Antes de começar**
- [ ] A tela está descrita em [produto.md › Telas](produto.md#4-telas) (objetivo, conteúdo, estados, navegação)? Se não, adicione lá primeiro.
- [ ] Ela atrapalha o fluxo da demo (Início → Gravar → gesto → Sessão)? Se sim, repense.
- [ ] Depende de alguma decisão 🟡? Leve ao grupo ou implemente de forma fácil de mudar.

**Visual**
- [ ] Montada com os componentes de `core/widgets/` sobre `ClippoScreenGround`; nenhum valor visual fora de `clippo_tokens.dart`.
- [ ] Um título `ClippoScreenTitle` e no máximo um botão primário; ações empilhadas no rodapé.
- [ ] Olhada nos **dois temas** (Configurações do Android › Tela › Tema escuro).

**Estados**
- [ ] Carregando, vazio (título + frase + ação), erro (frase curta + "Tentar de novo").
- [ ] Sem internet, se depende de dados remotos; sem permissão, se usa câmera ou localização.

**Texto**
- [ ] Segue a [voz](#2-voz-e-texto) e o microcopy; nomes no código em inglês, conforme o [glossário](#glossário).

**Acessibilidade**
- [ ] Alvos ≥ 48 dp, rótulos em botões só com ícone, nada corta com fonte a 130 %, erro não depende só da cor.

**Entrega**
- [ ] Tela adicionada ao catálogo `app/lib/dev/screen_catalog.dart`.
- [ ] Prints nos dois temas no PR.
- [ ] Criou token, componente ou regra nova? Atualizou este arquivo no mesmo PR.

---

## 7. Referências no Claude

- **Canvas das telas de onboarding (direção C)**, modo escuro e claro, clicáveis: <https://claude.ai/artifact/2VkZueZGbU3aH1TjV4M4xR>
- **Design system Clippo (direção C)**: <https://claude.ai/artifact/KigMEoe5UvsGj6z1giwUqa>

Se o canvas ou o design system mudarem, atualize este arquivo e `clippo_tokens.dart` no mesmo PR.

**Histórico** (direções anteriores, só para consulta):
- Manual de marca: <https://claude.ai/artifact/EjgsyTa3QHeP5XYYSgmhy4>
- Prompt de telas usado no Claude Design: <https://claude.ai/artifact/88Vp7qT43DokfXh7xS1qED>
- Protótipo v1 no Claude Design: <https://claude.ai/design/p/bdc6b3ae-9e35-41cb-a4f8-39dccd78d8d5?file=Clippo.dc.html>
- Protótipo v2 ("o lance é o herói", com a navegação em roda): <https://claude.ai/artifact/YKoWepb8PufB6XN6rwfBkq>
- Os arquivos dos protótipos v1 e v2 (HTML, capturas, `radial_nav.dart`) estão no Git, na pasta `docs/` do commit `51247d6`.
