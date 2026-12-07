import SwiftUI

enum Preferencias {
    /// Marcas da prova (cantos e grade). Ligadas é o padrão; vale para todas as janelas.
    static let marcas = "marcasDaProva"
}

/// A janela de um PDF, na base A "Documento no centro": miniaturas à esquerda, a página na mesa
/// e o painel de Ferramentas à direita.
struct JanelaDoDocumento: View {
    @State private var modelo: ModeloDoLeitor
    @SceneStorage("ferramentasVisiveis") private var ferramentasVisiveis = true
    @AppStorage(Preferencias.marcas) private var marcas = true

    init(documento: DocumentoPDF, arquivo: URL?) {
        _modelo = State(initialValue: ModeloDoLeitor(dados: documento.dados, arquivo: arquivo))
    }

    var body: some View {
        NavigationSplitView {
            BarraLateral(modelo: modelo)
                .navigationSplitViewColumnWidth(min: 180, ideal: 216, max: 320)
        } detail: {
            mesa
        }
        .inspector(isPresented: $modelo.ferramentasVisiveis) {
            PainelDeFerramentas(modelo: modelo)
                .inspectorColumnWidth(min: 260, ideal: 300, max: 380)
        }
        .toolbar { barra }
        .toolbar(removing: .title)
        .navigationTitle(modelo.nomeDoArquivo)
        .focusedSceneValue(modelo)
        .frame(minWidth: 900, minHeight: 600)
        .task {
            modelo.ferramentasVisiveis = ferramentasVisiveis
            modelo.preparar()
        }
        .onChange(of: modelo.ferramentasVisiveis) { _, visiveis in
            ferramentasVisiveis = visiveis
        }
        .onChange(of: modelo.buscaPedida) { _, pedida in
            if pedida { modelo.ferramentasVisiveis = true }
        }
    }

    @ViewBuilder
    private var mesa: some View {
        Group {
            if modelo.documento == nil {
                ContentUnavailableView(
                    "Não deu para abrir este PDF",
                    systemImage: "doc.questionmark",
                    description: Text("O arquivo pode estar danificado ou não ser um PDF.")
                )
            } else {
                LeitorPDF(modelo: modelo, marcasLigadas: marcas)
            }
        }
        .background(Color(nsColor: .mesa))
        .seloConferido(modelo.selo)
    }

    @ToolbarContentBuilder
    private var barra: some ToolbarContent {
        // Nome do arquivo e, abaixo, a linha de detalhe em mono ("p. 03/12 · A4 · 2,4 MB").
        ToolbarItem(placement: .navigation) {
            VStack(alignment: .leading, spacing: 0) {
                Text(modelo.nomeDoArquivo)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(modelo.linhaDeDetalhe)
                    .font(Mono.fonte(11))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: 320, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .sharedBackgroundVisibility(.hidden)

        // Grupo da mesa: marcas da prova e zoom.
        ToolbarItemGroup(placement: .primaryAction) {
            Toggle(isOn: $marcas) {
                Label {
                    Text("Marcas da prova")
                } icon: {
                    Image(nsImage: Self.iconeDaMira)
                }
            }
            .help("Mostrar marcas da prova (⌥⌘M)")

            Menu {
                Button("Ajustar à janela") { modelo.ajustarAJanela() }
                Divider()
                ForEach(ModeloDoLeitor.niveisDeZoom, id: \.self) { nivel in
                    Button("\(Int(nivel * 100))%") { modelo.definirEscala(nivel) }
                }
            } label: {
                Text(modelo.porcentagem)
                    .monospacedDigit()
            }
            .menuIndicator(.hidden)
            .help("Zoom")
            .disabled(modelo.documento == nil)
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItem(placement: .primaryAction) {
            Button {
                modelo.ferramentasVisiveis.toggle()
            } label: {
                Label("Ferramentas", systemImage: "square.grid.2x2")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.glassProminent)
            .help("Ferramentas. ⌘K busca uma ferramenta.")
        }
    }

    @MainActor private static let iconeDaMira = Mira.imagem(tamanho: 16, tracoNaCaixa: 1.7)
}
