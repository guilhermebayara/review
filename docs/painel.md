# Painel: Review

Quem escreve aqui é o coordenador do Review. Regras em CLAUDE.md.
Atualizado: 10/12/2026 (comparação de texto e terceira revisão do leitor).

## Situação

- Versão 0.4.0 (08/12). Próxima rodada com funcionalidade nova sobe a MENOR; só conserto sobe a CORREÇÃO.
- Entrou como produto em 07/12 (código REV no projetos.md do gestao).
- Fundação na homologação (PR 4): pacote de módulos com o intervalo de páginas em Swift e 14 testes, e o app mínimo pelo XcodeGen, no molde do BFO. Compilou limpa no Mac em 07/12, com os 14 testes passando.
- Conceito em guilhermebayara/review-concepts, feito no Antigravity em 06/12.
- Comparação de texto em Swift na homologação (10/12, PR 19): Myers em espaço linear, sem limite de linhas, feita pelo Codex a partir de docs/revisoes/diff-em-swift.md e conferida pelo Claude, com 64 testes passando.
- Leitor e ficha 0.4.0: a terceira revisão de outra família (docs/revisoes/leitor-0-4.md, 10/12) deu ok em sete itens e dúvida no item 4, sobre o commit cdc6b52 da branch tst-correcoes-leitor, que ainda está só no Mac do Gui. Entra por PR quando a branch subir.
- Avaliação do conceito (07/12): os motores de organizar e editar em pdf-lib, o parser de intervalos e o diff funcionam, com 15 testes passando. A tarja é só visual, senha, OCR e Office são simulados, e o projeto traz restos do AI Studio (Gemini e Express).

## Decisões que pesam agora

- Só PDF. Review e Oficina são apps separados com base comum (casca de Mac, adaptador de arquivos, visual); juntar só com o Gui (07/12).
- Local, sem conta e sem envio de documento para fora.
- Review antes da Oficina; estrutura nova no review, trazendo do conceito só o que servir; interface nova vinda do projeto de chats (07/12, docs/decisoes.md).
- Personalidade visual: prova gráfica não literal sobre a base A "Documento no centro" (07/12, docs/briefs/personalidade.md). Herança da Oficina em aberto.
- Ícone Lente, verde floresta com lente e retícula; o verde entra na paleta, marinho e ciano seguem; o Review Debug tem variante com faixa DEBUG, como no Uai (07/12, docs/briefs/icone.md).
- Casca de Mac: SwiftUI nativo, comum com a Oficina (07/12, docs/briefs/casca-mac.md), com macOS 27 no mínimo (07/12, docs/decisoes.md).
- Bilíngue, inglês e português do Brasil, pelo idioma do sistema, no Review e na Oficina (07/12, docs/decisoes.md).
- Escopo ampliado além das 13 ferramentas: leitor com anotação, lote e automação, privacidade automática (07/12, docs/decisoes.md).
- Versões pela regra do gestao, 0.x até o uso diário; nomes só na MAIOR, da série de termos de gráfica e prova (Prelo, Fotolito, Clichê, Registro), o primeiro no 1.0 (08/12, docs/decisoes.md).

## Pendências do Gui

- Ícone Lente, o que só dá para ver no Mac (docs/briefs/icone.md): validar o glifo no SF Symbols; ver no Icon Composer se o vidro do sistema dispensa a camada 6_brilho; o modo transparente sobre um papel de parede real; o ícone ao lado do BFO, do Uai e do Nó no Dock.
- Decidir o que a Oficina herda da personalidade do Review.
- Levar ao coordenador da Oficina que a casca comum é SwiftUI nativo e bilíngue.

## A construir

1. Interface do Review sobre a fundação SwiftUI (macOS 27 no mínimo), com a personalidade do docs/briefs/personalidade.md: janela com barra lateral de miniaturas, documento na mesa, painel de Ferramentas com a ficha do PDF, botão das marcas (⌥⌘M) e selo "Conferido". A ficha do PDF ganha uma visão completa, aberta a partir do cartão: fontes, camadas, formulários, assinaturas e se há JavaScript. Ideia vinda do Stirling-PDF (github.com/Stirling-Tools/Stirling-PDF), sem código de lá: é Java sobre PDFBox e parte das versões tem licença comercial.
2. Recorte da primeira versão: quais das 13 ferramentas entram primeiro. Somam-se itens pequenos: inserir página em branco, extrair páginas, sumário e marcadores, texto e imagem por cima da página, digitalizar pelo iPhone com a Câmera de Continuidade.
3. Tarja de verdade e senha: brief próprio e revisão de outra família.
4. Leitor com anotação básica: abrir e ler o PDF, destacar, nota, desenho e comentário, pelo PDFKit.
5. Lote e automação: fluxos encadeados (por exemplo OCR, comprimir e tirar metadados), lote por pasta, Atalhos da Apple e Ações Rápidas no Finder. Sequências de ferramentas salvas com nome, para rodar de novo num arquivo ou num lote. Ideia vinda do Stirling-PDF, sem código de lá.
6. Privacidade automática, com opção de desligar: tarja de dado pessoal brasileiro (CPF, CNPJ, e-mail, telefone) e limpeza do conteúdo escondido (anexos, JavaScript, camadas ocultas). Entra na revisão de outra família junto com a tarja. Do Stirling-PDF, sem código de lá, vêm dois detalhes: a tarja automática acha o dado por padrão de texto e usa a tarja de verdade do item 3, que apaga o conteúdo por baixo; e um comando "Sanitizar" tira num passo só JavaScript, anexos embutidos, links e metadados. Os dois pedem revisão de outra família quando forem construídos.
7. Salvar acrescentando ao fim do arquivo (salvamento incremental): a edição grava só o que mudou depois dos bytes originais, que ficam intactos, e a gravação é atômica, num arquivo temporário trocado pelo original só no fim. Protege assinatura já existente e não deixa PDF pela metade se o app cair. Ideia vinda do PdfCraft (github.com/storytold/pdfcraft, MIT ou Apache), sem código de lá; em Swift, sobre o motor nativo.
8. Miniaturas com tamanho ajustável na barra lateral e busca nos marcadores (sumário do PDF). Ideia vinda do PdfCraft, sem código de lá. Encaixa no item 1 e no 4.
9. Medir travas e quedas do leitor com o corpus de testes do pdf.js (cerca de 983 PDFs públicos difíceis ou quebrados, usados pelo Firefox). Roda só na rodada de QA, por ser teste longo; os testes do dia a dia seguem curtos. Ideia vinda do PdfCraft.
10. Leitor, dois pontos da terceira revisão que esperam: a queda intermitente em PDFTileSurface, vista só fora do app, se confirma ou não com o app completo no Mac e no corpus do item 9; e o PDF de 20 mil páginas leva uns 10 s até a primeira página, fora da linha principal e com a janela respondendo, o que vale olhar quando o leitor for mexido de novo.
