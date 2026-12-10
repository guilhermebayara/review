import AppKit
import SwiftUI

enum Preferencias {
    /// Marcas da prova (cantos e grade). Ligadas é o padrão; vale para todas as janelas.
    static let marcas = "marcasDaProva"
}

/// A janela de um PDF, na base A "Documento no centro": miniaturas à esquerda, a página na mesa
/// e o painel de Ferramentas à direita. A casca é desenhada pelo app, como no BFO: barra de título
/// oculta, os três botões da janela na linha do topo de 52 pt, barra lateral, linha do documento e
/// painel nas cores do artboard.
struct JanelaDoDocumento: View {
    @State private var modelo: ModeloDoLeitor
    @SceneStorage("ferramentasVisiveis") private var ferramentasVisiveis = true
    @SceneStorage("barraVisivel") private var barraVisivel = true
    @AppStorage(Preferencias.marcas) private var marcas = true

    init(documento: DocumentoPDF, arquivo: URL?) {
        _modelo = State(initialValue: ModeloDoLeitor(dados: documento.dados, arquivo: arquivo))
    }

    var body: some View {
        HStack(spacing: 0) {
            if modelo.barraVisivel {
                BarraLateral(modelo: modelo)
                    .frame(width: Medidas.larguraDaBarraLateral)
                    .background(Cores.painel)
                Fio()
            }
            VStack(spacing: 0) {
                BarraDoDocumento(modelo: modelo, marcas: $marcas)
                Fio(direcao: .horizontal)
                HStack(spacing: 0) {
                    mesa
                    if modelo.ferramentasVisiveis {
                        Fio()
                        PainelDeFerramentas(modelo: modelo)
                            .frame(width: Medidas.larguraDasFerramentas)
                            .background(Cores.painel)
                    }
                }
            }
        }
        .foregroundStyle(Cores.tinta)
        .background(Cores.fundo)
        .background(MolduraDaJanela())
        .ignoresSafeArea()
        .navigationTitle(modelo.nomeDoArquivo)
        .focusedSceneValue(modelo)
        .frame(minWidth: 960, minHeight: 620)
        .onAppear {
            modelo.ferramentasVisiveis = ferramentasVisiveis
            modelo.barraVisivel = barraVisivel
        }
        .task { await modelo.abrir() }
        .task(id: modelo.documento.map(ObjectIdentifier.init)) { await modelo.preparar() }
        .onDisappear { modelo.encerrar() }
        .onChange(of: modelo.ferramentasVisiveis) { _, visiveis in ferramentasVisiveis = visiveis }
        .onChange(of: modelo.barraVisivel) { _, visivel in barraVisivel = visivel }
        .onChange(of: modelo.buscaPedida) { _, pedida in
            if pedida { modelo.ferramentasVisiveis = true }
        }
    }

    @ViewBuilder
    private var mesa: some View {
        Group {
            if modelo.abrindo {
                ProgressView("Abrindo PDF…")
            } else if modelo.documento == nil {
                ContentUnavailableView(
                    "Não deu para abrir este PDF",
                    systemImage: "doc.questionmark",
                    description: Text("O arquivo pode estar danificado ou não ser um PDF.")
                )
            } else if modelo.bloqueado {
                DesbloqueioDoPDF(modelo: modelo)
            } else {
                LeitorPDF(modelo: modelo, marcasLigadas: marcas)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .mesa))
        .seloConferido(modelo.selo)
    }
}

/// O documento da mesa e o documento de trabalho são destrancados com a mesma entrada.
struct DesbloqueioDoPDF: View {
    let modelo: ModeloDoLeitor
    @State private var senha = ""
    @State private var tentativa: String?
    @State private var recusada = false

    var body: some View {
        VStack(spacing: 12) {
            Label("PDF protegido por senha", systemImage: "lock")
            SecureField("Senha do PDF", text: $senha)
                .onSubmit { enviar() }
            if tentativa != nil { ProgressView("Abrindo PDF…") }
            if recusada { Text("Senha incorreta. Tente novamente.") }
            Button("Destrancar") { enviar() }
                .disabled(tentativa != nil || senha.isEmpty)
        }
        .frame(width: 240)
        .task(id: tentativa) {
            guard let tentativa else { return }
            recusada = !(await modelo.destrancar(tentativa))
            self.tentativa = nil
        }
    }

    private func enviar() {
        guard tentativa == nil, !senha.isEmpty else { return }
        tentativa = senha
        senha = ""
        recusada = false
    }
}

/// A linha do documento, no alto da mesa: nome do arquivo com a linha de detalhe em mono à
/// esquerda; à direita, a cápsula da mesa (marcas da prova e zoom) e o botão Ferramentas.
private struct BarraDoDocumento: View {
    let modelo: ModeloDoLeitor
    @Binding var marcas: Bool

    var body: some View {
        HStack(spacing: 12) {
            if !modelo.barraVisivel {
                // Sem a barra lateral, os três botões da janela ficam nesta linha.
                Color.clear.frame(width: Medidas.recuoDosBotoesDaJanela - 14)
                Button { modelo.barraVisivel = true } label: {
                    Image(systemName: "sidebar.left")
                }
                .buttonStyle(BotaoDeIcone())
                .help("Mostrar barra lateral (⌃⌘S)")
                .accessibilityLabel("Mostrar barra lateral")
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(modelo.nomeDoArquivo)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(modelo.linhaDeDetalhe)
                    .font(Mono.fonte(11))
                    .foregroundStyle(Cores.tintaTerciaria)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 12)

            Capsula {
                Button { marcas.toggle() } label: {
                    Image(nsImage: Self.iconeDaMira)
                        .renderingMode(.template)
                }
                .buttonStyle(BotaoDaCapsula(ligado: marcas))
                .help("Mostrar marcas da prova (⌥⌘M)")
                .accessibilityLabel("Marcas da prova")
                .accessibilityAddTraits(marcas ? .isSelected : [])

                Menu {
                    Button("Ajustar à janela") { modelo.ajustarAJanela() }
                    Divider()
                    ForEach(ModeloDoLeitor.niveisDeZoom, id: \.self) { nivel in
                        Button { modelo.definirEscala(nivel) } label: {
                            Text(verbatim: "\(Int(nivel * 100))%")
                        }
                    }
                } label: {
                    Text(modelo.porcentagem)
                        .monospacedDigit()
                }
                .menuStyle(.button)
                .buttonStyle(BotaoDaCapsula())
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Zoom")
                .accessibilityLabel("Zoom, \(modelo.porcentagem)")
                .disabled(modelo.totalDePaginas == 0)
            }

            Button {
                modelo.ferramentasVisiveis.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2")
                    Text("Ferramentas")
                    Text(verbatim: "⌘K").fontWeight(.regular).opacity(0.8)
                }
            }
            .buttonStyle(BotaoPrincipal())
            .accessibilityLabel(modelo.ferramentasVisiveis ? String(localized: "Ocultar Ferramentas") : String(localized: "Mostrar Ferramentas"))
            .help(modelo.ferramentasVisiveis ? String(localized: "Ocultar Ferramentas (⌃⌘I)") : String(localized: "Mostrar Ferramentas (⌃⌘I)"))
        }
        .padding(.horizontal, 14)
        .frame(height: Medidas.linhaDoTopo)
        .background(Cores.barraDoDocumento)
        .arrastaAJanela()
    }

    @MainActor private static let iconeDaMira = Mira.imagem(tamanho: 16, tracoNaCaixa: 1.7)
}
