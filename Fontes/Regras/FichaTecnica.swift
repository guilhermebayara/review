// Os textos da ficha do PDF, no topo das Ferramentas (docs/briefs/personalidade.md): formato,
// tamanho, texto, fontes e versão. Quem lê o arquivo é o app, pelo PDFKit; aqui só a escrita.

/// Tamanho de arquivo como o Finder mostra, em base 1000 e com vírgula: "820 bytes", "610 KB",
/// "2,4 MB", "115 MB". Abaixo de 10 unidades, uma casa decimal; de 10 para cima, número inteiro.
/// KB fica sempre inteiro.
public enum TamanhoDeArquivo {
    private static let unidades = ["KB", "MB", "GB", "TB"]

    public static func texto(bytes: Int) -> String {
        guard bytes >= 1000 else { return bytes == 1 ? "1 byte" : "\(max(bytes, 0)) bytes" }

        var nivel = 1
        var divisor = 1000
        while nivel < unidades.count, bytes / divisor >= 1000 {
            nivel += 1
            divisor *= 1000
        }

        // O arredondamento pode chegar a 1000 da unidade e passar para a próxima.
        while true {
            let unidade = unidades[nivel - 1]
            if nivel > 1, bytes < 10 * divisor {
                let decimos = arredondar(bytes * 10, divisor)
                if decimos < 100 { return "\(decimos / 10),\(decimos % 10) \(unidade)" }
                return "10 \(unidade)"
            }
            let inteiro = arredondar(bytes, divisor)
            if inteiro >= 1000, nivel < unidades.count {
                nivel += 1
                divisor *= 1000
                continue
            }
            return "\(inteiro) \(unidade)"
        }
    }

    /// Divisão com arredondamento para o mais próximo, meio para cima.
    private static func arredondar(_ valor: Int, _ divisor: Int) -> Int {
        (valor + divisor / 2) / divisor
    }
}

/// Nome do formato do papel a partir do tamanho da página em pontos (1/72 de polegada).
/// Vale em pé ou deitada. Fora dos formatos conhecidos, a medida em milímetros.
public enum FormatoDePapel {
    private static let conhecidos: [(nome: String, menor: Double, maior: Double)] = [
        ("A3", 841.89, 1190.55),
        ("A4", 595.28, 841.89),
        ("A5", 419.53, 595.28),
        ("Carta", 612, 792),
        ("Ofício", 612.28, 935.43),  // 216 × 330 mm, o ofício brasileiro
        ("Legal", 612, 1008),
    ]

    /// Diferença aceita, em pontos, para arredondamentos de quem gerou o PDF (cerca de 1 mm).
    private static let folga = 3.0

    public static func nome(largura: Double, altura: Double) -> String {
        let menor = min(largura, altura)
        let maior = max(largura, altura)
        for formato in conhecidos where abs(formato.menor - menor) <= folga && abs(formato.maior - maior) <= folga {
            return formato.nome
        }
        return "\(milimetros(largura))×\(milimetros(altura)) mm"
    }

    /// O formato do documento inteiro: o nome comum a todas as páginas, ou "misto".
    public static func resumo(_ nomes: [String]) -> String {
        guard let primeiro = nomes.first else { return "nenhum" }
        return nomes.allSatisfy { $0 == primeiro } ? primeiro : "misto"
    }

    private static func milimetros(_ pontos: Double) -> Int {
        Int((pontos * 25.4 / 72).rounded())
    }
}

/// Se o PDF tem texto que a busca encontra, a partir de uma amostra de páginas.
public enum TextoDoPDF: Equatable, Sendable {
    case pesquisavel
    case emParte
    case soImagem

    public init(paginasComTexto: Int, paginasLidas: Int) {
        if paginasLidas == 0 || paginasComTexto == 0 {
            self = .soImagem
        } else if paginasComTexto >= paginasLidas {
            self = .pesquisavel
        } else {
            self = .emParte
        }
    }

    public var texto: String {
        switch self {
        case .pesquisavel: "pesquisável"
        case .emParte: "em parte"
        case .soImagem: "só imagem"
        }
    }
}

public enum FontesDoPDF {
    /// "3 embutidas", "1 embutida", "2 de 3 embutidas" ou "nenhuma".
    public static func resumo(total: Int, embutidas: Int) -> String {
        guard total > 0 else { return "nenhuma" }
        if embutidas >= total { return total == 1 ? "1 embutida" : "\(total) embutidas" }
        return "\(embutidas) de \(total) embutidas"
    }

    /// Tira o prefixo de subconjunto ("ABCDEF+Helvetica" vira "Helvetica"), para que pedaços da
    /// mesma fonte em páginas diferentes contem como uma só.
    public static func nomeSemSubconjunto(_ nome: String) -> String {
        let partes = nome.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false)
        guard partes.count == 2, partes[0].count == 6,
              partes[0].unicodeScalars.allSatisfy({ ("A"..."Z").contains($0) }) else { return nome }
        return String(partes[1])
    }
}

public enum VersaoDoPDF {
    public static func texto(maior: Int, menor: Int) -> String {
        "PDF \(maior).\(menor)"
    }
}
