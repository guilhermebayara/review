// Regras são funções puras: nenhum arquivo do módulo importa além da biblioteca padrão.
import Foundation
import Testing

@Suite("Fronteira do módulo Regras")
struct FronteiraTestes {
    @Test("Nenhum import em Fontes/Regras")
    func semImport() throws {
        let raiz = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let pasta = raiz.appendingPathComponent("Fontes/Regras")
        let arquivos = try FileManager.default.contentsOfDirectory(at: pasta, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        #expect(!arquivos.isEmpty)
        for arquivo in arquivos {
            let texto = try String(contentsOf: arquivo, encoding: .utf8)
            let imports = texto.split(separator: "\n").filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("import ") }
            #expect(imports.isEmpty, "\(arquivo.lastPathComponent) importa \(imports)")
        }
    }
}
