// Casos do parser de intervalos. Os três primeiros vêm do tests/pdfEngine.test.ts do conceito
// (guilhermebayara/review-concepts); os outros fecham os cantos que o conceito não testava.
import Regras
import Testing

private func ler(_ texto: String, _ total: Int) throws(ErroDeIntervalo) -> SelecaoDePaginas {
    try IntervaloDePaginas.ler(texto, totalDePaginas: total)
}

private func erro(_ texto: String, _ total: Int) -> ErroDeIntervalo? {
    do {
        _ = try ler(texto, total)
        return nil
    } catch {
        return error
    }
}

@Suite("Intervalo de páginas")
struct IntervaloDePaginasTestes {

    // MARK: - Do conceito

    @Test("Interpreta intervalos compostos (\"1-3, 6, 8-10\")")
    func compostos() throws {
        let s = try ler("1-3, 6, 8-10", 10)
        #expect(s.indices == [0, 1, 2, 5, 7, 8, 9])
        #expect(s.repetidas == 0)
    }

    @Test("Remove repetidas mantendo a ordem pedida")
    func repetidas() throws {
        let s = try ler("4-5, 1, 4, 2-3", 6)
        #expect(s.indices == [3, 4, 0, 1, 2])
        #expect(s.repetidas == 1)
    }

    @Test("Recusa entradas inválidas com mensagens claras em português")
    func invalidas() {
        #expect(erro("   ", 5) == .vazio)
        #expect(erro("0, 2", 5)?.mensagem.contains("começa em 1") == true)
        #expect(erro("5-2", 5)?.mensagem.contains("invertido") == true)
        #expect(erro("1-3, 9", 5)?.mensagem.contains("excede o total") == true)
        #expect(erro("1-3, abc", 5)?.mensagem.contains("Formato inválido") == true)
        #expect(erro("1-2, ", 5)?.mensagem.contains("vírgula") == true)
    }

    // MARK: - Cantos

    @Test("Página única, hífen com espaços e ponto e vírgula")
    func formasAceitas() throws {
        #expect(try ler("3", 5).indices == [2])
        #expect(try ler("1 - 3", 5).indices == [0, 1, 2])
        #expect(try ler("1;3 ; 5", 5).indices == [0, 2, 4])
        #expect(try ler("  2-2  ", 5).indices == [1])
        #expect(try ler("007", 10).indices == [6])
    }

    @Test("Intervalo repetido conta cada página repetida")
    func intervaloSobreposto() throws {
        let s = try ler("1-4, 3-6", 6)
        #expect(s.indices == [0, 1, 2, 3, 4, 5])
        #expect(s.repetidas == 2)
    }

    @Test("Separadores seguidos contam como um só, como no conceito")
    func separadoresSeguidos() throws {
        #expect(try ler("1,,2", 5).indices == [0, 1])
        #expect(try ler("1;,2", 5).indices == [0, 1])
    }

    @Test("Trecho vazio no começo, no fim ou entre espaços")
    func trechoVazio() {
        #expect(erro(",1", 5) == .trechoVazio)
        #expect(erro("1;", 5) == .trechoVazio)
        #expect(erro("1, ,2", 5) == .trechoVazio)
    }

    @Test("Documento sem páginas")
    func semPaginas() {
        #expect(erro("1", 0) == .documentoSemPaginas)
        #expect(erro("1", -3) == .documentoSemPaginas)
    }

    @Test("Cada erro com o trecho e os números certos")
    func errosDetalhados() {
        #expect(erro("0", 5) == .paginaAbaixoDeUm(trecho: "0"))
        #expect(erro("0-3", 5) == .intervaloAbaixoDeUm(trecho: "0-3"))
        #expect(erro("6", 5) == .paginaAlemDoTotal(pagina: "6", total: 5))
        #expect(erro("4-6", 5) == .intervaloAlemDoTotal(trecho: "4-6", total: 5))
        #expect(erro("5 - 2", 5) == .intervaloInvertido(trecho: "5 - 2", inicio: 5, fim: 2))
    }

    @Test("Formatos que não valem", arguments: ["1-", "-3", "1--3", "1-2-3", "1 2", "1.5", "+1", "a-3", "１", "٣"])
    func formatosRecusados(_ texto: String) {
        #expect(erro(texto, 10) == .formatoInvalido(trecho: texto))
    }

    @Test("Número grande demais passa do total, sem quebrar")
    func numeroEnorme() {
        #expect(erro("99999999999999999999", 5) == .paginaAlemDoTotal(pagina: "99999999999999999999", total: 5))
        #expect(erro("1-99999999999999999999", 5) == .intervaloAlemDoTotal(trecho: "1-99999999999999999999", total: 5))
    }

    @Test("Mensagens com singular e plural")
    func mensagens() {
        #expect(erro("2", 1)?.mensagem == "A página 2 excede o total de 1 página do documento.")
        #expect(erro("1-9", 3)?.mensagem == "O intervalo \"1-9\" ultrapassa o total de 3 páginas do documento.")
        #expect(erro("5-2", 5)?.mensagem == "Intervalo invertido em \"5-2\". O número inicial (5) deve ser menor ou igual ao final (2).")
    }

    // MARK: - Resumo

    @Test("Resumo curto das páginas escolhidas")
    func resumo() {
        #expect(IntervaloDePaginas.resumo([]) == "")
        #expect(IntervaloDePaginas.resumo([0, 2, 4]) == "1, 3, 5")
        #expect(IntervaloDePaginas.resumo(Array(0..<12)) == "1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12")
        #expect(IntervaloDePaginas.resumo(Array(0..<40)) == "1, 2, 3, 4, 5, 6, 7, 8, 9, 10, … , 40")
        #expect(IntervaloDePaginas.resumo([0, 1, 2, 3], maximo: 3) == "1, … , 4")
    }
}
