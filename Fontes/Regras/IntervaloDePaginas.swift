// O intervalo de páginas que a pessoa digita, como "1-3, 6, 8-10", vira a lista de páginas
// escolhidas. Reescrita em Swift do rangeParser.ts do conceito (guilhermebayara/review-concepts),
// com o mesmo comportamento e as mesmas mensagens, agora também em inglês.

/// As páginas escolhidas, contadas a partir de zero, na ordem em que foram pedidas e sem repetição.
public struct SelecaoDePaginas: Equatable, Sendable {
    /// Índices a partir de zero: a página 1 é o índice 0.
    public let indices: [Int]
    /// Quantas páginas foram pedidas mais de uma vez e entraram só na primeira.
    public let repetidas: Int

    public init(indices: [Int], repetidas: Int) {
        self.indices = indices
        self.repetidas = repetidas
    }
}

/// Por que o intervalo digitado não serve. A mensagem é a que aparece para a pessoa, no idioma
/// do app.
public enum ErroDeIntervalo: Error, Equatable, Sendable {
    case documentoSemPaginas
    case vazio
    case trechoVazio
    case paginaAbaixoDeUm(trecho: String)
    case paginaAlemDoTotal(pagina: String, total: Int)
    case intervaloAbaixoDeUm(trecho: String)
    case intervaloInvertido(trecho: String, inicio: Int, fim: Int)
    case intervaloAlemDoTotal(trecho: String, total: Int)
    case formatoInvalido(trecho: String)

    public func mensagem(em idioma: Idioma) -> String {
        switch idioma {
        case .portugues: emPortugues
        case .ingles: emIngles
        }
    }

    /// As mensagens do conceito, como estavam.
    private var emPortugues: String {
        switch self {
        case .documentoSemPaginas:
            return "O documento selecionado não possui páginas válidas."
        case .vazio:
            return "Informe ao menos uma página ou intervalo (ex.: 1-3, 6, 8-10)."
        case .trechoVazio:
            return "Há uma vírgula extra ou um trecho vazio no intervalo informado."
        case .paginaAbaixoDeUm(let trecho):
            return "A página \"\(trecho)\" não é válida. A numeração começa em 1."
        case .paginaAlemDoTotal(let pagina, let total):
            return "A página \(pagina) excede o total de \(total) \(total == 1 ? "página" : "páginas") do documento."
        case .intervaloAbaixoDeUm(let trecho):
            return "Intervalo inválido em \"\(trecho)\". A numeração das páginas começa em 1."
        case .intervaloInvertido(let trecho, let inicio, let fim):
            return "Intervalo invertido em \"\(trecho)\". O número inicial (\(inicio)) deve ser menor ou igual ao final (\(fim))."
        case .intervaloAlemDoTotal(let trecho, let total):
            return "O intervalo \"\(trecho)\" ultrapassa o total de \(total) \(total == 1 ? "página" : "páginas") do documento."
        case .formatoInvalido(let trecho):
            return "Formato inválido em \"\(trecho)\". Use apenas números, hífen e vírgula (ex.: 1-3, 6, 8-10)."
        }
    }

    private var emIngles: String {
        switch self {
        case .documentoSemPaginas:
            return "The selected document has no valid pages."
        case .vazio:
            return "Enter at least one page or range (e.g., 1-3, 6, 8-10)."
        case .trechoVazio:
            return "There is an extra comma or an empty part in the range."
        case .paginaAbaixoDeUm(let trecho):
            return "Page \"\(trecho)\" is not valid. Numbering starts at 1."
        case .paginaAlemDoTotal(let pagina, let total):
            return "Page \(pagina) is beyond the document\u{2019}s total of \(total) \(total == 1 ? "page" : "pages")."
        case .intervaloAbaixoDeUm(let trecho):
            return "Invalid range in \"\(trecho)\". Page numbering starts at 1."
        case .intervaloInvertido(let trecho, let inicio, let fim):
            return "Reversed range in \"\(trecho)\". The first number (\(inicio)) must be less than or equal to the last (\(fim))."
        case .intervaloAlemDoTotal(let trecho, let total):
            return "The range \"\(trecho)\" goes beyond the document\u{2019}s total of \(total) \(total == 1 ? "page" : "pages")."
        case .formatoInvalido(let trecho):
            return "Invalid format in \"\(trecho)\". Use only numbers, hyphens and commas (e.g., 1-3, 6, 8-10)."
        }
    }
}

