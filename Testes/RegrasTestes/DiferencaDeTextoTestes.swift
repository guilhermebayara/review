// O primeiro caso vem do computeLineDiff em tests/pdfEngine.test.ts do conceito
// (guilhermebayara/review-concepts). Os outros vêm do prompt da comparação de texto.
import Regras
import Testing

@Suite("Comparação de texto")
struct DiferencaDeTextoTestes {

    // MARK: - Do conceito

    @Test("Identifica linhas adicionadas, removidas e inalteradas")
    func clausulas() {
        let linhas = DiferencaDeTexto.comparar(
            "Cláusula 1\nValor: R$ 1.000\nPrazo: 30 dias",
            "Cláusula 1\nValor: R$ 1.200\nPrazo: 30 dias\nMulta: 2%"
        )
        #expect(linhas == [
            LinhaDaDiferenca(tipo: .igual, texto: "Cláusula 1"),
            LinhaDaDiferenca(tipo: .removida, texto: "Valor: R$ 1.000"),
            LinhaDaDiferenca(tipo: .adicionada, texto: "Valor: R$ 1.200"),
            LinhaDaDiferenca(tipo: .igual, texto: "Prazo: 30 dias"),
            LinhaDaDiferenca(tipo: .adicionada, texto: "Multa: 2%"),
        ])
        let resumo = DiferencaDeTexto.resumo(linhas)
        #expect(resumo == ResumoDaDiferenca(iguais: 2, removidas: 1, adicionadas: 2))
        #expect(resumo.temDiferencas)
    }

    // MARK: - Cantos

    @Test("Aceita três quebras de linha e junta espaços em branco")
    func normalizacao() {
        let texto = "  Cláusula\t\u{00A0}1 \r\n\t \r  Valor\u{00A0}\t total \r Prazo  30 dias\n\u{00A0}\t"
        #expect(DiferencaDeTexto.normalizar(texto) == ["Cláusula 1", "Valor total", "Prazo 30 dias"])
    }

    @Test("Dois textos vazios dão lista vazia")
    func vazios() {
        let linhas = DiferencaDeTexto.comparar("", "")
        #expect(linhas.isEmpty)
        let resumo = DiferencaDeTexto.resumo(linhas)
        #expect(resumo == ResumoDaDiferenca(iguais: 0, removidas: 0, adicionadas: 0))
        #expect(!resumo.temDiferencas)
    }

    @Test("Texto de um lado só", arguments: [
        ("", "a\nb", TipoDeLinha.adicionada),
        ("a\nb", "", TipoDeLinha.removida),
    ])
    func textoDeUmLado(antes: String, depois: String, tipo: TipoDeLinha) {
        #expect(DiferencaDeTexto.comparar(antes, depois) == [
            LinhaDaDiferenca(tipo: tipo, texto: "a"),
            LinhaDaDiferenca(tipo: tipo, texto: "b"),
        ])
    }

    @Test("Textos iguais após normalizar")
    func iguais() {
        let linhas = DiferencaDeTexto.comparar("  Cláusula\t1\r\nPrazo 30 ", "Cláusula 1\nPrazo 30")
        #expect(linhas == [
            LinhaDaDiferenca(tipo: .igual, texto: "Cláusula 1"),
            LinhaDaDiferenca(tipo: .igual, texto: "Prazo 30"),
        ])
        let resumo = DiferencaDeTexto.resumo(linhas)
        #expect(resumo == ResumoDaDiferenca(iguais: 2, removidas: 0, adicionadas: 0))
        #expect(!resumo.temDiferencas)
    }

    @Test("A comparação preserva maiúsculas e acentos")
    func igualdadeExata() {
        #expect(DiferencaDeTexto.comparar("Cláusula", "clausula") == [
            LinhaDaDiferenca(tipo: .removida, texto: "Cláusula"),
            LinhaDaDiferenca(tipo: .adicionada, texto: "clausula"),
        ])
    }

    @Test("Encontra a diferença mínima entre linhas repetidas")
    func repetidas() {
        let antes = "a\nb\na\nb"
        let depois = "b\na\nb\na"
        let linhas = DiferencaDeTexto.comparar(antes, depois)
        #expect(DiferencaDeTexto.resumo(linhas) == ResumoDaDiferenca(iguais: 3, removidas: 1, adicionadas: 1))
        conferirPropriedades(antes, depois, linhas)
    }

    @Test("Mostra uma troca na linha 1 900")
    func depoisDoLimiteDoConceito() {
        let antes = (1...2_001).map { "Linha \($0)" }
        var depois = antes
        depois[1_899] = "Linha alterada"

        let linhas = DiferencaDeTexto.comparar(antes.joined(separator: "\n"), depois.joined(separator: "\n"))
        #expect(DiferencaDeTexto.resumo(linhas) == ResumoDaDiferenca(iguais: 2_000, removidas: 1, adicionadas: 1))
        #expect(Array(linhas.dropFirst(1_899).prefix(2)) == [
            LinhaDaDiferenca(tipo: .removida, texto: "Linha 1900"),
            LinhaDaDiferenca(tipo: .adicionada, texto: "Linha alterada"),
        ])
    }

    // MARK: - Propriedades

    @Test("Diferença mínima, ordem por trecho e reconstrução em 200 pares")
    func propriedades() {
        var gerador = Gerador()
        for _ in 0..<200 {
            let antes = gerador.texto()
            let depois = gerador.texto()
            conferirPropriedades(antes, depois, DiferencaDeTexto.comparar(antes, depois))
        }
    }

    private func conferirPropriedades(_ antes: String, _ depois: String, _ linhas: [LinhaDaDiferenca]) {
        let normalizadasAntes = DiferencaDeTexto.normalizar(antes)
        let normalizadasDepois = DiferencaDeTexto.normalizar(depois)
        #expect(linhas.filter { $0.tipo != .adicionada }.map(\.texto) == normalizadasAntes)
        #expect(linhas.filter { $0.tipo != .removida }.map(\.texto) == normalizadasDepois)

        let resumo = DiferencaDeTexto.resumo(linhas)
        let comuns = tamanhoDaMaiorSubsequenciaComum(normalizadasAntes, normalizadasDepois)
        #expect(resumo.removidas + resumo.adicionadas == normalizadasAntes.count + normalizadasDepois.count - 2 * comuns)

        var jaAdicionou = false
        for linha in linhas {
            switch linha.tipo {
            case .igual: jaAdicionou = false
            case .removida: #expect(!jaAdicionou, "\(antes.debugDescription) → \(depois.debugDescription)")
            case .adicionada: jaAdicionou = true
            }
        }
    }

    private func tamanhoDaMaiorSubsequenciaComum(_ antes: [String], _ depois: [String]) -> Int {
        var tabela = Array(repeating: Array(repeating: 0, count: depois.count + 1), count: antes.count + 1)
        for i in antes.indices {
            for j in depois.indices {
                if antes[i] == depois[j] {
                    tabela[i + 1][j + 1] = tabela[i][j] + 1
                } else {
                    tabela[i + 1][j + 1] = max(tabela[i][j + 1], tabela[i + 1][j])
                }
            }
        }
        return tabela[antes.count][depois.count]
    }

    private struct Gerador {
        private var estado: UInt64 = 0xC0D1F

        private mutating func sortear(abaixoDo limite: Int) -> Int {
            estado = estado &* 6_364_136_223_846_793_005 &+ 1
            return Int((estado >> 32) % UInt64(limite))
        }

        mutating func texto() -> String {
            let alfabeto = ["a", "b", "c", "d"]
            return (0..<sortear(abaixoDo: 17)).map { _ in
                alfabeto[sortear(abaixoDo: alfabeto.count)]
            }.joined(separator: "\n")
        }
    }

    // MARK: - Desempenho

    @Suite("Desempenho", .serialized)
    struct Desempenho {
        @Test("Compara 20 000 linhas com dez trocas em menos de dois segundos")
        func poucasTrocas() {
            let antes = (0..<20_000).map { "Linha \($0)" }
            var depois = antes
            for indice in stride(from: 1_000, to: depois.count, by: 2_000) {
                depois[indice] = "Troca \(indice)"
            }
            let textoAntes = antes.joined(separator: "\n")
            let textoDepois = depois.joined(separator: "\n")

            let relogio = ContinuousClock()
            let inicio = relogio.now
            let linhas = DiferencaDeTexto.comparar(textoAntes, textoDepois)
            let duracao = inicio.duration(to: relogio.now)

            #expect(duracao < .seconds(2))
            #expect(DiferencaDeTexto.resumo(linhas) == ResumoDaDiferenca(iguais: 19_990, removidas: 10, adicionadas: 10))
        }

        @Test("Compara 3 000 linhas todas diferentes em menos de cinco segundos")
        func todasDiferentes() {
            let antes = (0..<3_000).map { "Antes \($0)" }
            let depois = (0..<3_000).map { "Depois \($0)" }
            let textoAntes = antes.joined(separator: "\n")
            let textoDepois = depois.joined(separator: "\n")

            let relogio = ContinuousClock()
            let inicio = relogio.now
            let linhas = DiferencaDeTexto.comparar(textoAntes, textoDepois)
            let duracao = inicio.duration(to: relogio.now)

            #expect(duracao < .seconds(5))
            #expect(DiferencaDeTexto.resumo(linhas) == ResumoDaDiferenca(iguais: 0, removidas: 3_000, adicionadas: 3_000))
            #expect(linhas.prefix(3_000).map(\.texto) == antes)
            #expect(linhas.suffix(3_000).map(\.texto) == depois)
        }
    }
}
