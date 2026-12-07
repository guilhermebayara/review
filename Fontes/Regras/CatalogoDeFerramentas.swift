// As 13 ferramentas do Review em quatro seções numeradas, como no painel de Ferramentas do
// artboard "Prova gráfica · rodada 3, painéis" (docs/briefs/personalidade.md). O nome fica na
// fonte do sistema e o detalhe vai em mono. Os nomes existem em português e em inglês.

public struct Ferramenta: Identifiable, Equatable, Sendable {
    public let id: String
    public let nome: String
    public let detalhe: String

    public init(id: String, nome: String, detalhe: String) {
        self.id = id
        self.nome = nome
        self.detalhe = detalhe
    }
}

public struct SecaoDeFerramentas: Identifiable, Equatable, Sendable {
    /// "01" a "04".
    public let numero: String
    public let nome: String
    public let ferramentas: [Ferramenta]

    public var id: String { numero }

    public init(numero: String, nome: String, ferramentas: [Ferramenta]) {
        self.numero = numero
        self.nome = nome
        self.ferramentas = ferramentas
    }
}

public enum CatalogoDeFerramentas {
    /// Nome e detalhe nos dois idiomas.
    private struct Textos {
        let portugues: (nome: String, detalhe: String)
        let ingles: (nome: String, detalhe: String)

        func em(_ idioma: Idioma) -> (nome: String, detalhe: String) {
            idioma == .portugues ? portugues : ingles
        }
    }

    private struct Item {
        let id: String
        let textos: Textos
    }

    private struct Secao {
        let numero: String
        let textos: (portugues: String, ingles: String)
        let itens: [Item]
    }

    private static func item(_ id: String, _ portugues: (String, String), _ ingles: (String, String)) -> Item {
        Item(id: id, textos: Textos(portugues: portugues, ingles: ingles))
    }

    private static let tabela: [Secao] = [
        Secao(numero: "01", textos: ("Organizar páginas", "Organize pages"), itens: [
            item("mesclar", ("Mesclar", "juntar arquivos"), ("Merge", "combine files")),
            item("dividir", ("Dividir", "separar em partes"), ("Split", "into parts")),
            item("reordenar", ("Reordenar", "arrastar páginas"), ("Reorder", "drag pages")),
            item("recortar", ("Recortar", "margens e área"), ("Crop", "margins and area")),
            item("numerar", ("Numerar páginas", "posição e formato"), ("Number pages", "position and style")),
        ]),
        Secao(numero: "02", textos: ("Assinar e preencher", "Sign and fill"), itens: [
            item("assinar", ("Assinar", "assinatura salva"), ("Sign", "saved signature")),
            item("preencher", ("Preencher formulário", "campos detectados"), ("Fill form", "detected fields")),
        ]),
        Secao(numero: "03", textos: ("Proteger", "Protect"), itens: [
            item("tarja", ("Tarja", "cobrir de vez"), ("Redact", "cover for good")),
            item("senha", ("Senha", "abrir e imprimir"), ("Password", "open and print")),
            item("metadados", ("Metadados", "autor, título, datas"), ("Metadata", "author, title, dates")),
        ]),
        Secao(numero: "04", textos: ("Otimizar e conferir", "Optimize and check"), itens: [
            item("ocr", ("OCR", "texto pesquisável"), ("OCR", "searchable text")),
            item("comprimir", ("Comprimir", "arquivo menor"), ("Compress", "smaller file")),
            item("comparar", ("Comparar versões", "lado a lado"), ("Compare versions", "side by side")),
        ]),
    ]

    /// As quatro seções com os nomes no idioma pedido.
    public static func secoes(em idioma: Idioma) -> [SecaoDeFerramentas] {
        tabela.map { secao in
            SecaoDeFerramentas(
                numero: secao.numero,
                nome: idioma.texto(secao.textos.portugues, secao.textos.ingles),
                ferramentas: secao.itens.map { item in
                    let textos = item.textos.em(idioma)
                    return Ferramenta(id: item.id, nome: textos.nome, detalhe: textos.detalhe)
                }
            )
        }
    }

    /// As seções com as ferramentas cujo nome ou detalhe contém a busca, sem diferença de
    /// maiúscula ou acento, com os nomes no idioma pedido. A busca vale nos dois idiomas, para
    /// quem pensa numa língua e usa o Mac na outra: "senha" acha Password com o app em inglês.
    /// Cada termo precisa estar no mesmo idioma da ferramenta. Seção sem nenhuma ferramenta sai.
    /// Busca vazia devolve tudo.
    public static func filtrar(_ busca: String, em idioma: Idioma) -> [SecaoDeFerramentas] {
        let todas = secoes(em: idioma)
        let termos = dobrar(busca).split(whereSeparator: { $0 == " " }).map(String.init)
        guard !termos.isEmpty else { return todas }

        var achados = Set<String>()
        for secao in tabela {
            for item in secao.itens {
                for lingua in Idioma.allCases {
                    let textos = item.textos.em(lingua)
                    let alvo = dobrar(textos.nome + " " + textos.detalhe + " " + lingua.texto(secao.textos.portugues, secao.textos.ingles))
                    if termos.allSatisfy({ alvo.contains($0) }) { achados.insert(item.id) }
                }
            }
        }

        return todas.compactMap { secao in
            let ferramentas = secao.ferramentas.filter { achados.contains($0.id) }
            return ferramentas.isEmpty ? nil : SecaoDeFerramentas(numero: secao.numero, nome: secao.nome, ferramentas: ferramentas)
        }
    }

    /// Minúsculas e sem acento, para comparar o que a pessoa digita com o catálogo.
    static func dobrar(_ texto: String) -> String {
        String(texto.lowercased().map { semAcento[$0] ?? $0 })
    }

    private static let semAcento: [Character: Character] = [
        "á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a",
        "é": "e", "è": "e", "ê": "e", "ë": "e",
        "í": "i", "ì": "i", "î": "i", "ï": "i",
        "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
        "ú": "u", "ù": "u", "û": "u", "ü": "u",
        "ç": "c", "ñ": "n",
    ]
}
