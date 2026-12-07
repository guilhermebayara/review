// As 13 ferramentas do Review em quatro seções numeradas, como no painel de Ferramentas do
// artboard "Prova gráfica · rodada 3, painéis" (docs/briefs/personalidade.md). O nome fica na
// fonte do sistema e o detalhe vai em mono.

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
    public static let secoes: [SecaoDeFerramentas] = [
        SecaoDeFerramentas(numero: "01", nome: "Organizar páginas", ferramentas: [
            Ferramenta(id: "mesclar", nome: "Mesclar", detalhe: "juntar arquivos"),
            Ferramenta(id: "dividir", nome: "Dividir", detalhe: "separar em partes"),
            Ferramenta(id: "reordenar", nome: "Reordenar", detalhe: "arrastar páginas"),
            Ferramenta(id: "recortar", nome: "Recortar", detalhe: "margens e área"),
            Ferramenta(id: "numerar", nome: "Numerar páginas", detalhe: "posição e formato"),
        ]),
        SecaoDeFerramentas(numero: "02", nome: "Assinar e preencher", ferramentas: [
            Ferramenta(id: "assinar", nome: "Assinar", detalhe: "assinatura salva"),
            Ferramenta(id: "preencher", nome: "Preencher formulário", detalhe: "campos detectados"),
        ]),
        SecaoDeFerramentas(numero: "03", nome: "Proteger", ferramentas: [
            Ferramenta(id: "tarja", nome: "Tarja", detalhe: "cobrir de vez"),
            Ferramenta(id: "senha", nome: "Senha", detalhe: "abrir e imprimir"),
            Ferramenta(id: "metadados", nome: "Metadados", detalhe: "autor, título, datas"),
        ]),
        SecaoDeFerramentas(numero: "04", nome: "Otimizar e conferir", ferramentas: [
            Ferramenta(id: "ocr", nome: "OCR", detalhe: "texto pesquisável"),
            Ferramenta(id: "comprimir", nome: "Comprimir", detalhe: "arquivo menor"),
            Ferramenta(id: "comparar", nome: "Comparar versões", detalhe: "lado a lado"),
        ]),
    ]

    /// As seções com as ferramentas cujo nome ou detalhe contém a busca, sem diferença de
    /// maiúscula ou acento. Seção sem nenhuma ferramenta sai. Busca vazia devolve tudo.
    public static func filtrar(_ busca: String, em secoes: [SecaoDeFerramentas] = secoes) -> [SecaoDeFerramentas] {
        let termos = dobrar(busca).split(whereSeparator: { $0 == " " }).map(String.init)
        guard !termos.isEmpty else { return secoes }
        return secoes.compactMap { secao in
            let achadas = secao.ferramentas.filter { ferramenta in
                let alvo = dobrar(ferramenta.nome + " " + ferramenta.detalhe + " " + secao.nome)
                return termos.allSatisfy { alvo.contains($0) }
            }
            return achadas.isEmpty ? nil : SecaoDeFerramentas(numero: secao.numero, nome: secao.nome, ferramentas: achadas)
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
