# Brief: ícone do Review, Lente

Escrito em 07/12/2026 pelo coordenador do Review, a partir da decisão do Gui no projeto de chats. Serve a quem mexer no ícone do app ou no glifo da barra de menus.

- Artefato: https://claude.ai/artifact/BGHCZPPaMUuDCRYigekDex#artboard-Lente (as rodadas descartadas ficam no mesmo canvas, à esquerda, para consulta)
- Ícone montado: App/AppIcon.icon (pacote do Icon Composer, icon.json e Assets/ com as camadas SVG) e App/AppIconDebug.icon, a variante do Review Debug
- Referência: docs/icone/referencia_1024.png (render de 1024 px) e docs/icone/fundo.svg (o degradê da chapa, só referência)
- Glifo: docs/icone/review.lente.svg (modelo de símbolo do SF Symbols)

## Decisão do Gui (texto dele)

Ícone do Review: decidido em 07/12/2026, Lente
Link: https://claude.ai/artifact/BGHCZPPaMUuDCRYigekDex#artboard-Lente
Uma chapa de alumínio anodizado verde floresta, puxado para o azul, gravada com uma retícula de linhas finas, tom sobre tom. Sobre ela fica uma lente com armação usinada, que amplia as linhas. Por dentro a lente continua verde. De perto aparece um fio de azul encostado em cada linha, que é a chapa marinho fora de registro. A lupa faz o parentesco com o Preview, e o que ela revela é a prova gráfica. O verde predomina e o azul é um detalhe.
Cores:

* Chapa: degradê `#24493F` → `#0C1F1B`; no escuro, `#16241F` → `#050A09`
* Linhas da chapa: `#2F5C50`; no escuro, `#1F3630`
* Vidro: `#11302A`; no escuro, `#0A1A17`
* Linhas ampliadas: `#3A7363`; no escuro, `#2A5247`
* Azul fora de registro: `#3C6CD8`
* O marinho e o ciano da interface não mudam. O verde floresta passa a fazer parte da paleta do Review a partir do ícone.

Camadas para o Icon Composer, de trás para a frente:

* Fill: o degradê da chapa (fundo.svg serve só de referência)
* Grupo Chapa (vidro desligado, especular ligado, sombra neutra): 0_escovado, 1_linhas
* Grupo Lente (vidro ligado, translucência 20%, especular ligado, sombra neutra): 3_vidro, 4_azul_registro, 5_linhas_ampliadas, 6_brilho (Plus Lighter)
* Grupo Aro (vidro desligado, especular ligado, sombra neutra): 7_aro
* Todas as camadas em modo Normal, menos a indicada.

Glifo da barra de menus: review.lente.svg, um aro com três linhas de retícula na diagonal. Modelo variável Ultralight, Regular e Black.
Pendências:

* Validar o glifo no app SF Symbols. O modelo foi montado à mão.
* Conferir no Icon Composer se o vidro do sistema dispensa a camada 6_brilho.
* Ver o modo transparente sobre um papel de parede real.
* Conferir o ícone ao lado do BFO, do Uai e do Nó no Dock. Não consegui abrir os ícones deles daqui, então a comparação com a suíte só cobriu o Prumo e o Maré.
* Em 16 px o azul some e sobra um disco escuro num quadrado verde. Foi aceito porque o desenho é tom sobre tom.

As rodadas descartadas continuam no mesmo canvas, à esquerda, para consulta.

## Como ficou no repositório

- O pacote App/AppIcon.icon segue o formato do Uai (App/AppIcon.icon no yogurt): icon.json com o fundo, os grupos e as camadas, e as SVG em Assets/. No icon.json o Icon Composer grava os grupos e as camadas da frente para trás (Aro, Lente, Chapa), na ordem inversa da lista do Gui.
- Fundo: degradê vertical, de cima para baixo, com a versão escura em fill-specializations, como no Uai.
- Modo escuro das camadas: as SVG vêm com as cores do claro. As que mudam no escuro (1_linhas, 3_vidro, 5_linhas_ampliadas) ganham uma cor sólida por aparência na própria camada. O 4_azul_registro é o mesmo nos dois modos. O 0_escovado, o 6_brilho e o 7_aro não têm cor escura própria no artefato e ficam como estão.
- Vidro: desligado nas camadas da Chapa e do Aro, ligado nas da Lente. Translucência de 20% só no grupo Lente. Especular ligado e sombra neutra nos três grupos.
- project.yml aponta o ícone por ASSETCATALOG_COMPILER_APPICON_NAME (AppIcon) e CFBundleIconName, como no Uai. O Review Debug usa App/AppIconDebug.icon, como no Uai (Gui, 07/12): a mesma Lente com um grupo Debug na frente, uma camada 8_debug.svg com aro e faixa "DEBUG" em âmbar, chapada (vidro desligado, sem sombra, sem especular, sem translucência). A camada é a 4-debug.svg do Uai, copiada sem mudança, então o âmbar é o da homologação da suíte (#F5B333). Dentro da interface do Review o âmbar continua só para privacidade.
- O icon.json foi escrito à mão a partir do formato do Uai e do Maré. As chaves que eles não usam (cor por camada e Plus Lighter) precisam da conferência no Mac: abrir no Icon Composer e compilar.
- O glifo fica em docs/icone e só entra no catálogo do app (como review.lente.symbolset) depois de validado no SF Symbols. Hoje o Review não tem item na barra de menus.

## Pendências do Gui

As cinco da decisão, acima, continuam com ele. Nenhuma foi decidida aqui.
