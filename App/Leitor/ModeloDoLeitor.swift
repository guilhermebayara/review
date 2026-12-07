import AppKit
import Observation
import PDFKit
import Regras

/// O estado de uma janela de documento: o PDF, a página atual, o zoom, a ficha e o selo.
/// A mesa (PDFView) avisa o modelo quando a página ou o zoom mudam; as miniaturas e os menus
/// pedem ao modelo para ir a uma página ou mudar o zoom.
@MainActor
@Observable
final class ModeloDoLeitor {
    let documento: PDFDocument?
    let nomeDoArquivo: String
    /// Preenchida em `preparar()`, depois que a janela aparece.
    private(set) var ficha: FichaDoPDF?

    /// Índice a partir de zero.
    private(set) var paginaAtual = 0
    /// 1 é 100%.
    private(set) var escala: CGFloat = 1
    private(set) var ajustadoAJanela = true
    private(set) var selo: Selo?
    /// Painel de Ferramentas aberto. A janela guarda o valor entre aberturas.
    var ferramentasVisiveis = true
    /// Barra lateral das miniaturas aberta. A janela guarda o valor entre aberturas.
    var barraVisivel = true
    /// Ligado por ⌘K: a janela mostra as Ferramentas e o painel põe o foco na busca e desliga.
    var buscaPedida = false

    @ObservationIgnored private weak var mesa: MesaPDF?
    @ObservationIgnored private var miniaturas: [Int: NSImage] = [:]
    @ObservationIgnored private var tarefaDoSelo: Task<Void, Never>?
    @ObservationIgnored private let bytes: Int

    /// Leve de propósito: o SwiftUI pode criar o modelo mais de uma vez antes de guardar um.
    /// O PDFDocument lê o arquivo aos poucos; a ficha, que percorre as páginas, fica para depois.
    init(dados: Data, arquivo: URL?) {
        documento = PDFDocument(data: dados)
        nomeDoArquivo = arquivo?.lastPathComponent ?? String(localized: "Sem título.pdf")
        bytes = dados.count
    }

    func preparar() {
        guard ficha == nil, let documento else { return }
        ficha = FichaDoPDF.ler(documento, bytes: bytes)
    }

    var totalDePaginas: Int { documento?.pageCount ?? 0 }

    /// "p. 03/12 · A4 · 2,4 MB", em mono na barra do documento.
    var linhaDeDetalhe: String {
        guard let documento, let ficha, !ficha.protegido, totalDePaginas > 0 else {
            return ficha?.tamanho ?? ""
        }
        let formato = documento.page(at: paginaAtual).map { FichaDoPDF.formatoDa($0) } ?? ""
        return Numeracao.linhaDeDetalhe(pagina: paginaAtual + 1, total: totalDePaginas, formato: formato, tamanho: ficha.tamanho)
    }

    var porcentagem: String { "\(Int((escala * 100).rounded()))%" }

    // MARK: - Ligação com a mesa

    func conectar(_ mesa: MesaPDF) {
        self.mesa = mesa
        mesa.aoMudarPagina = { [weak self] indice in self?.paginaAtual = indice }
        mesa.aoMudarEscala = { [weak self] escala, ajustado in
            self?.escala = escala
            self?.ajustadoAJanela = ajustado
        }
    }

    // MARK: - Navegação

    func irPara(pagina indice: Int) {
        guard let pagina = documento?.page(at: indice) else { return }
        mesa?.go(to: pagina)
        paginaAtual = indice
    }

    func miniatura(_ indice: Int, largura: CGFloat) -> NSImage? {
        if let pronta = miniaturas[indice] { return pronta }
        guard let pagina = documento?.page(at: indice) else { return nil }
        let caixa = pagina.bounds(for: .cropBox)
        guard caixa.width > 0, caixa.height > 0 else { return nil }
        // O dobro da largura na tela, para a tela Retina.
        let lado = largura * 2
        let tamanho = NSSize(width: lado, height: lado * caixa.height / caixa.width)
        let imagem = pagina.thumbnail(of: tamanho, for: .cropBox)
        miniaturas[indice] = imagem
        return imagem
    }

    /// Altura sobre largura da página, para a miniatura ocupar o espaço certo antes de desenhar.
    func proporcao(_ indice: Int) -> CGFloat {
        guard let caixa = documento?.page(at: indice)?.bounds(for: .cropBox), caixa.width > 0 else { return 1.414 }
        let girada = (documento?.page(at: indice)?.rotation ?? 0) % 180 != 0
        return girada ? caixa.width / caixa.height : caixa.height / caixa.width
    }

    // MARK: - Zoom

    static let niveisDeZoom: [CGFloat] = [0.5, 0.75, 1, 1.25, 1.5, 2, 4]

    func ajustarAJanela() { mesa?.ajustarAJanela() }
    func tamanhoReal() { mesa?.definirEscala(1) }
    func definirEscala(_ escala: CGFloat) { mesa?.definirEscala(escala) }
    func aumentarZoom() { mesa?.zoomIn(nil) }
    func diminuirZoom() { mesa?.zoomOut(nil) }

    // MARK: - Ferramentas e selo

    func pedirBusca() { buscaPedida = true }

    /// Mostra o selo por alguns segundos.
    func mostrar(_ selo: Selo) {
        self.selo = selo
        tarefaDoSelo?.cancel()
        tarefaDoSelo = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.selo = nil
        }
    }
}
