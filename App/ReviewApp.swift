import SwiftUI

// O Review abre PDFs como documentos do Mac: Abrir, Recentes, arrastar para o ícone e Abrir com
// funcionam pelo sistema. Neste primeiro corte só lê; as ferramentas vêm depois.
@main
struct ReviewApp: App {
    var body: some Scene {
        DocumentGroup(viewing: DocumentoPDF.self) { arquivo in
            JanelaDoDocumento(documento: arquivo.document, arquivo: arquivo.fileURL)
        }
        .commands { ComandosDoReview() }
    }
}
