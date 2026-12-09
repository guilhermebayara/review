# Construção para o Codex: comparação de texto em Swift

Escrito em 09/12/2026 pelo coordenador do Review. Construção bem especificada mandada para o Codex por cota (ferramentas.md do gestao, "Como escolher"): o semanal do Codex zera em 10/12 com 46% sobrando, e esta peça é pura, testável sem interface e já desenhada no conceito. O que o Codex construir volta para revisão no Claude antes do merge.

Linha para o Gui, fora do prompt: Codex · GPT-6.2 Sol · High · construção bem especificada de regra pura, com casos de teste dados.

---

## Prompt

Você vai construir uma peça do Review, um app de Mac para tarefas com PDF, local e bilíngue, em Swift. Repositório guilhermebayara/review. Leia antes o CLAUDE.md, o README.md e os arquivos de `Fontes/Regras/` e `Testes/RegrasTestes/` para seguir o mesmo jeito de escrever.

A peça é a comparação de texto linha a linha entre duas versões de um PDF, reescrita em Swift a partir do conceito: `src/lib/pdf/diffEngine.ts` e o teste `computeLineDiff` em `tests/pdfEngine.test.ts`, no repositório guilhermebayara/review-concepts. A extração do texto do PDF não é sua: a peça recebe dois `String` e devolve as linhas comparadas.

Interface e layout não são seus. Não mexa em `App/`, em `project.yml` nem no catálogo de textos. Se esbarrar em decisão de interface, pare e avise.

### Branch e PR

- Crie `tst-diff-texto` a partir de `homologacao`. Nunca force push.
- Abra PR para `homologacao`, para merge por squash, e não faça o merge.
- Corpo do PR em português, sem travessão, com uma tabela "O quê | Onde ver" e endereços completos do GitHub para cada arquivo novo ou mudado, e o resultado de `swift test`.

### O que construir

Arquivo novo `Fontes/Regras/DiferencaDeTexto.swift`, só com a biblioteca padrão. O teste `FronteiraTestes` recusa qualquer `import` em `Fontes/Regras`.

Tipos públicos, todos `Sendable` e `Equatable`:

```swift
public enum TipoDeLinha { case igual, removida, adicionada }

public struct LinhaDaDiferenca { public let tipo: TipoDeLinha; public let texto: String }

public struct ResumoDaDiferenca {
    public let iguais: Int
    public let removidas: Int
    public let adicionadas: Int
    public var temDiferencas: Bool { removidas > 0 || adicionadas > 0 }
}

public enum DiferencaDeTexto {
    public static func normalizar(_ texto: String) -> [String]
    public static func comparar(_ antes: String, _ depois: String) -> [LinhaDaDiferenca]
    public static func resumo(_ linhas: [LinhaDaDiferenca]) -> ResumoDaDiferenca
}
```

Regras:

1. `normalizar`: troca `\r\n` e `\r` por `\n`, quebra em linhas, junta qualquer sequência de espaço em branco (inclusive tabulação e espaço não separável, por `Character.isWhitespace`) num espaço só, apara as pontas e descarta as linhas vazias.
2. `comparar` compara as linhas normalizadas, com igualdade exata de `String`.
3. Sem corte. O conceito corta em 400 linhas sem avisar e esconde diferença no fim de documento longo; isso é defeito e não vem. Compare tudo.
4. Algoritmo de Myers (diferença mínima, O((N+M)·D)) na versão de espaço linear, pela divisão no meio do caminho ("middle snake"), para que memória não cresça com N·M. Antes, separe o começo e o fim iguais, que entram como `igual` sem passar pelo algoritmo.
5. Resultado mínimo: o número de `removida` mais `adicionada` é N + M − 2·L, onde L é o tamanho da maior subsequência comum.
6. Ordem dentro de cada trecho trocado: todas as `removida` antes das `adicionada`, como no conceito.
7. Reconstrução: as linhas `igual` e `removida`, em ordem, dão `normalizar(antes)`; as `igual` e `adicionada` dão `normalizar(depois)`.
8. Dois textos vazios dão lista vazia.
9. Desempenho, medido no teste em build de depuração, com folga: 20 000 linhas contra 20 000 linhas com 10 trocas espalhadas em menos de 2 segundos; 3 000 linhas contra 3 000 linhas todas diferentes sem estourar memória e em menos de 5 segundos.

Nenhum texto aparece para a pessoa nesta peça, então não há tradução a fazer.

### Testes

Arquivo novo `Testes/RegrasTestes/DiferencaDeTextoTestes.swift`, em Swift Testing, no estilo de `IntervaloDePaginasTestes.swift` (comentário no topo dizendo de onde vêm os casos). Casos:

- Do conceito: antes "Cláusula 1\nValor: R$ 1.000\nPrazo: 30 dias", depois "Cláusula 1\nValor: R$ 1.200\nPrazo: 30 dias\nMulta: 2%". Resumo: 2 iguais, 1 removida, 2 adicionadas, com diferenças. Confira também a lista exata, na ordem.
- `normalizar` com `\r\n`, `\r`, tabulação, espaço não separável, linhas só de espaço e espaços nas pontas.
- Dois vazios; vazio contra texto (tudo `adicionada`); texto contra vazio (tudo `removida`); textos iguais (tudo `igual`, sem diferenças).
- Linhas repetidas ("a\nb\na\nb" contra "b\na\nb\na") com resultado mínimo.
- Diferença depois da linha 400: 2 000 linhas iguais e uma trocada na 1 900, que precisa aparecer.
- Propriedade, com gerador de número pseudoaleatório de semente fixa escrito no próprio teste (sem Foundation no módulo; no teste, pode): 200 pares de textos curtos sobre um alfabeto pequeno de linhas, conferindo as regras 5, 6 e 7, com L calculado por uma LCS de tabela simples no próprio teste.
- Os dois casos de desempenho da regra 9.

### Entrega

- `swift test --scratch-path build/pacote` passando, com todos os testes antigos.
- No README.md, em "Onde fica cada coisa", acrescente a comparação de texto na descrição de `Fontes/Regras`, numa frase.
- Nada fora de `Fontes/Regras/DiferencaDeTexto.swift`, `Testes/RegrasTestes/DiferencaDeTextoTestes.swift` e essa frase do README.
- Commits e PR em português do Brasil, sem travessão.