public enum IntervaloDePaginas {
    /// Lê um intervalo como "1-3, 6, 8-10" num documento de `totalDePaginas` páginas.
    /// Aceita vírgula ou ponto e vírgula entre os trechos e espaços em volta do hífen.
    /// Qualquer trecho errado recusa o intervalo inteiro.
    public static func ler(_ texto: String, totalDePaginas: Int) throws(ErroDeIntervalo) -> SelecaoDePaginas {
        guard totalDePaginas >= 1 else { throw .documentoSemPaginas }

        let limpo = aparar(Substring(texto))
        guard !limpo.isEmpty else { throw .vazio }

        var vistas = Set<Int>()
        var indices: [Int] = []
        var repetidas = 0

        func incluir(_ pagina: Int) {
            if vistas.insert(pagina - 1).inserted {
                indices.append(pagina - 1)
            } else {
                repetidas += 1
            }
        }

        for bruto in trechos(limpo) {
            let trecho = aparar(bruto)
            guard !trecho.isEmpty else { throw .trechoVazio }
            let nome = String(trecho)

            if soDigitos(trecho) {
                // Um número grande demais para Int também passa do total.
                guard let pagina = Int(trecho) else {
                    throw .paginaAlemDoTotal(pagina: nome, total: totalDePaginas)
                }
                guard pagina >= 1 else { throw .paginaAbaixoDeUm(trecho: nome) }
                guard pagina <= totalDePaginas else {
                    throw .paginaAlemDoTotal(pagina: String(pagina), total: totalDePaginas)
                }
                incluir(pagina)
                continue
            }

            let lados = trecho.split(separator: "-", omittingEmptySubsequences: false).map(aparar)
            guard lados.count == 2, soDigitos(lados[0]), soDigitos(lados[1]) else {
                throw .formatoInvalido(trecho: nome)
            }
            // Um lado grande demais para Int passa do total, e a conferência fica igual à do conceito.
            let inicio = Int(lados[0]) ?? Int.max
            let fim = Int(lados[1]) ?? Int.max
            guard inicio >= 1, fim >= 1 else { throw .intervaloAbaixoDeUm(trecho: nome) }
            guard inicio <= fim else { throw .intervaloInvertido(trecho: nome, inicio: inicio, fim: fim) }
            guard fim <= totalDePaginas else { throw .intervaloAlemDoTotal(trecho: nome, total: totalDePaginas) }
            for pagina in inicio...fim { incluir(pagina) }
        }

        return SelecaoDePaginas(indices: indices, repetidas: repetidas)
    }

    /// Resumo curto das páginas escolhidas, contadas a partir de 1, como "1, 2, 3, … , 40".
    /// Com mais de `maximo` páginas, mostra as primeiras `maximo - 2` e a última.
    public static func resumo(_ indices: [Int], maximo: Int = 12) -> String {
        let paginas = indices.map { String($0 + 1) }
        guard paginas.count > maximo else { return paginas.joined(separator: ", ") }
        let inicio = paginas.prefix(max(maximo - 2, 0)).joined(separator: ", ")
        return "\(inicio), … , \(paginas[paginas.count - 1])"
    }

    // MARK: - Leitura do texto

    /// Separa nos trechos entre vírgulas ou pontos e vírgulas. Uma sequência de separadores
    /// conta como um só, como no conceito: "1,,2" vale, e "1," deixa um trecho vazio no fim.
    private static func trechos(_ texto: Substring) -> [Substring] {
        var resultado: [Substring] = []
        var comeco = texto.startIndex
        var i = texto.startIndex
        while i < texto.endIndex {
            if separador(texto[i]) {
                resultado.append(texto[comeco..<i])
                while i < texto.endIndex, separador(texto[i]) { i = texto.index(after: i) }
                comeco = i
            } else {
                i = texto.index(after: i)
            }
        }
        resultado.append(texto[comeco..<texto.endIndex])
        return resultado
    }

    private static func separador(_ c: Character) -> Bool { c == "," || c == ";" }

    /// Só algarismos de 0 a 9, como o \d do conceito. Algarismos de outras escritas não valem.
    private static func soDigitos(_ s: Substring) -> Bool {
        !s.isEmpty && s.unicodeScalars.allSatisfy { ("0"..."9").contains($0) }
    }

    private static func aparar(_ s: Substring) -> Substring {
        guard let primeiro = s.firstIndex(where: { !$0.isWhitespace }),
              let ultimo = s.lastIndex(where: { !$0.isWhitespace }) else { return s[s.endIndex...] }
        return s[primeiro...ultimo]
    }
}
