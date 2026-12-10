import SwiftUI

/// Menus do Review. As marcas da prova e o zoom ficam no menu Visualizar, com os atalhos de
/// sempre do Mac; ⌘K leva à busca de ferramentas.
struct ComandosDoReview: Commands {
    @AppStorage(Preferencias.marcas) private var marcas = true
    @FocusedValue(ModeloDoLeitor.self) private var leitor

    var body: some Commands {
        // O item padrão do painel lateral (InspectorCommands) saía com tradução misturada do
        // sistema ("Inspetor de Show"). O Review usa o próprio, com o nome do painel. Os textos
        // dos menus estão no catálogo (Recursos/Localizable.xcstrings), em inglês e português.
        CommandGroup(after: .toolbar) {
            Button(leitor?.barraVisivel == false ? String(localized: "Mostrar Barra Lateral") : String(localized: "Ocultar Barra Lateral")) {
                leitor?.barraVisivel.toggle()
            }
            .keyboardShortcut("s", modifiers: [.control, .command])
            .disabled(leitor == nil)

            Button(leitor?.ferramentasVisiveis == false ? String(localized: "Mostrar Ferramentas") : String(localized: "Ocultar Ferramentas")) {
                leitor?.ferramentasVisiveis.toggle()
            }
            .keyboardShortcut("i", modifiers: [.control, .command])
            .disabled(leitor == nil)

            Toggle("Marcas da prova", isOn: $marcas)
                .keyboardShortcut("m", modifiers: [.option, .command])

            Divider()

            Button("Tamanho real") { leitor?.tamanhoReal() }
                .keyboardShortcut("0")
                .disabled((leitor?.totalDePaginas ?? 0) == 0)
            Button("Aumentar zoom") { leitor?.aumentarZoom() }
                .keyboardShortcut("+")
                .disabled((leitor?.totalDePaginas ?? 0) == 0)
            Button("Diminuir zoom") { leitor?.diminuirZoom() }
                .keyboardShortcut("-")
                .disabled((leitor?.totalDePaginas ?? 0) == 0)
            Button("Ajustar à janela") { leitor?.ajustarAJanela() }
                .keyboardShortcut("9")
                .disabled((leitor?.totalDePaginas ?? 0) == 0)

            Divider()

            Button("Buscar ferramenta") { leitor?.pedirBusca() }
                .keyboardShortcut("k")
                .disabled(leitor == nil)
        }

        #if DEBUG
        // Só no Review Debug: as ferramentas ainda não existem, então o selo aparece por aqui
        // para ver o momento de conclusão na homologação.
        CommandMenu("Homologação") {
            Button("Mostrar selo Conferido") {
                leitor?.mostrar(Selo(titulo: .conferido, detalhe: String(localized: "Numeração em 11 páginas · ⌘Z desfaz")))
            }
            .disabled(leitor == nil)
            Button("Mostrar selo de lote") {
                leitor?.mostrar(Selo(titulo: .lote(feitos: 48, total: 48), detalhe: String(localized: "115 MB viraram 29 MB · em Prontos")))
            }
            .disabled(leitor == nil)
        }
        #endif
    }
}
