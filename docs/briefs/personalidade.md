# Brief: personalidade visual do Review

Escrito em 07/12/2026 pelo coordenador do Review, a partir da decisão do Gui no projeto de chats. Serve a quem for construir a interface sobre a fundação SwiftUI (macOS 27 no mínimo).

- Artefato: https://claude.ai/artifact/Cjhgx19GhZw3PnUi5DQWHD
- Artboard de referência: "Prova gráfica · rodada 3, painéis" (no índice do canvas ele ainda se chama "Prova gráfica · rodada 2"; é o arquivo project/Prova.dc.html), com o botão "a) Ficha técnica" ligado.
- Base: artboard "A · Documento no centro" (project/Main.dc.html).
- Descartado: artboard "Carimbo (não seguiu)".

## Decisão do Gui (texto dele)

Personalidade do Review (07/12/2026)
Link: https://claude.ai/artifact/Cjhgx19GhZw3PnUi5DQWHD (artboard "Prova gráfica · rodada 3, painéis")
Decisão: o Review tem a personalidade de prova gráfica, a mesa do revisor, em versão não literal. Fica sobre a base A "Documento no centro", segue os padrões do macOS 27 e desenvolve interface própria, como o Uai e o BFO.

* Cor: o marinho continua como cor-chave. O ciano de registro é o acento do território, usado só em marcas, na identidade e nos momentos de conclusão. O âmbar continua só para privacidade.
* Página: quatro cantos em ciano um pouco fora da folha e uma grade leve na mesa. Tudo pode ser escondido por um botão na barra (atalho ⌥⌘M). O número da anotação em ciano fica na margem.
* Painéis, na versão ficha técnica:
   * Ficha do PDF no topo das Ferramentas (formato, páginas, tamanho, texto, fontes, versão).
   * Seções numeradas de 01 a 04, com fio.
   * Detalhes em fonte mono.
   * Miniaturas numeradas em mono, com cantos na página selecionada.
* Momento de conclusão: selo discreto "Conferido" com a mira, ao aplicar uma ferramenta, cobrir dados ou terminar um lote.
* Relação com o Preview: parente reconhecível, pela lupa.
* Ícone: Mira (lupa com traços de registro) na lista curta. Ainda é básico e precisa de um estudo próprio.
* Descartados: o território do carimbo (artboard "Carimbo (não seguiu)") e as marcas literais de gráfica (barra de cor, linha técnica, miras em volta da página).
Em aberto: o ícone, e o que a Oficina herda dessa personalidade.

## Medidas tiradas do artboard

Os valores abaixo vêm do código do artboard e são os tokens em SwiftUI (App/Visual/Cores.swift). A casca é desenhada pelo app, como no BFO e no Uai: barra lateral, linha do topo, painel de Ferramentas e cápsulas usam estas cores, e não o material do sistema. O Gui pediu isso em 07/12, ao ver a primeira versão com cara de Mac padrão demais. Os menus continuam do sistema, e o marinho chega aos controles dele como cor de destaque.

### Cores

| Papel | Claro | Escuro | Uso |
|---|---|---|---|
| Marinho, chave | #1B48B0 (texto e ícone), #2456C8 (preenchido) | #9DB9FF (texto e ícone), #2F62D9 (preenchido) | Botão principal, seleção, ícones da barra lateral, controles ligados |
| Marinho, fundo de seleção | rgba(36,86,200,.13) | rgba(110,150,255,.2) | Linha e aba selecionadas, quadro de estimativa |
| Ciano de registro, traço | #1AA3D0 | #3FB4DC | Cantos da página, mira, cantos da miniatura, círculo da anotação |
| Ciano de registro, texto | #08789C | #5CCBEE | Números das seções, número da anotação |
| Âmbar, texto | #7A4800 | #F2B95C | Só privacidade: botão do escudo, etiquetas de dado pessoal |
| Âmbar, fundo | rgba(224,150,0,.18) | rgba(240,170,40,.16) | Etiquetas de tipo (CPF, e-mail) |
| Verde floresta, chapa | #24493F a #0C1F1B (degradê) | #16241F a #050A09 (degradê) | Ícone do app (07/12, docs/briefs/icone.md). Ainda sem papel na interface e sem token em Cores.swift |
| Verde floresta, linhas | #2F5C50 (chapa), #3A7363 (ampliadas) | #1F3630 (chapa), #2A5247 (ampliadas) | Retícula do ícone |
| Mesa | #DCDAD5 | #151514 | Fundo atrás da página |
| Grade da mesa | rgba(0,0,0,.045) | rgba(255,255,255,.035) | Linhas de 1 px a cada 24 px |
| Painel lateral | #EBE9E5 | #292826 | Barra lateral e Ferramentas |
| Cartão | #FFFFFF | #33322F | Ficha do PDF, campos, cartões do fluxo |

