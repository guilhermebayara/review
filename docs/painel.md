# Painel: Review

Quem escreve aqui é o coordenador do Review. Regras em CLAUDE.md.
Atualizado: 07/12/2026 (macOS 27 no mínimo).

## Situação

- Entrou como produto em 07/12 (código REV no projetos.md do gestao).
- Fundação na homologação (PR 4): pacote de módulos com o intervalo de páginas em Swift e 14 testes, e o app mínimo pelo XcodeGen, no molde do BFO. Ainda sem compilar no Mac.
- Conceito em guilhermebayara/review-concepts, feito no Antigravity em 06/12.
- Avaliação do conceito (07/12): os motores de organizar e editar em pdf-lib, o parser de intervalos e o diff funcionam, com 15 testes passando. A tarja é só visual, senha, OCR e Office são simulados, e o projeto traz restos do AI Studio (Gemini e Express).

## Decisões que pesam agora

- Só PDF. Review e Oficina são apps separados com base comum (casca de Mac, adaptador de arquivos, visual); juntar só com o Gui (07/12).
- Local, sem conta e sem envio de documento para fora.
- Review antes da Oficina; estrutura nova no review, trazendo do conceito só o que servir; interface nova vinda do projeto de chats (07/12, docs/decisoes.md).
- Casca de Mac: SwiftUI nativo, comum com a Oficina (07/12, docs/briefs/casca-mac.md), com macOS 27 no mínimo (07/12, docs/decisoes.md).
- Escopo ampliado além das 13 ferramentas: leitor com anotação, lote e automação, privacidade automática (07/12, docs/decisoes.md).

## Pendências do Gui

- Trazer do projeto de chats o conceito visual do Review.
- Levar ao coordenador da Oficina que a casca comum é SwiftUI nativo.
- Abrir a primeira sessão de `claude rc` na pasta do review, para compilar o app no Mac pela primeira vez.

## A construir

1. Recorte da primeira versão: quais das 13 ferramentas entram primeiro. Somam-se itens pequenos: inserir página em branco, extrair páginas, sumário e marcadores, texto e imagem por cima da página, digitalizar pelo iPhone com a Câmera de Continuidade.
2. Tarja de verdade e senha: brief próprio e revisão de outra família.
3. Leitor com anotação básica: abrir e ler o PDF, destacar, nota, desenho e comentário, pelo PDFKit.
4. Lote e automação: fluxos encadeados (por exemplo OCR, comprimir e tirar metadados), lote por pasta, Atalhos da Apple e Ações Rápidas no Finder.
5. Privacidade automática, com opção de desligar: tarja de dado pessoal brasileiro (CPF, CNPJ, e-mail, telefone) e limpeza do conteúdo escondido (anexos, JavaScript, camadas ocultas). Entra na revisão de outra família junto com a tarja.
