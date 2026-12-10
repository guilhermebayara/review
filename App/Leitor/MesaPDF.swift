import AppKit
import PDFKit
import SwiftUI

/// O padrão do PDFKit entrega URLs ao navegador do sistema.
private final class DelegadoDaMesa: NSObject, PDFViewDelegate {
    func pdfViewWillClick(onLink sender: PDFView, with url: URL) {}
}

/// A mesa do revisor: o PDFView do sistema sobre a cor da mesa, com as marcas da prova por cima
/// (grade de 24 pt fora da folha e quatro cantoneiras em ciano 14 pt para fora de cada página).
/// As marcas ligam e desligam juntas pelo botão da mira ou por ⌥⌘M.
final class MesaPDF: PDFView {
    var aoMudarPagina: ((Int) -> Void)?
    var aoMudarEscala: ((CGFloat, Bool) -> Void)?

    private let delegadoDaMesa = DelegadoDaMesa()
    let marcas = MarcasDaProva()
    private var observadores: [NSObjectProtocol] = []
    private var observadorDaRolagem: NSObjectProtocol?
    private weak var areaObservada: NSClipView?
    /// Se a mesa já foi posta no começo do documento depois de ganhar tamanho.
    private var posicionada = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        displayMode = .singlePageContinuous
        displaysPageBreaks = true
        // Espaço para as cantoneiras (14 pt fora da folha, 22 pt de lado) entre uma página e outra.
        pageBreakMargins = NSEdgeInsets(top: 40, left: 40, bottom: 40, right: 40)
        backgroundColor = .mesa
        autoScales = true

        marcas.mesa = self
        addSubview(marcas)

