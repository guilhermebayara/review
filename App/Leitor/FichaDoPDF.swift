import CoreGraphics
import PDFKit
import Regras

/// A ficha do PDF no topo das Ferramentas: formato, páginas, tamanho, texto, fontes e versão.
/// O app lê pelo PDFKit e pelo Core Graphics; a escrita de cada valor está no módulo Regras.
struct FichaDoPDF: Equatable, Sendable {
    var formato: String
    var paginas: String
    var tamanho: String
    var texto: String
    var fontes: String
    var versao: String
    var protegido: Bool

    /// Quantas páginas, no máximo, entram na leitura de formato e fontes. Acima disso a ficha
    /// vale pelas primeiras, para abrir rápido mesmo com arquivo grande.
    static let limiteDePaginas = 500
    /// Amostra para saber se o texto é pesquisável.
    static let amostraDeTexto = 8

    static func inicial(_ documento: PDFDocument, bytes: Int) -> FichaDoPDF {
        FichaDoPDF(formato: "?", paginas: "?", tamanho: TamanhoDeArquivo.texto(bytes: bytes, idioma: .doApp),
                   texto: "?", fontes: "?",
                   versao: VersaoDoPDF.texto(maior: documento.majorVersion, menor: documento.minorVersion),
                   protegido: documento.isLocked)
    }

    static func formatoDa(_ pagina: PDFPage, idioma: Idioma = .doApp) -> String {
        let caixa = pagina.bounds(for: .cropBox)
        return FormatoDePapel.nome(largura: caixa.width, altura: caixa.height, idioma: idioma)
    }
}

