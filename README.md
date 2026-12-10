# Review

App de Mac para tarefas com PDF, local e bilíngue: inglês e português do Brasil, pelo idioma do sistema. SwiftUI nativo, com PDFKit e motores locais (docs/briefs/casca-mac.md).

## Onde fica cada coisa

```
App/               o app (SwiftUI), gerado pelo XcodeGen a partir do project.yml
  Janela/          janela do documento, miniaturas e painel de Ferramentas
  Leitor/          o PDF aberto, a mesa (PDFView com as marcas da prova) e a ficha
  Visual/          cores, mira, cantoneiras e selo "Conferido" (docs/briefs/personalidade.md)
  Recursos/        catálogo de recursos, com o marinho como cor de destaque, e o catálogo de
                   textos (Localizable.xcstrings), em português com o inglês ao lado
Fontes/Regras      funções puras, só a biblioteca padrão: intervalo de páginas, textos da ficha,
                   numeração em mono e catálogo das ferramentas, nos dois idiomas (Idioma.swift).
                   Também compara texto linha a linha entre versões de um PDF.
Testes/RegrasTestes  testes do módulo Regras, em Swift Testing
Package.swift      os módulos, de que o app depende
project.yml        o projeto do Xcode, pelo XcodeGen
```

O intervalo de páginas ("1-3, 6, 8-10") é a reescrita em Swift do rangeParser.ts do conceito (guilhermebayara/review-concepts), com as mesmas mensagens, agora também em inglês. Os casos de teste do conceito estão em Testes/RegrasTestes, junto com os cantos que lá faltavam.

## Compilar e testar

Precisa do Xcode e do XcodeGen (`brew install xcodegen`). O projeto do Xcode é gerado e não vai para o Git.

```bash
xcodegen generate
```

```bash
xcodebuild -project Review.xcodeproj -scheme Review -configuration Debug -derivedDataPath build build
```

O Review Debug sai em `build/Build/Products/Debug/Review Debug.app`.

Testes dos módulos, pelo pacote, sem compilar o app (rodam também no Linux):

```bash
swift test --scratch-path build/pacote
```

Testes do leitor no Mac, com o app Debug em português, em inglês e com preferência por alemão:

```bash
xcodebuild -project Review.xcodeproj -scheme Review -derivedDataPath build -destination 'platform=macOS' test
```
