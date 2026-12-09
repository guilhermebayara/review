// Comparação linha a linha do texto de duas versões de um PDF. Parte do diffEngine.ts do
// conceito (guilhermebayara/review-concepts) e usa Myers em espaço linear, sem limite de linhas.

public enum TipoDeLinha: Equatable, Sendable {
    case igual, removida, adicionada
}

public struct LinhaDaDiferenca: Equatable, Sendable {
    public let tipo: TipoDeLinha
    public let texto: String

    public init(tipo: TipoDeLinha, texto: String) {
        self.tipo = tipo
        self.texto = texto
    }
}

public struct ResumoDaDiferenca: Equatable, Sendable {
    public let iguais: Int
    public let removidas: Int
    public let adicionadas: Int

    public var temDiferencas: Bool { removidas > 0 || adicionadas > 0 }

    public init(iguais: Int, removidas: Int, adicionadas: Int) {
        self.iguais = iguais
        self.removidas = removidas
        self.adicionadas = adicionadas
    }
}

public enum DiferencaDeTexto: Equatable, Sendable {
    /// Aceita LF, CRLF e CR como quebras. Dentro da linha, junta os espaços e descarta linhas vazias.
    public static func normalizar(_ texto: String) -> [String] {
        texto.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }).compactMap { linha in
            let palavras = linha.split(whereSeparator: \.isWhitespace)
            return palavras.isEmpty ? nil : palavras.joined(separator: " ")
        }
    }

    /// Compara todas as linhas normalizadas, com o menor número de remoções e adições.
    public static func comparar(_ antes: String, _ depois: String) -> [LinhaDaDiferenca] {
        let antes = normalizar(antes)
        let depois = normalizar(depois)
        var iguais: [Posicao] = []
        encontrarIguais(antes[...], depois[...], em: &iguais)

        var linhas: [LinhaDaDiferenca] = []
        linhas.reserveCapacity(antes.count + depois.count - iguais.count)
        var inicio = (antes: 0, depois: 0)
        // A posição após a última linha permite emitir o último trecho trocado no mesmo laço.
        iguais.append((antes.count, depois.count))
        for fim in iguais {
            for indice in inicio.antes..<fim.antes {
                linhas.append(LinhaDaDiferenca(tipo: .removida, texto: antes[indice]))
            }
            for indice in inicio.depois..<fim.depois {
                linhas.append(LinhaDaDiferenca(tipo: .adicionada, texto: depois[indice]))
            }
            if fim.antes < antes.count {
                linhas.append(LinhaDaDiferenca(tipo: .igual, texto: antes[fim.antes]))
            }
            inicio = (fim.antes + 1, fim.depois + 1)
        }
        return linhas
    }

    public static func resumo(_ linhas: [LinhaDaDiferenca]) -> ResumoDaDiferenca {
        var iguais = 0
        var removidas = 0
        var adicionadas = 0
        for linha in linhas {
            switch linha.tipo {
            case .igual: iguais += 1
            case .removida: removidas += 1
            case .adicionada: adicionadas += 1
            }
        }
        return ResumoDaDiferenca(iguais: iguais, removidas: removidas, adicionadas: adicionadas)
    }

    private typealias Posicao = (antes: Int, depois: Int)

    private static func encontrarIguais(
        _ antes: ArraySlice<String>, _ depois: ArraySlice<String>, em iguais: inout [Posicao]
    ) {
        var inicioAntes = antes.startIndex
        var inicioDepois = depois.startIndex
        while inicioAntes < antes.endIndex, inicioDepois < depois.endIndex,
              antes[inicioAntes] == depois[inicioDepois] {
            iguais.append((inicioAntes, inicioDepois))
            inicioAntes += 1
            inicioDepois += 1
        }

        var fimAntes = antes.endIndex
        var fimDepois = depois.endIndex
        while inicioAntes < fimAntes, inicioDepois < fimDepois,
              antes[fimAntes - 1] == depois[fimDepois - 1] {
            fimAntes -= 1
            fimDepois -= 1
        }

        if inicioAntes < fimAntes, inicioDepois < fimDepois {
            let meio = dividir(antes[inicioAntes..<fimAntes], depois[inicioDepois..<fimDepois])
            let meioAntes = inicioAntes + meio.antes
            let meioDepois = inicioDepois + meio.depois
            encontrarIguais(antes[inicioAntes..<meioAntes], depois[inicioDepois..<meioDepois], em: &iguais)
            encontrarIguais(antes[meioAntes..<fimAntes], depois[meioDepois..<fimDepois], em: &iguais)
        }

        for (indiceAntes, indiceDepois) in zip(fimAntes..<antes.endIndex, fimDepois..<depois.endIndex) {
            iguais.append((indiceAntes, indiceDepois))
        }
    }

    /// A primeira sobreposição das frentes de Myers encontra a sequência de iguais no meio
    /// de um caminho mínimo. Os vetores de diagonais são liberados antes de resolver as metades.
    private static func dividir(_ antes: ArraySlice<String>, _ depois: ArraySlice<String>) -> Posicao {
        let limite = (antes.count + depois.count + 1) / 2
        let distanciaImpar = (antes.count - depois.count) % 2 != 0
        var direta = Frente(limite: limite)
        var reversa = Frente(limite: limite)

        // As duas pontas já foram aparadas. Sem iguais nas pontas e com os dois lados
        // preenchidos, o caminho tem pelo menos duas edições e a divisão fica entre os extremos.
        for distancia in 1...limite {
            if let meio = direta.avancar(distancia, antes, depois, passo: 1, cruzar: distanciaImpar ? reversa : nil) {
                return meio
            }
            if let meio = reversa.avancar(distancia, antes, depois, passo: -1, cruzar: distanciaImpar ? nil : direta) {
                return (antes.count - meio.antes, depois.count - meio.depois)
            }
        }
        preconditionFailure("As frentes de Myers precisam se encontrar")
    }

    private struct Frente {
        // A diagonal k = x - y guarda o maior x alcançado. Só a camada anterior é necessária.
        private var alcances: [Int]
        private let origem: Int
        private var diagonais = 0...0

        init(limite: Int) {
            origem = limite
            alcances = Array(repeating: -1, count: 2 * limite + 1)
            alcances[origem] = 0
        }

        mutating func avancar(
            _ distancia: Int, _ antes: ArraySlice<String>, _ depois: ArraySlice<String>,
            passo: Int, cruzar outra: Frente?
        ) -> Posicao? {
            let totalAntes = antes.count
            let totalDepois = depois.count
            let primeiroAntes = passo == 1 ? antes.startIndex : antes.endIndex - 1
            let primeiroDepois = passo == 1 ? depois.startIndex : depois.endIndex - 1
            let delta = totalAntes - totalDepois

            // Cada edição troca a paridade de k. As diagonais desta camada podem ser
            // escritas no mesmo vetor, e só interessam as que atravessam a grade.
            let menor = max(-distancia, distancia - 2 * totalDepois)
            let maior = min(distancia, 2 * totalAntes - distancia)
            for k in stride(from: menor, through: maior, by: 2) {
                var x = -1
                if diagonais.contains(k + 1) {
                    let insercao = alcances[origem + k + 1]
                    if insercao >= 0, insercao - k <= totalDepois { x = insercao }
                }
                if diagonais.contains(k - 1) {
                    let anterior = alcances[origem + k - 1]
                    if anterior >= 0, anterior < totalAntes { x = max(x, anterior + 1) }
                }
                guard x >= 0 else {
                    alcances[origem + k] = -1
                    continue
                }

                var y = x - k
                while x < totalAntes, y < totalDepois,
                      antes[primeiroAntes + passo * x] == depois[primeiroDepois + passo * y] {
                    x += 1
                    y += 1
                }
                alcances[origem + k] = x

                // A diagonal vista da outra ponta é delta - k.
                let diagonalOposta = delta - k
                if let outra, outra.diagonais.contains(diagonalOposta),
                   outra.alcances[origem + diagonalOposta] >= totalAntes - x {
                    return (x, y)
                }
            }
            diagonais = menor...maior
            return nil
        }
    }
}
