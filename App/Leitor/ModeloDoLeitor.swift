import AppKit
import Observation
import PDFKit
import Regras

/// O PDFKit consulta essa permissão também nos comandos de seleção do menu contextual.
private final class PDFDaMesa: PDFDocument {
    override var allowsCopying: Bool { false }

    // PDFView percorre as páginas ao receber o documento. Resolve as referências na mesma
    // instância que a mesa vai receber, enquanto ela ainda pertence só a esta tarefa.
    @concurrent static func abrir(_ dados: Data, senha: String? = nil) async -> sending PDFDocument? {
        guard !Task.isCancelled, let documento = PDFDaMesa(data: dados) else { return nil }
        if documento.isLocked {
            guard let senha else { return documento }
            guard documento.unlock(withPassword: senha) else { return nil }
        }
        if let pdf = documento.documentRef {
            for indice in 0..<pdf.numberOfPages {
                guard !Task.isCancelled else { return nil }
                _ = pdf.page(at: indice + 1)
            }
        }
        return documento
    }
}

/// O estado de uma janela de documento: o PDF, a página atual, o zoom, a ficha e o selo.
/// A mesa (PDFView) avisa o modelo quando a página ou o zoom mudam; as miniaturas e os menus
/// pedem ao modelo para ir a uma página ou mudar o zoom.
@MainActor
@Observable
final class ModeloDoLeitor {
    private let dados: Data
    private(set) var documento: PDFDocument?
    private(set) var abrindo = true
    var bloqueado: Bool { documento?.isLocked == true }
    let nomeDoArquivo: String
    /// Tamanho e versão aparecem na abertura. A tarefa da janela completa a ficha.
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
    @ObservationIgnored private let miniaturas = NSCache<NSNumber, NSImage>()
    @ObservationIgnored private var tarefaDoSelo: Task<Void, Never>?
    @ObservationIgnored private let leitura: LeituraDePaginas

    /// Leve de propósito: o SwiftUI pode criar o modelo mais de uma vez antes de guardar um.
    /// A tarefa da janela abre os bytes só no modelo que ficou na tela.
    init(dados: Data, arquivo: URL?) {
        self.dados = dados
        nomeDoArquivo = arquivo?.lastPathComponent ?? String(localized: "Sem título.pdf")
        leitura = LeituraDePaginas(dados: dados)
        miniaturas.countLimit = 64
    }

    isolated deinit { tarefaDoSelo?.cancel() }

    func abrir() async {
        guard abrindo else { return }
        let aberto = await PDFDaMesa.abrir(dados)
        guard !Task.isCancelled else { return }
        documento = aberto
        abrindo = false
    }

    func destrancar(_ senha: String) async -> Bool {
        guard bloqueado, await leitura.destrancar(senha),
              let aberto = await PDFDaMesa.abrir(dados, senha: senha), !Task.isCancelled else { return false }
        documento = aberto
        return true
    }

    func preparar() async {
        guard let documento, !Task.isCancelled else { return }
        if ficha == nil { ficha = FichaDoPDF.inicial(documento, bytes: dados.count) }
        guard !bloqueado, let completa = await leitura.lerFicha(),
              !Task.isCancelled else { return }
        ficha = completa
    }

    var totalDePaginas: Int {
        guard !bloqueado, let documento, !documento.isLocked else { return 0 }
        return documento.pageCount
    }

    private func pagina(_ indice: Int) -> PDFPage? {
        guard (0..<totalDePaginas).contains(indice) else { return nil }
        return documento?.page(at: indice)
    }

    /// "p. 03/12 · A4 · 2,4 MB", em mono na barra do documento.
    var linhaDeDetalhe: String {
        guard let ficha, !ficha.protegido, totalDePaginas > 0 else {
            return ficha?.tamanho ?? ""
        }
        let formato = pagina(paginaAtual).map { FichaDoPDF.formatoDa($0) } ?? ""
        return Numeracao.linhaDeDetalhe(pagina: paginaAtual + 1, total: totalDePaginas, formato: formato, tamanho: ficha.tamanho)
    }

    var porcentagem: String { Int(exactly: (escala * 100).rounded()).map { "\($0)%" } ?? "?" }

    // MARK: - Ligação com a mesa

    func conectar(_ mesa: MesaPDF) {
        self.mesa = mesa
        mesa.aoMudarPagina = { [weak self] indice in
            guard let self, (0..<self.totalDePaginas).contains(indice) else { return }
            self.paginaAtual = indice
        }
        mesa.aoMudarEscala = { [weak self] escala, ajustado in
            self?.escala = escala
            self?.ajustadoAJanela = ajustado
        }
    }

    // MARK: - Navegação

    func irPara(pagina indice: Int) {
        guard let pagina = pagina(indice) else { return }
        mesa?.go(to: pagina)
        paginaAtual = indice
    }

    func miniatura(_ indice: Int, largura: CGFloat) async -> NSImage? {
        guard (0..<totalDePaginas).contains(indice), !Task.isCancelled else { return nil }
        let chave = NSNumber(value: indice)
        if let pronta = miniaturas.object(forKey: chave) { return pronta }
        guard let pixels = await leitura.miniatura(indice, largura: largura), !Task.isCancelled else { return nil }
        let imagem = NSImage(cgImage: pixels, size: .zero)
        miniaturas.setObject(imagem, forKey: chave)
        return imagem
    }

    /// Limita a altura reservada pela grade mesmo em páginas muito estreitas.
    func proporcao(_ indice: Int) -> CGFloat {
        guard let pagina = pagina(indice), let razao = GeometriaDaMiniatura.proporcao(pagina) else { return 1.414 }
        return min(4, max(0.25, razao))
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

    func encerrar() {
        tarefaDoSelo?.cancel()
        tarefaDoSelo = nil
        selo = nil
    }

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
