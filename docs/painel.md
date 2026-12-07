# Painel: Review

Quem escreve aqui é o coordenador do Review. Regras em CLAUDE.md.
Atualizado: 07/12/2026, 14h45 (casca de Mac escolhida).

## Situação

- Entrou como produto em 07/12 (código REV no projetos.md do gestao).
- Repo oficial vazio. Conceito em guilhermebayara/review-concepts, feito no Antigravity em 06/12.
- Avaliação do conceito (07/12): os motores de organizar e editar em pdf-lib, o parser de intervalos e o diff funcionam, com 15 testes passando. A tarja é só visual, senha, OCR e Office são simulados, e o projeto traz restos do AI Studio (Gemini e Express).

## Decisões que pesam agora

- Só PDF. Review e Oficina são apps separados com base comum (casca de Mac, adaptador de arquivos, visual); juntar só com o Gui (07/12).
- Local, sem conta e sem envio de documento para fora.
- Review antes da Oficina; estrutura nova no review, trazendo do conceito só o que servir; interface nova vinda do projeto de chats (07/12, docs/decisoes.md).
- Casca de Mac: SwiftUI nativo, comum com a Oficina (07/12, docs/briefs/casca-mac.md).

## Pendências do Gui

- Trazer do projeto de chats o conceito visual do Review.
- Levar ao coordenador da Oficina que a casca comum é SwiftUI nativo.

## A construir

1. Fundação: projeto SwiftUI, com o que servir do conceito e os testes.
2. Recorte da primeira versão: quais das 13 ferramentas entram primeiro.
3. Tarja de verdade e senha: brief próprio e revisão de outra família.
