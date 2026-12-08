# Decisões: Review

O que foi decidido e não está no "a construir" do painel. Item grande ganha brief em docs/briefs/.

## 07/12/2026

- Review vem antes da Oficina (Gui).
- O oficial começa no repo review, com estrutura nova. Do review-concepts vem só o que servir, junto com os testes. Critério do Gui: o caminho que entrega o melhor resultado final, mesmo que custe mais código.
- Interface nova, a partir de um conceito visual que o Gui traz do projeto de chats. O visual do conceito, feito no Antigravity, fica só como referência de escopo.
- Casca de Mac: SwiftUI nativo, com PDFKit e motores locais, para o Review e para a Oficina (Gui, pelo brief docs/briefs/casca-mac.md). Do conceito vêm o escopo, a lógica do parser de intervalos, o desenho do diff e os casos de teste, reescritos em Swift.
- Escopo além das 13 ferramentas do conceito (Gui, depois de comparar com PDF Expert, UPDF, PDFgear, Acrobat e Pré-Visualização): leitor com anotação básica, lote e automação, privacidade automática com opção de desligar. Os três estão no "a construir".
- Editar o texto que já existe no PDF continua fora, como no conceito.
- O Review pede macOS 27 no mínimo, a versão do Mac do Gui (Gui). A fundação tinha herdado 26 do molde do BFO.
- Personalidade visual do Review: prova gráfica, a mesa do revisor, em versão não literal, sobre a base A "Documento no centro", nos padrões do macOS 27 e com interface própria (Gui, artefato https://claude.ai/artifact/Cjhgx19GhZw3PnUi5DQWHD, artboard "Prova gráfica · rodada 3, painéis"). Marinho como cor-chave, ciano de registro só em marcas, identidade e conclusão, âmbar só para privacidade. Detalhes e medidas em docs/briefs/personalidade.md. Descartados o carimbo e as marcas literais de gráfica. Em aberto: o ícone, com estudo próprio, e o que a Oficina herda.
- Casca desenhada pelo app, com identidade própria dentro do universo do Mac, no caminho do BFO e do Uai, no lugar do material do sistema (Gui, 07/12, ao ver a primeira versão da interface no PR 9). Barra lateral, linha do topo, painel de Ferramentas e cápsulas seguem as cores do artboard; os menus continuam do sistema. Texto dele: "gosto de ter cara de mac e da conexao, mas tanto o conceito quanto os outros apps nativos (bfo e uai, concietos do nó, o maré, usam identidade própria dentro do universo do mac. o conceito apresenta isso bem".
- Review e Oficina bilíngues, inglês e português do Brasil, seguindo o idioma do sistema; num Mac em outro idioma, inglês (Gui, 07/12, depois do merge do PR 9). Vale para os dois apps, por ser base comum. Texto dele: "estamos priorizando portugues em tudo. mas acho que eles devem ser bilingues. meu mac é em inglês". Cobre interface, menus, dicas, rótulos de acessibilidade e mensagens das regras. Documentação, commits, PRs e relatórios continuam em português. Como fica no código: CLAUDE.md, seção "Idiomas do app".
- Ícone do Review: Lente, uma chapa de alumínio anodizado verde floresta com retícula tom sobre tom e uma lente que amplia as linhas, com um fio de azul fora de registro (Gui, 07/12, artefato https://claude.ai/artifact/BGHCZPPaMUuDCRYigekDex#artboard-Lente). O verde floresta passa a fazer parte da paleta do Review; o marinho e o ciano da interface não mudam. Glifo da barra de menus review.lente.svg. Cores, camadas e pendências em docs/briefs/icone.md; o pacote do Icon Composer está em App/AppIcon.icon.
- O Review Debug tem ícone próprio, como no Uai: a Lente com aro e faixa "DEBUG" na frente, em App/AppIconDebug.icon (Gui, 07/12).

## 08/12/2026

- Versão atual do Review: 0.4.0, uma MENOR por rodada já feita (fundação, interface, bilíngue, ícone), pela regra de versões do gestao (painel-gestao.md, "Versões") (Gui). O app fica em 0.x até entrar no uso diário. A versão está em MARKETING_VERSION no project.yml.
- Série de nomes das versões MAIORES: termos de gráfica e prova, como Prelo, Fotolito, Clichê e Registro (Gui). Só a MAIOR ganha nome, então o primeiro sai no 1.0, escolhido com o Gui na hora.
- O Review mantém um changelog em CHANGELOG.md, na raiz, com uma entrada por versão (Gui). Cada rodada de produção atualiza o changelog junto com a versão no project.yml.

## Para depois (backlog)

- Leitor completo, com biblioteca e busca entre arquivos (Gui, 07/12).
- Assinatura com certificado digital ICP-Brasil e verificação de assinaturas recebidas. Não é necessidade agora (Gui, 07/12).