/// Documento de trabalho exclusivo desta janela. Só os bytes são compartilhados com a mesa.
/// As páginas, os recursos Core Graphics e a renderização ficam serializados neste ator.
actor LeituraDePaginas {
    private let dados: Data
    private lazy var documento = PDFDocument(data: dados)

    init(dados: Data) { self.dados = dados }

    func destrancar(_ senha: String) -> Bool {
        guard let documento else { return false }
        return !documento.isLocked || documento.unlock(withPassword: senha)
    }

    func lerFicha() async -> FichaDoPDF? {
        guard !Task.isCancelled, let documento, !documento.isLocked else { return nil }
        let idioma = Idioma.doApp
        var ficha = FichaDoPDF.inicial(documento, bytes: dados.count)
        let total = documento.pageCount
        let lidas = min(total, FichaDoPDF.limiteDePaginas)

        var formatos: [String] = []
        formatos.reserveCapacity(lidas)
        for indice in 0..<lidas {
            guard !Task.isCancelled else { return nil }
            guard let pagina = documento.page(at: indice) else { continue }
            formatos.append(FichaDoPDF.formatoDa(pagina, idioma: idioma))
            if indice.isMultiple(of: 16) { await Task.yield() }
        }

        let amostra = min(total, FichaDoPDF.amostraDeTexto)
        var comTexto = 0
        for indice in 0..<amostra {
            guard !Task.isCancelled else { return nil }
            let texto = documento.page(at: indice)?.string ?? ""
            if texto.contains(where: { !$0.isWhitespace }) { comTexto += 1 }
            await Task.yield()
        }

        let fontes = documento.documentRef.map { LeitorDeFontes.contar($0, limite: lidas) } ?? (total: 0, embutidas: 0)

        guard !Task.isCancelled else { return nil }
        ficha.formato = FormatoDePapel.resumo(formatos, idioma: idioma)
        ficha.paginas = String(total)
        ficha.texto = TextoDoPDF(paginasComTexto: comTexto, paginasLidas: amostra).texto(em: idioma)
        ficha.fontes = FontesDoPDF.resumo(total: fontes.total, embutidas: fontes.embutidas, idioma: idioma)
        return ficha
    }

    func miniatura(_ indice: Int, largura: CGFloat) -> CGImage? {
        guard !Task.isCancelled, let documento, !documento.isLocked,
              (0..<documento.pageCount).contains(indice), let pagina = documento.page(at: indice),
              let tamanho = GeometriaDaMiniatura.tamanho(pagina, largura: largura) else { return nil }
        let imagem = pagina.thumbnail(of: tamanho, for: .cropBox)
        return imagem.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}

enum GeometriaDaMiniatura {
    static func proporcao(_ pagina: PDFPage) -> CGFloat? {
        let caixa = pagina.bounds(for: .cropBox)
        guard caixa.width.isFinite, caixa.height.isFinite, caixa.width > 0, caixa.height > 0 else { return nil }
        let razao = pagina.rotation.isMultiple(of: 180) ? caixa.height / caixa.width : caixa.width / caixa.height
        return razao.isFinite && razao > 0 ? razao : nil
    }

    static func tamanho(_ pagina: PDFPage, largura: CGFloat) -> CGSize? {
        guard largura.isFinite, largura > 0, let razao = proporcao(pagina) else { return nil }
        // Pede resolução dupla para Retina e mantém ambos os lados dentro do limite.
        let limite: CGFloat = 512
        let base = min(limite, largura * 2, limite / razao)
        return CGSize(width: max(1, base), height: max(1, min(limite, base * razao)))
    }
}

/// Conta as fontes das páginas pelo dicionário de recursos do PDF e quantas estão embutidas.
/// Pedaços da mesma fonte ("ABCDEF+Helvetica") contam uma vez. Fontes dentro de formulários
/// XObject ficam de fora nesta primeira versão.
enum LeitorDeFontes {
    static func contar(_ documento: CGPDFDocument, limite: Int) -> (total: Int, embutidas: Int) {
        let paginas = min(documento.numberOfPages, limite)
        guard paginas > 0 else { return (0, 0) }

        var fontes: [String: Bool] = [:]
        var visitados = Set<CGPDFDictionaryRef>()
        for numero in 1...paginas {
            if Task.isCancelled { break }
            guard let pagina = documento.page(at: numero)?.dictionary,
                  let recursos = herdado(pagina, "Resources"),
                  let dicionarioDeFontes = dicionario(recursos, "Font"),
                  visitados.insert(dicionarioDeFontes).inserted else { continue }

            CGPDFDictionaryApplyBlock(dicionarioDeFontes, { _, objeto, _ in
                guard !Task.isCancelled else { return false }
                var fonte: CGPDFDictionaryRef?
                guard CGPDFObjectGetValue(objeto, .dictionary, &fonte), let fonte else { return true }
                let nome = FontesDoPDF.nomeSemSubconjunto(nomeBase(fonte) ?? "sem nome \(fontes.count)")
                fontes[nome] = (fontes[nome] ?? false) || embutida(fonte)
                return true
            }, nil)
        }
        return (fontes.count, fontes.values.filter { $0 }.count)
    }

    /// Fonte embutida tem o arquivo no descritor (FontFile, FontFile2 ou FontFile3). Type3 é
    /// desenhada pelo próprio PDF e conta como embutida. Type0 olha a fonte descendente.
    private static func embutida(_ fonte: CGPDFDictionaryRef) -> Bool {
        switch nome(fonte, "Subtype") {
        case "Type3":
            return true
        case "Type0":
            var descendentes: CGPDFArrayRef?
            var primeira: CGPDFDictionaryRef?
            guard CGPDFDictionaryGetArray(fonte, "DescendantFonts", &descendentes), let descendentes,
                  CGPDFArrayGetDictionary(descendentes, 0, &primeira), let primeira else { return false }
            return temArquivo(primeira)
        default:
            return temArquivo(fonte)
        }
    }

    private static func temArquivo(_ fonte: CGPDFDictionaryRef) -> Bool {
        guard let descritor = dicionario(fonte, "FontDescriptor") else { return false }
        var fluxo: CGPDFStreamRef?
        let chaves: [String] = ["FontFile", "FontFile2", "FontFile3"]
        return chaves.contains { (chave: String) -> Bool in
            CGPDFDictionaryGetStream(descritor, chave, &fluxo)
        }
    }

    /// Recursos podem vir do nó pai da árvore de páginas.
    private static func herdado(_ pagina: CGPDFDictionaryRef, _ chave: String) -> CGPDFDictionaryRef? {
        var atual: CGPDFDictionaryRef? = pagina
        var profundidade = 0
        while let no = atual, profundidade < 32 {
            if let achado = dicionario(no, chave) { return achado }
            atual = dicionario(no, "Parent")
            profundidade += 1
        }
        return nil
    }

    private static func dicionario(_ origem: CGPDFDictionaryRef, _ chave: String) -> CGPDFDictionaryRef? {
        var resultado: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(origem, chave, &resultado) else { return nil }
        return resultado
    }

    private static func nome(_ origem: CGPDFDictionaryRef, _ chave: String) -> String? {
        var resultado: UnsafePointer<CChar>?
        guard CGPDFDictionaryGetName(origem, chave, &resultado), let resultado else { return nil }
        return String(cString: resultado)
    }

    private static func nomeBase(_ fonte: CGPDFDictionaryRef) -> String? {
        nome(fonte, "BaseFont")
    }
}
