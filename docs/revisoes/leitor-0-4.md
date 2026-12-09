# Revisão de outra família: leitor e ficha do PDF (0.4.0)

Escrito em 09/12/2026 pelo coordenador do Review. O código do leitor, da ficha e das regras foi construído pelo Claude (PR 4, 9, 10 e 11) e ainda não teve olhar de outra família. Entra agora, antes da tarja e da senha, para que essas features nasçam sobre uma base conferida.

Linha para o Gui, fora do prompt: Codex · GPT-6.2 Sol · High · revisão de dado pessoal e PDF com senha contra lista fechada, primeira rodada.

---

## Prompt

Você vai revisar o código do Review, um app de Mac para tarefas com PDF, local e bilíngue (inglês e português do Brasil), em SwiftUI com PDFKit. Repositório guilhermebayara/review, branch `homologacao`. Leia antes o CLAUDE.md e o README.md da raiz.

Seu papel é só revisar. Não altere código, não abra PR, não faça commit. Interface, layout, cores e textos de tela não são seus: se um achado depender de decisão de interface, descreva e pare nele.

### Onde olhar

- `App/` (o app): `ReviewApp.swift`, `Comandos.swift`, `Janela/`, `Leitor/`, `Visual/`.
- `Fontes/Regras/` (funções puras, só a biblioteca padrão) e `Testes/RegrasTestes/`.
- `App/Recursos/Localizable.xcstrings` (textos nos dois idiomas, chave em português).

Pode rodar os testes do pacote com `swift test --scratch-path build/pacote`. Se tiver Xcode e XcodeGen, pode compilar o app com os comandos do README. Diga no relatório o que rodou e o resultado.

### Lista fechada

Responda cada item com "ok", "defeito" ou "dúvida", citando arquivo e linha. Não traga achados fora desta lista, salvo travamento ou perda de dado.

1. PDF com senha de abertura. Abrir um PDF trancado não trava o app nem mostra conteúdo, miniatura, texto ou dado da ficha além do tamanho e da versão (ver `FichaDoPDF.ler`, `ModeloDoLeitor`, `Miniaturas`, `MesaPDF`). Confira que nenhum caminho chama `page(at:)`, `string`, `thumbnail` ou `documentRef` antes de checar `isLocked`, e que o aviso de protegido existe nos dois idiomas no catálogo.
2. Arquivo original intocado. O app abre em `DocumentGroup(viewing:)`, só leitura. Confira que nenhum caminho (salvar, autosave, duplicar, fechar a janela, `fileWrapper`) regrava o arquivo do usuário, muda seus bytes ou seus metadados.
3. Nada sai do Mac. Nenhum dado do documento (texto, nome do arquivo, caminho, metadados, autor) vai para rede, `print`, `NSLog`, `Logger`, área de transferência ou arquivo fora do que o usuário pediu. Procure também por `URLSession`, `URL(string:` com endereço de fora e entitlements de rede no `project.yml`.
4. PDF estranho sem queda. PDF com zero páginas, página nula em `page(at:)`, página girada, `cropBox` diferente de `mediaBox`, página de tamanho zero ou gigante, PDF corrompido que o PDFKit não abre. Procure `!` forçado, índice fora do intervalo, divisão por zero e `fatalError` no caminho de abertura.
5. Concorrência. Classes `@MainActor`, `MainActor.assumeIsolated` em `MolduraDaJanela.swift`, `Task` com `[weak self]`, cancelamento de `tarefaDoSelo` em `ModeloDoLeitor.swift`, observação de rolagem em `MesaPDF.swift`. Aponte acesso ao PDFKit fora da linha principal, `Task` que sobrevive à janela fechada e notificação que chega fora da linha principal.
6. PDF grande. Com 500 páginas ou mais, o que roda na linha principal ao abrir (ficha, miniaturas, contagem de fontes em `LeitorDeFontes`). Aponte o que trava a janela por mais de meio segundo, com a conta ou a medição que sustenta.
7. Regras puras. Em `IntervaloDePaginas.swift`: número que estoura `Int` ("99999999999999999999"), zero, negativo, intervalo invertido ("5-2"), espaços e traços Unicode (en dash, espaço não separável), vírgulas sobrando. Em `FichaTecnica.swift`: arredondamento de `TamanhoDeArquivo` na fronteira de unidade (999 999 bytes, 9 950 000 bytes), bytes negativos, `FormatoDePapel` com página deitada e medida perto da folga. Diga o que o teste atual cobre e o que falta.
8. Bilíngue. Texto que aparece para a pessoa e escapa do catálogo ou do teste `CatalogoDoAppTestes`: texto montado por interpolação, rótulo de acessibilidade, dica (`help`), menu, mensagem de erro do sistema mostrada como veio. Cite o texto e o arquivo.

### Entrega

Comente no PR do GitHub que o Gui indicar, ou, sem acesso ao GitHub, entregue o texto pronto para colar. Formato:

- Uma tabela "Item | Resultado | Onde | Resumo", com os oito itens.
- Depois, um bloco por defeito: o que acontece, como reproduzir, arquivo e linha, e a correção sugerida em uma ou duas frases, sem código longo.
- No fim, o que você rodou (testes, compilação) e o resultado.

Escreva em português do Brasil, sem travessão.
