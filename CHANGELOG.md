# Changelog: Review

O que mudou em cada versão, da mais nova para a mais antiga. Numeração MAIOR.MENOR.CORREÇÃO pela regra "Versões" do painel-gestao.md do gestao: MAIOR é mudança de conceito ou de uso e ganha nome da série de gráfica e prova, MENOR é funcionalidade nova numa rodada de produção, CORREÇÃO é só conserto. Antes do uso diário, 0.x.

Cada rodada de produção atualiza este arquivo junto com a versão no project.yml (MARKETING_VERSION).

## 0.4.0 (07/12/2026 a 08/12/2026)

- Ícone Lente: chapa verde floresta com retícula e lente, em App/AppIcon.icon, e variante do Review Debug com faixa DEBUG, em App/AppIconDebug.icon. O verde floresta entra na paleta (PR 11).
- Primeira rodada de produção: a homologação foi para a main em 08/12 (PR 12).
- Ideias registradas no "a construir", sem código de fora: salvamento incremental e miniaturas ajustáveis, do PdfCraft (PR 13); corpus de testes do pdf.js para medir o leitor (PR 14); visão completa da ficha do PDF, sequências salvas e o comando Sanitizar, do Stirling-PDF (PR 15).
- Versão do app passa a 0.4.0, com a série de nomes de gráfica e prova e este changelog (PR 16 e PR 17).

## 0.3.0 (07/12/2026)

- Review bilíngue, inglês e português do Brasil, pelo idioma do sistema; num Mac em outro idioma, inglês. Textos em App/Recursos/Localizable.xcstrings e teste que confere o catálogo nos dois idiomas (PR 10).

## 0.2.0 (07/12/2026)

- Personalidade visual de prova gráfica não literal, base A "Documento no centro", com brief em docs/briefs/personalidade.md (PR 8).
- Primeira interface: janela com barra lateral de miniaturas, documento na mesa, painel de Ferramentas com a ficha do PDF e selo "Conferido", em casca desenhada pelo app no caminho do BFO e do Uai (PR 9).

## 0.1.0 (07/12/2026)

- Entrada na gestão, com CLAUDE.md e painel (PR 2).
- Planejamento: Review antes da Oficina, estrutura nova a partir do conceito e casca de Mac em SwiftUI nativo (PR 3).
- Fundação: pacote de módulos no molde do BFO, intervalo de páginas em Swift com 14 testes e app mínimo pelo XcodeGen (PR 4 e PR 6).
- Escopo além das 13 ferramentas: leitor com anotação, lote e automação, privacidade automática (PR 5).
- macOS 27 no mínimo (PR 7).
