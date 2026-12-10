import SwiftUI
import UniformTypeIdentifiers

/// O PDF aberto, só para leitura neste primeiro corte. Guarda os bytes como vieram do disco:
/// o PDFDocument nasce no modelo do leitor, na linha principal.
struct DocumentoPDF: FileDocument {
    static let readableContentTypes: [UTType] = [.pdf]

    let dados: Data

    init(configuration: ReadConfiguration) throws {
        try self.init(arquivo: configuration.file)
    }

    init(arquivo: FileWrapper) throws {
        guard arquivo.isRegularFile, let dados = arquivo.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.dados = dados
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: dados)
    }
}