O ciano nunca vira cor de botão, de seleção ou de texto corrido. Se aparecer fora de marca, identidade ou conclusão, é defeito.

O verde floresta entrou na paleta pelo ícone Lente (Gui, 07/12). O marinho e o ciano da interface não mudam. Onde o verde aparece dentro do app fica para decisão do Gui.

### Página e mesa

- A página fica centrada na mesa, com sombra leve (0 2 14 px, 24% de preto) e raio de 2 px.
- Cantos: quatro cantoneiras em L de 22 px de lado, traço de 1,5 px em ciano, deslocadas 14 px para fora da folha em cada canto.
- Grade: linhas de 1 px a cada 24 px sobre a mesa, só com as marcas ligadas.
- Número da anotação: círculo de 16 px, borda de 1,5 px em ciano, número em 10 px negrito, na margem esquerda, 30 px para fora da folha, na altura do trecho anotado.
- Botão na barra: ícone da mira dentro do grupo de zoom e busca, com estado ligado (fundo de seleção marinho) e desligado. Atalho ⌥⌘M. Desligar esconde os cantos e a grade juntos; o número da anotação continua. Ligado é o padrão.

### Painéis, versão ficha técnica

- Ficha do PDF: logo abaixo do título "Ferramentas" e da busca. Cartão com raio de 10 px e borda fina, grade de três colunas e duas linhas: Formato, Páginas, Tamanho, Texto, Fontes, Versão. Rótulo em 10 px, caixa alta, espaçamento de .08em, cor terciária; valor em mono de 11,5 px.
- Seções: títulos em 10 px, caixa alta, espaçamento de .09em. O número (01 a 04) vem antes, em mono e em ciano, e um fio de 1 px na cor da linha preenche o resto da largura. No artboard: 01 Organizar páginas, 02 Assinar e preencher, 03 Proteger, 04 Otimizar e conferir.
- Detalhes: a descrição curta de cada ferramenta (por exemplo "juntar arquivos") em mono de 10,5 px. O nome da ferramenta continua na fonte do sistema.
- Miniaturas: duas colunas na barra lateral, número abaixo em mono com dois dígitos (01, 02). A página selecionada ganha cantoneiras de 10 px e traço de 1,5 px em ciano, 6 px para fora, no lugar do contorno de seleção.
- Na barra do documento, a linha de detalhe ("p. 03/12 · A4 · 2,4 MB") também vai em mono.
- A versão "b) Folhas na mesa" do mesmo artboard não seguiu.

### Selo "Conferido"

- Cápsula de vidro no canto inferior direito da mesa, 18 px das bordas, raio de 14 px.
- Mira de 22 px em ciano à esquerda, traço de 1,3 px. Ao lado, "Conferido" em seminegrito e uma linha secundária com o resultado e o caminho de volta (por exemplo "Numeração em 11 páginas · ⌘Z desfaz", "6 dados cobertos · 3 itens limpos").
- No lote, o título vira a contagem em mono: "48/48 conferidos", com o ganho abaixo ("115 MB viraram 29 MB · em Prontos").
- Entra subindo 8 px com fade em 0,3 s. Com Reduzir Movimento ligado no Mac, só o fade.
- Aparece ao aplicar uma ferramenta, ao cobrir dados e ao terminar um lote.

### Identidade

- Mira: círculo de raio 6,5 em caixa de 24, com cruz de ponta a ponta. Na barra lateral, mira de 18 px em ciano ao lado de "Review" em 15 px negrito.
- A lupa é o parentesco com o Preview. O ícone do app é a Lente, decidida em 07/12 (docs/briefs/icone.md).

## Em aberto, sem decisão

- O que a Oficina herda desta personalidade. A base comum (casca de Mac, adaptador de arquivos, visual) não muda por este brief.

## O que não entra

- Carimbo, tinta, rotação e qualquer selo grande (o artboard ainda tem o estilo .stamp no código, sem uso).
- Marcas literais de gráfica: barra de cor, linha técnica, miras ou cruz em volta da página.
