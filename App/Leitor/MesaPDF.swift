import AppKit
import PDFKit
import SwiftUI

/// A mesa do revisor: o PDFView do sistema sobre a cor da mesa, com as marcas da prova por cima
/// (grade de 24 pt fora da folha e quatro cantoneiras em ciano 14 pt para fora de cada página).
/// As marcas ligam e desligam juntas pelo botão da mira ou por ⌥⌘M.
final class MesaPDF: PDFView {
    var aoMudarPagina: ((Int) -> Void)?
    var aoMudarEscala: ((CGFloat, Bool) -> Void)?

    let marcas = MarcasDaProva()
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

        let central = NotificationCenter.default
        central.addObserver(self, selector: #selector(paginaMudou), name: .PDFViewPageChanged, object: self)
        central.addObserver(self, selector: #selector(escalaMudou), name: .PDFViewScaleChanged, object: self)
        central.addObserver(self, selector: #selector(redesenharMarcas), name: .PDFViewVisiblePagesChanged, object: self)
        central.addObserver(self, selector: #selector(documentoMudou), name: .PDFViewDocumentChanged, object: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("MesaPDF só nasce em código") }

    // Sem override de `document`: o PDFKit lê essa propriedade fora da thread principal (na
    // detecção de campos de formulário), e um override numa view do main actor derruba o app.
    // A troca de documento chega pelo aviso PDFViewDocumentChanged.
    @objc private func documentoMudou() {
        posicionada = false
        needsLayout = true
        observarRolagem()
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
        if !posicionada, document != nil, bounds.width > 0, bounds.height > 0 {
            posicionada = true
            Task { @MainActor [weak self] in self?.irParaOComeco() }
        }
    }

    // MARK: - Ponto de leitura

    /// Restauração pendente depois de uma mudança de tamanho, para juntar várias numa só.
    private var restauracaoPendente: PDFDestination?

    /// Quando a mesa muda de tamanho (Ferramentas ou barra lateral abrindo e fechando, janela
    /// redimensionada), o PDFView refaz o zoom ajustado e perdia o lugar. O ponto do documento
    /// que estava no alto da mesa continua no alto depois da mudança; o zoom pode mudar.
    override func setFrameSize(_ novoTamanho: NSSize) {
        guard posicionada, document != nil, novoTamanho != frame.size, frame.size.width > 0,
              let ancora = restauracaoPendente ?? pontoDeLeitura() else {
            super.setFrameSize(novoTamanho)
            return
        }
        super.setFrameSize(novoTamanho)
        if autoScales {
            scaleFactor = scaleFactorForSizeToFit
            autoScales = true
        }
        layoutDocumentView()
        go(to: ancora)

        // O PDFView ainda pode reajustar depois deste ciclo; a âncora volta mais uma vez no próximo.
        guard restauracaoPendente == nil else { return }
        restauracaoPendente = ancora
        Task { @MainActor [weak self] in
            guard let self, let destino = self.restauracaoPendente else { return }
            self.restauracaoPendente = nil
            self.go(to: destino)
            self.marcas.needsDisplay = true
        }
    }

    /// O ponto do documento no alto da mesa, como destino para voltar a ele.
    private func pontoDeLeitura() -> PDFDestination? {
        let alto = NSPoint(x: bounds.minX, y: isFlipped ? bounds.minY : bounds.maxY)
        guard let pagina = page(for: alto, nearest: true) else { return nil }
        return PDFDestination(page: pagina, at: convert(alto, to: pagina))
    }

    /// Página 1, do topo, ajustada à janela.
    func irParaOComeco() {
        guard let primeira = document?.page(at: 0) else { return }
        autoScales = true
        let caixa = primeira.bounds(for: displayBox)
        go(to: PDFDestination(page: primeira, at: NSPoint(x: caixa.minX, y: caixa.maxY)))
        paginaMudou()
        escalaMudou()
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

    @objc private func paginaMudou() {
        guard let documento = document, let pagina = currentPage else { return }
        aoMudarPagina?(documento.index(for: pagina))
        marcas.needsDisplay = true
    }

    @objc private func escalaMudou() {
        aoMudarEscala?(scaleFactor, autoScales)
        marcas.needsDisplay = true
    }

    @objc private func redesenharMarcas() {
        marcas.needsDisplay = true
    }

    /// A rolagem do PDFView não avisa por notificação própria: as marcas acompanham pelos
    /// limites da área de rolagem.
    private func observarRolagem() {
        guard let area = documentView?.enclosingScrollView?.contentView, area !== areaObservada else { return }
        if let anterior = areaObservada {
            NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: anterior)
        }
        area.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(redesenharMarcas), name: NSView.boundsDidChangeNotification, object: area)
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
        guard ligadas, let mesa, mesa.document != nil,
              let contexto = NSGraphicsContext.current?.cgContext else { return }

        let paginas = mesa.visiblePages.map { pagina in
            convert(mesa.convert(pagina.bounds(for: mesa.displayBox), from: pagina), from: mesa)
        }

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

    func updateNSView(_ mesa: MesaPDF, context: Context) {
        mesa.marcas.ligadas = marcasLigadas
    }
}
