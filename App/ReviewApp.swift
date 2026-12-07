import SwiftUI

// O Review abre PDFs como documentos do Mac: Abrir, Recentes, arrastar para o ícone e Abrir com
// funcionam pelo sistema. Neste primeiro corte só lê; as ferramentas vêm depois.
@main
struct ReviewApp: App {
    var body: some Scene {
        DocumentGroup(viewing: DocumentoPDF.self) { arquivo in
            JanelaDoDocumento(documento: arquivo.document, arquivo: arquivo.fileURL)
        }
        // A casca é do app, como no BFO: sem barra de título desenhada, com os três botões da
        // janela sobre a linha do topo (MolduraDaJanela).
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1360, height: 860)
        .windowResizability(.contentMinSize)
        .commands { ComandosDoReview() }
    }
}
