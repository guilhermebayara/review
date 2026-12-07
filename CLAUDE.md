# Review

App de Mac para tarefas com PDF, em português e local: organizar, editar e assinar, converter e otimizar, revisar e proteger. Só PDF. Imagem, vídeo e compactado em lote são da Oficina (guilhermebayara/oficinateste), outro app.

As regras comuns estão em https://github.com/guilhermebayara/gestao (painel-gestao.md e ferramentas.md). As regras deste repositório valem sobre as de lá.

## Base comum com a Oficina (Gui, 07/12)

Review e Oficina são apps separados com base comum: casca de Mac, adaptador de arquivos e visual. Juntar os dois, ou mudar o que é comum, só com o Gui.

## De onde parte

- Conceito em guilhermebayara/review-concepts (local em ~/Developer/review-concepts): bancada web em Vite e React com 13 ferramentas em 4 categorias, motores em pdf-lib e pdfjs-dist, adaptadores de arquivo e de motor nativo separados da interface. O README de lá descreve cada ferramenta e o motor alvo no Mac.
- Este repo (local em ~/Developer/review) é o oficial, com estrutura nova. Do conceito vêm só o escopo, a lógica e os casos de teste, reescritos em Swift (docs/decisoes.md, 07/12).
- Casca de Mac: SwiftUI nativo, comum com a Oficina (docs/briefs/casca-mac.md). O código segue o molde do BFO: módulos no Package.swift, app pelo XcodeGen (README.md).

## Fluxo

- Branch de homologação: `homologacao`. Cada trabalho nasce dela em `tst-<assunto>`, abre PR com squash para a homologação e para. O merge é do Gui. Produção (`main`) por fast-forward em rodadas. Nunca force push.
- O PR traz o relatório com a tabela "O quê | Onde ver", com endereços completos.
- Senha de PDF, tarja e metadados são caso de erro caro que não aparece na tela: pede o par de olhos de outra família (painel-gestao.md do gestao), com o prompt em docs/revisoes/<assunto>.md.
- Cada achado é pesado pela seção "Peso de cada achado" do painel-gestao.md: ação imediata, trava o que vem depois, espera.
- Compilar, rodar e testar no Mac: sessão do Claude Code pelo Remote Control, que o Gui inicia com `claude rc` na pasta do repo.

## Onde fica cada coisa

- Painel: docs/painel.md (situação, decisões que pesam agora, pendências do Gui, a construir). Abaixo de uns 8 KB, sem histórico.
- Decisões: docs/decisoes.md. Item grande ganha brief em docs/briefs/.
- O Linear está em teste e só leitura desde 07/12: nenhuma issue nova.

## Escrita

- Sempre em português. Sem travessão, sem a construção "não é x, é y", sem grupos de três para dar ritmo, nas respostas, nos documentos, nos commits e nos PRs. Texto que o Gui escreveu fica como ele escreveu.
- Segredos, tokens e e-mails de verdade nunca entram em repositório, commit, log ou relatório.
