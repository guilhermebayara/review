import CoreGraphics
import PDFKit
import Regras

/// A ficha do PDF no topo das Ferramentas: formato, páginas, tamanho, texto, fontes e versão.
/// O app lê pelo PDFKit e pelo Core Graphics; a escrita de cada valor está no módulo Regras.
struct FichaDoPDF: Equatable {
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

    @MainActor
    static func ler(_ documento: PDFDocument, bytes: Int) -> FichaDoPDF {
        let idioma = Idioma.doApp
        let tamanho = TamanhoDeArquivo.texto(bytes: bytes, idioma: idioma)
        let versao = VersaoDoPDF.texto(maior: documento.majorVersion, menor: documento.minorVersion)

        // Com senha de abertura, nada além do tamanho e da versão aparece antes de destrancar.
        guard !documento.isLocked else {
            return FichaDoPDF(formato: "?", paginas: "?", tamanho: tamanho, texto: "?", fontes: "?", versao: versao, protegido: true)
        }

        let total = documento.pageCount
        let lidas = min(total, limiteDePaginas)

        var formatos: [String] = []
        formatos.reserveCapacity(lidas)
        for indice in 0..<lidas {
            guard let pagina = documento.page(at: indice) else { continue }
            formatos.append(formatoDa(pagina, idioma: idioma))
        }

        let amostra = min(total, amostraDeTexto)
        var comTexto = 0
        for indice in 0..<amostra {
            let texto = documento.page(at: indice)?.string ?? ""
            if texto.contains(where: { !$0.isWhitespace }) { comTexto += 1 }
        }

        let fontes = documento.documentRef.map { LeitorDeFontes.contar($0, limite: lidas) } ?? (total: 0, embutidas: 0)

        return FichaDoPDF(
            formato: FormatoDePapel.resumo(formatos, idioma: idioma),
            paginas: String(total),
            tamanho: tamanho,
            texto: TextoDoPDF(paginasComTexto: comTexto, paginasLidas: amostra).texto(em: idioma),
            fontes: FontesDoPDF.resumo(total: fontes.total, embutidas: fontes.embutidas, idioma: idioma),
            versao: versao,
            protegido: false
        )
    }

    /// O formato de uma página, pela área visível (crop box).
    @MainActor
    static func formatoDa(_ pagina: PDFPage, idioma: Idioma = .doApp) -> String {
        let caixa = pagina.bounds(for: .cropBox)
        return FormatoDePapel.nome(largura: Double(caixa.width), altura: Double(caixa.height), idioma: idioma)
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
        for numero in 1...paginas {
            guard let pagina = documento.page(at: numero)?.dictionary,
                  let recursos = herdado(pagina, "Resources"),
                  let dicionarioDeFontes = dicionario(recursos, "Font") else { continue }

            CGPDFDictionaryApplyBlock(dicionarioDeFontes, { _, objeto, _ in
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