        delegate = delegadoDaMesa
        observadores = [
            observar(.PDFViewPageChanged, objeto: self) { $0.paginaMudou() },
            observar(.PDFViewScaleChanged, objeto: self) { $0.escalaMudou() },
            observar(.PDFViewVisiblePagesChanged, objeto: self) { $0.redesenharMarcas() },
            observar(.PDFViewDocumentChanged, objeto: self) { $0.documentoMudou() },
        ]
    }

    private func observar(_ aviso: Notification.Name, objeto: AnyObject,
                          acao: @escaping @MainActor @Sendable (MesaPDF) -> Void) -> NSObjectProtocol {
        NotificationCenter.default.addObserver(forName: aviso, object: objeto, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { acao(self) } }
        }
    }

    private func removerObservadores() {
        observadores.forEach(NotificationCenter.default.removeObserver)
        observadores.removeAll()
        if let observadorDaRolagem { NotificationCenter.default.removeObserver(observadorDaRolagem) }
        observadorDaRolagem = nil
        areaObservada = nil
    }

    isolated deinit { removerObservadores() }

    func desmontar() {
        removerObservadores()
        aoMudarPagina = nil
        aoMudarEscala = nil
        restauracaoPendente = nil
        delegate = nil
        document = nil
    }

    // O PDFKit também monta ações de consulta e serviços com o texto selecionado.
    // Conserva os títulos traduzidos e os alvos nativos das ações locais de visualização.
    private static let acoesLocais: Set<String> = [
        "zoomIn:", "zoomOut:", "_setAutoSize:", "_setActualSize:",
        "_setSinglePage:", "_setSinglePageScrolling:", "_setDoublePage:", "_setDoublePageScrolling:",
        "goToNextPage:", "goToPreviousPage:",
    ]

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let original = super.menu(for: event) else { return nil }
        let local = NSMenu()
        local.allowsContextMenuPlugIns = false
        local.automaticallyInsertsWritingToolsItems = false
        var separar = false
        for item in original.items {
            if item.isSeparatorItem {
                separar = !local.items.isEmpty
            } else if item.submenu == nil, let acao = item.action,
                      Self.acoesLocais.contains(NSStringFromSelector(acao)), let copia = item.copy() as? NSMenuItem {
                if separar { local.addItem(.separator()) }
                local.addItem(copia)
                separar = false
            }
        }
        return local
    }

    // A seleção do documento fica na mesa.
    override func copy(_ sender: Any?) {}

    override func perform(_ action: PDFAction) {
        guard !(action is PDFActionURL), !(action is PDFActionRemoteGoTo) else { return }
        super.perform(action)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("MesaPDF só nasce em código") }

    // Sem override de `document`: o PDFKit lê essa propriedade fora da thread principal (na
    // detecção de campos de formulário), e um override numa view do main actor derruba o app.
    // A troca de documento chega pelo aviso PDFViewDocumentChanged.
    private func documentoMudou() {
        posicionada = false
        needsLayout = true
        observarRolagem()
        // A rolagem interna pode nascer depois deste aviso: mais uma tentativa no próximo ciclo.
        Task { @MainActor [weak self] in self?.observarRolagem() }
    }

    override func layout() {
        super.layout()
        // O PDFView põe a própria rolagem por dentro; as marcas ficam sempre por cima dela.
        if subviews.last !== marcas {
            addSubview(marcas, positioned: .above, relativeTo: nil)
        }
        marcas.frame = bounds
        marcas.needsDisplay = true
        observarRolagem()

        // A mesa nasce com tamanho zero. O PDFView ajusta a escala quando ganha tamanho, mas a
        // rolagem fica onde o cálculo com tamanho zero deixou, e o documento abria no meio.
        // Na primeira vez com tamanho de verdade, a mesa vai para a página 1, ajustada à janela.
        // É intencional abrir sempre assim: lembrar a última posição fica para o leitor completo.
        if !posicionada, document?.isLocked == false, bounds.width > 0, bounds.height > 0 {
            posicionada = true
            Task { @MainActor [weak self] in self?.irParaOComeco() }
        }
    }

    // MARK: - Ponto de leitura

    /// Onde a leitura estava antes de uma mudança de tamanho.
    private enum Ancora {
        /// No começo do documento, com a margem de cima à vista (e as cantoneiras de cima).
        case topo
        /// O ponto do documento que estava no alto da mesa.
        case ponto(PDFDestination)
    }

    /// Restauração pendente depois de uma mudança de tamanho, para juntar várias numa só.
    private var restauracaoPendente: Ancora?

    /// Quando a mesa muda de tamanho (Ferramentas ou barra lateral abrindo e fechando, janela
    /// redimensionada), o PDFView refaz o zoom ajustado e perdia o lugar. O ponto do documento
    /// que estava no alto da mesa continua no alto depois da mudança; o zoom pode mudar.
    override func setFrameSize(_ novoTamanho: NSSize) {
        guard posicionada, document?.isLocked == false, novoTamanho != frame.size, frame.size.width > 0,
              let ancora = restauracaoPendente ?? ancoraAtual() else {
            super.setFrameSize(novoTamanho)
            return
        }
        super.setFrameSize(novoTamanho)
        if autoScales {
            scaleFactor = scaleFactorForSizeToFit
            autoScales = true
        }
        layoutDocumentView()
        voltar(a: ancora)

        // O PDFView ainda pode reajustar depois deste ciclo; a âncora volta mais uma vez no próximo.
        guard restauracaoPendente == nil else { return }
        restauracaoPendente = ancora
        Task { @MainActor [weak self] in
            guard let self, let ancora = self.restauracaoPendente else { return }
            self.restauracaoPendente = nil
            self.voltar(a: ancora)
        }
    }

    private func ancoraAtual() -> Ancora? {
        if estaNoTopo() { return .topo }
        let alto = NSPoint(x: bounds.minX, y: isFlipped ? bounds.minY : bounds.maxY)
        guard let pagina = page(for: alto, nearest: true) else { return nil }
        return .ponto(PDFDestination(page: pagina, at: convert(alto, to: pagina)))
    }

    private func voltar(a ancora: Ancora) {
        switch ancora {
        case .topo: rolarAoTopo()
        case .ponto(let destino): go(to: destino)
        }
        marcas.needsDisplay = true
    }

    /// Página 1, do topo, ajustada à janela, com a margem de cima à vista para as cantoneiras.
    func irParaOComeco() {
        guard let document, !document.isLocked, document.pageCount > 0, let primeira = document.page(at: 0) else { return }
        autoScales = true
        go(to: primeira)
        rolarAoTopo()
        paginaMudou()
        escalaMudou()
        observarRolagem()
    }

    // MARK: - Rolagem

    /// Ir a um ponto da página põe esse ponto colado no alto da mesa e esconde a margem de cima,
    /// onde ficam as cantoneiras da página 1. Para o começo, a rolagem vai ao topo do documento.
    private func rolarAoTopo() {
        guard let area = documentView?.enclosingScrollView?.contentView, let documento = documentView else { return }
        let y = documento.isFlipped ? documento.bounds.minY : documento.bounds.maxY - area.bounds.height
        area.scroll(to: NSPoint(x: area.bounds.origin.x, y: y))
        documentView?.enclosingScrollView?.reflectScrolledClipView(area)
        marcas.needsDisplay = true
    }

    private func estaNoTopo() -> Bool {
        guard let area = documentView?.enclosingScrollView?.contentView, let documento = documentView else { return false }
        if documento.isFlipped { return area.bounds.minY <= documento.bounds.minY + 1 }
        return area.bounds.maxY >= documento.bounds.maxY - 1
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        marcas.needsDisplay = true
    }

    // MARK: - Zoom

    func ajustarAJanela() {
        autoScales = true
        escalaMudou()
    }

    func definirEscala(_ escala: CGFloat) {
        autoScales = false
        scaleFactor = escala
    }

    // MARK: - Avisos

    private func paginaMudou() {
        observarRolagem()
        guard let documento = document, !documento.isLocked, let pagina = currentPage else { return }
        aoMudarPagina?(documento.index(for: pagina))
        marcas.needsDisplay = true
    }

    private func escalaMudou() {
        aoMudarEscala?(scaleFactor, autoScales)
        marcas.needsDisplay = true
    }

    private func redesenharMarcas() {
        observarRolagem()
        marcas.needsDisplay = true
    }

    /// A rolagem do PDFView não avisa por notificação própria: as marcas acompanham pelos
    /// limites da área de rolagem.
    private func observarRolagem() {
        guard document != nil, let area = documentView?.enclosingScrollView?.contentView, area !== areaObservada else { return }
        if let observadorDaRolagem { NotificationCenter.default.removeObserver(observadorDaRolagem) }
        area.postsBoundsChangedNotifications = true
        observadorDaRolagem = observar(NSView.boundsDidChangeNotification, objeto: area) { $0.redesenharMarcas() }
        areaObservada = area
    }
}

