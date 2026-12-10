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

    @Test("Recusa entradas inválidas com mensagens claras")
    func invalidas() {
        #expect(erro("   ", 5) == .vazio)
        #expect(erro("0, 2", 5)?.mensagem(em: .portugues).contains("começa em 1") == true)
        #expect(erro("5-2", 5)?.mensagem(em: .portugues).contains("invertido") == true)
        #expect(erro("1-3, 9", 5)?.mensagem(em: .portugues).contains("excede o total") == true)
        #expect(erro("1-3, abc", 5)?.mensagem(em: .portugues).contains("Formato inválido") == true)
        #expect(erro("1-2, ", 5)?.mensagem(em: .portugues).contains("vírgula") == true)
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

    @Test("Espaço não separável e traço Unicode") func unicode() throws {
        #expect(try ler("1\u{a0}-\u{a0}2", 2).indices == [0, 1])
        #expect(erro("1–2", 2) == .formatoInvalido(trecho: "1–2"))
    }

    @Test("Limite de Int nos dois extremos") func limite() throws {
        let maximo = String(Int.max)
        #expect(try ler("\(maximo)-\(maximo)", Int.max).indices == [Int.max - 1])
        for trecho in ["\(maximo)-\(maximo)0", "\(maximo)0-\(maximo)"] {
            #expect(erro(trecho, Int.max) == .intervaloAlemDoTotal(trecho: trecho, total: Int.max))
        }
    }

    @Test("Mensagens com singular e plural")
    func mensagens() {
        #expect(erro("2", 1)?.mensagem(em: .portugues) == "A página 2 excede o total de 1 página do documento.")
        #expect(erro("1-9", 3)?.mensagem(em: .portugues) == "O intervalo \"1-9\" ultrapassa o total de 3 páginas do documento.")
        #expect(erro("5-2", 5)?.mensagem(em: .portugues) == "Intervalo invertido em \"5-2\". O número inicial (5) deve ser menor ou igual ao final (2).")
    }

    // MARK: - Idiomas

    /// Um caso de cada erro, para conferir as mensagens nos dois idiomas.
    static let todosOsErros: [ErroDeIntervalo] = [
        .documentoSemPaginas,
        .vazio,
        .trechoVazio,
        .paginaAbaixoDeUm(trecho: "0"),
        .paginaAlemDoTotal(pagina: "9", total: 5),
        .intervaloAbaixoDeUm(trecho: "0-2"),
        .intervaloInvertido(trecho: "5-2", inicio: 5, fim: 2),
        .intervaloAlemDoTotal(trecho: "1-9", total: 5),
        .formatoInvalido(trecho: "abc"),
    ]

    @Test("Mensagens completas em português", arguments: zip(todosOsErros, [
        "O documento selecionado não possui páginas válidas.",
        "Informe ao menos uma página ou intervalo (ex.: 1-3, 6, 8-10).",
        "Há uma vírgula extra ou um trecho vazio no intervalo informado.",
        "A página \"0\" não é válida. A numeração começa em 1.",
        "A página 9 excede o total de 5 páginas do documento.",
        "Intervalo inválido em \"0-2\". A numeração das páginas começa em 1.",
        "Intervalo invertido em \"5-2\". O número inicial (5) deve ser menor ou igual ao final (2).",
        "O intervalo \"1-9\" ultrapassa o total de 5 páginas do documento.",
        "Formato inválido em \"abc\". Use apenas números, hífen e vírgula (ex.: 1-3, 6, 8-10).",
    ]))
    func emPortugues(erro: ErroDeIntervalo, esperada: String) {
        #expect(erro.mensagem(em: .portugues) == esperada)
    }

    @Test("Mensagens completas em inglês", arguments: zip(todosOsErros, [
        "The selected document has no valid pages.",
        "Enter at least one page or range (e.g., 1-3, 6, 8-10).",
        "There is an extra comma or an empty part in the range.",
        "Page \"0\" is not valid. Numbering starts at 1.",
        "Page 9 is beyond the document\u{2019}s total of 5 pages.",
        "Invalid range in \"0-2\". Page numbering starts at 1.",
        "Reversed range in \"5-2\". The first number (5) must be less than or equal to the last (2).",
        "The range \"1-9\" goes beyond the document\u{2019}s total of 5 pages.",
        "Invalid format in \"abc\". Use only numbers, hyphens and commas (e.g., 1-3, 6, 8-10).",
    ]))
    func emIngles(erro: ErroDeIntervalo, esperada: String) {
        #expect(erro.mensagem(em: .ingles) == esperada)
    }

    @Test("Singular e plural em inglês")
    func singularEmIngles() {
        #expect(erro("2", 1)?.mensagem(em: .ingles) == "Page 2 is beyond the document\u{2019}s total of 1 page.")
        #expect(erro("1-9", 1)?.mensagem(em: .ingles) == "The range \"1-9\" goes beyond the document\u{2019}s total of 1 page.")
    }

    @Test("Os dois idiomas diferem em toda mensagem")
    func idiomasDiferem() {
        for erro in Self.todosOsErros {
            #expect(erro.mensagem(em: .portugues) != erro.mensagem(em: .ingles))
        }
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
