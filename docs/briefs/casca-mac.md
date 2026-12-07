# Brief: casca de Mac do Review

Escrito em 07/12/2026 pelo coordenador do Review. Decisão do Gui, porque a casca é comum com a Oficina (CLAUDE.md, "Base comum com a Oficina").

Critério do Gui (07/12): vence o caminho que entrega o melhor resultado final, mesmo que custe mais código.

## O que a casca precisa entregar

- App de Mac que pareça e se comporte como app de Mac: janela, barra lateral, menus, atalhos, arrastar e soltar, abrir com, Quick Look.
- Tudo local, sem conta e sem envio de documento.
- Motores reais onde o conceito simula: senha AES-256, tarja que apaga o conteúdo de verdade, OCR pesquisável, compressão.
- Base que a Oficina (imagem, vídeo e compactado em lote) também use.
- Compilar e testar pelo Remote Control no Mac, como os outros apps nativos da casa.

## As três opções

### A) SwiftUI nativo, com PDFKit e motores locais (recomendada)

- Interface em SwiftUI, com AppKit onde precisar. É o padrão da casa: BFO, Uai, Nó e Maré já são Swift, com Xcode pelo Remote Control (painel-gestao.md, "Apps nativos e o Mac").
- PDFKit e Core Graphics dão de graça a visualização, miniaturas, reordenar, girar, recortar, mesclar, dividir, anotar, assinar e formulários.
- OCR pelo Vision da Apple, local e com português, sem empacotar o Tesseract. A camada de texto invisível sai pelo Core Graphics.
- Senha AES-256 e otimização pelo qpdf (licença Apache 2.0), empacotado dentro do app.
- Tarja de verdade: o PDFKit sozinho não apaga o texto embaixo da tarja. Caminho seguro é transformar a área tarjada em imagem e reescrever a página sem o texto daquela área, com conferência por reextração. Merece brief próprio e revisão de outra família.
- Para a Oficina, o mesmo lado nativo serve: ImageIO e AVFoundation cobrem boa parte de imagem e vídeo.
- Do conceito, vêm a lista de ferramentas e o escopo (README), a lógica do parser de intervalos, o desenho do diff e os casos de teste, reescritos em Swift. Os motores em pdf-lib não vêm, porque são JavaScript.
- Custo: mais código no começo, porque nada da interface ou dos motores do conceito roda direto.

### B) Tauri 2, com interface web e núcleo em Rust

- Reaproveita os motores em pdf-lib e pdfjs-dist e os 15 testes quase como estão.
- Usa o WebKit do próprio Mac, então o app fica leve (na casa de 57 MB contra 323 MB do Electron, numa medição de julho de 2026).
- A aparência de Mac é imitada em HTML: menus, atalhos e arrastar e soltar funcionam, mas o comportamento fino (barra lateral, Quick Look, abrir com) pede trabalho extra e nunca fica igual.
- Senha, tarja, OCR e compressão continuam precisando de binários locais (sidecar), com assinatura e sandbox a cuidar. O OCR do Vision só por ponte em Rust.
- Seria o primeiro app da casa fora de Swift, com outro jeito de compilar e testar.

### C) Electron

- Mesmo reaproveitamento do Tauri, com Node no lugar de Rust e o ecossistema mais maduro.
- App pesado (Chromium inteiro dentro, na casa de 300 MB), com aparência de Mac ainda mais distante.
- Não há ganho sobre o Tauri para um app só de Mac.

## Licenças que pesam em qualquer opção

- PyMuPDF e Ghostscript, citados no README do conceito, são AGPL. Para app distribuído, isso obriga a abrir o código do app inteiro ou comprar licença. Ficam fora até o Gui decidir sobre distribuição.
- qpdf (Apache 2.0) e as bibliotecas da Apple não têm esse problema.
- LibreOffice (Office para PDF) pesa centenas de MB. Fica para depois da primeira versão.

## Recomendação

A) SwiftUI nativo. É o que entrega o app de Mac de verdade, segue o jeito que a casa já compila e testa, dá OCR melhor sem empacotar nada, e serve igual para a Oficina. O conceito entra como especificação e banco de casos de teste, e a interface nova vem do projeto de chats.

## Pergunta ao Gui

Qual casca vale para o Review e para a Oficina?
A) SwiftUI nativo (recomendada)
B) Tauri 2
C) Electron

## Fontes

- Tauri, distribuição na App Store: https://v2.tauri.app/distribute/app-store/
- Comparação Tauri e Electron (julho de 2026): https://betterstack.com/community/guides/scaling-nodejs/tauri-vs-electron-vs-deno-vs-electrobun/
- README do conceito: https://github.com/guilhermebayara/review-concepts/blob/main/README.md