/// As marcas da prova, desenhadas por cima do PDFView sem receber clique.
final class MarcasDaProva: NSView {
    weak var mesa: PDFView?

    var ligadas = true {
        didSet { if ligadas != oldValue { needsDisplay = true } }
    }

    static let passoDaGrade: CGFloat = 24
    static let ladoDaCantoneira: CGFloat = 22
    static let afastamentoDaCantoneira: CGFloat = 14
    static let tracoDaCantoneira: CGFloat = 1.5

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard ligadas, let mesa, mesa.document?.isLocked == false,
              let contexto = NSGraphicsContext.current?.cgContext else { return }

        let paginas = mesa.visiblePages
            .map { pagina in convert(mesa.convert(pagina.bounds(for: mesa.displayBox), from: pagina), from: mesa) }
            .filter { $0.width > 1 && $0.height > 1 }
        // Na primeira passada o PDFView ainda não pôs as folhas, e a grade sem o recorte delas
        // cobria a página. Sem folha à vista, nada é desenhado; o aviso de páginas visíveis traz
        // a passada seguinte, já com elas.
        guard !paginas.isEmpty else { return }

        // Grade só fora das folhas.
        contexto.saveGState()
        let foraDasFolhas = CGMutablePath()
        foraDasFolhas.addRect(bounds)
        paginas.forEach { foraDasFolhas.addRect($0) }
        contexto.addPath(foraDasFolhas)
        contexto.clip(using: .evenOdd)
        contexto.setFillColor(NSColor.gradeDaMesa.cgColor)
        let passo = Self.passoDaGrade
        var x = (dirtyRect.minX / passo).rounded(.down) * passo
        while x <= dirtyRect.maxX {
            contexto.fill(CGRect(x: x, y: dirtyRect.minY, width: 1, height: dirtyRect.height))
            x += passo
        }
        var y = (dirtyRect.minY / passo).rounded(.down) * passo
        while y <= dirtyRect.maxY {
            contexto.fill(CGRect(x: dirtyRect.minX, y: y, width: dirtyRect.width, height: 1))
            y += passo
        }
        contexto.restoreGState()

        // Cantoneiras em ciano.
        let cantoneiras = Cantoneiras(lado: Self.ladoDaCantoneira, afastamento: Self.afastamentoDaCantoneira)
        contexto.setStrokeColor(NSColor.cianoTraco.cgColor)
        contexto.setLineWidth(Self.tracoDaCantoneira)
        contexto.setLineCap(.butt)
        for pagina in paginas {
            contexto.addPath(cantoneiras.path(in: pagina).cgPath)
        }
        contexto.strokePath()
    }
}

/// A mesa dentro do SwiftUI.
struct LeitorPDF: NSViewRepresentable {
    let modelo: ModeloDoLeitor
    let marcasLigadas: Bool

    func makeNSView(context: Context) -> MesaPDF {
        let mesa = MesaPDF(frame: .zero)
        mesa.document = modelo.documento
        modelo.conectar(mesa)
        mesa.marcas.ligadas = marcasLigadas
        return mesa
    }

    static func dismantleNSView(_ mesa: MesaPDF, coordinator: ()) {
        mesa.desmontar()
    }

    func updateNSView(_ mesa: MesaPDF, context: Context) {
        mesa.marcas.ligadas = marcasLigadas
    }
}
