import CoreText
import PDFKit
import SwiftUI
import XCTest
@testable import Review

@MainActor
final class LeitorTestes: XCTestCase {
    private func pdfComSenha() throws -> Data {
        let dados = NSMutableData()
        var caixa = CGRect(x: 0, y: 0, width: 612, height: 792)
        let senhas = [kCGPDFContextUserPassword: "teste", kCGPDFContextOwnerPassword: "dono"]
        let destino = try XCTUnwrap(CGDataConsumer(data: dados))
        let contexto = try XCTUnwrap(CGContext(consumer: destino, mediaBox: &caixa, senhas as CFDictionary))
        let linha = CTLineCreateWithAttributedString(NSAttributedString(string: "Review"))
        for _ in 0..<2 {
            contexto.beginPDFPage(nil)
            contexto.textPosition = CGPoint(x: 40, y: 700)
            CTLineDraw(linha, contexto)
            contexto.endPDFPage()
        }
        contexto.closePDF()
        return dados as Data
    }

    func testDesbloqueioDaFichaEDasMiniaturas() async throws {
        let modelo = ModeloDoLeitor(dados: try pdfComSenha(), arquivo: nil)
        await modelo.preparar()
        XCTAssertTrue(modelo.bloqueado)
        XCTAssertEqual(modelo.totalDePaginas, 0)
        let protegida = try XCTUnwrap(modelo.ficha)
        XCTAssertTrue(protegida.protegido)
        XCTAssertEqual([protegida.formato, protegida.paginas, protegida.fontes, protegida.texto], Array(repeating: "?", count: 4))
        modelo.irPara(pagina: 1)
        XCTAssertEqual(modelo.paginaAtual, 0)
        let oculta = await modelo.miniatura(1, largura: 96)
        XCTAssertNil(oculta)

        let recusada = await modelo.destrancar("incorreta")
        XCTAssertFalse(recusada)
        XCTAssertEqual(modelo.totalDePaginas, 0)
        let aceita = await modelo.destrancar("teste")
        XCTAssertTrue(aceita)
        await modelo.preparar()
        XCTAssertEqual(modelo.ficha?.protegido, false)
        XCTAssertEqual(modelo.ficha?.paginas, "2")
        XCTAssertEqual(modelo.ficha?.texto, Bundle.main.preferredLocalizations.first == "pt-BR" ? "pesquisável" : "searchable")
        XCTAssertEqual(modelo.totalDePaginas, 2)
        XCTAssertEqual(modelo.documento?.allowsCopying, false)
        modelo.irPara(pagina: 1)
        modelo.irPara(pagina: 2)
        XCTAssertEqual(modelo.paginaAtual, 1)
        let miniatura = await modelo.miniatura(1, largura: 96)
        XCTAssertNotNil(miniatura)
    }

    func testIdiomaDaSenhaEDoErroDeLeitura() throws {
        let preferencia = try XCTUnwrap(ProcessInfo.processInfo.environment["IDIOMA_DO_TESTE"])
        let portugues = preferencia.hasPrefix("pt")
        XCTAssertEqual(Bundle.main.preferredLocalizations.first, portugues ? "pt-BR" : "en")
        let arquivo = FileWrapper(regularFileWithContents: try pdfComSenha())
        let documento = try DocumentoPDF(arquivo: arquivo)
        let modelo = ModeloDoLeitor(dados: documento.dados, arquivo: nil)
        XCTAssertTrue(modelo.bloqueado)
        let vista = NSHostingView(rootView: DesbloqueioDoPDF(modelo: modelo))
        let janela = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 680),
                              styleMask: [.titled], backing: .buffered, defer: false)
        janela.contentView = vista
        vista.layoutSubtreeIfNeeded()
        let campos = sequence(first: [vista as NSView], next: { nivel in
            let filhos = nivel.flatMap(\.subviews)
            return filhos.isEmpty ? nil : filhos
        }).flatMap { $0 }.compactMap { $0 as? NSSecureTextField }
        XCTAssertEqual(campos.first?.placeholderString, portugues ? "Senha do PDF" : "PDF password")

        XCTAssertThrowsError(try DocumentoPDF(arquivo: FileWrapper(directoryWithFileWrappers: [:]))) { erro in
            XCTAssertEqual((erro as NSError).code, CocoaError.fileReadCorruptFile.rawValue)
            let trecho = portugues ? "formato correto" : "correct format"
            XCTAssertTrue(erro.localizedDescription.contains(trecho), erro.localizedDescription)
        }
    }

    func testSelecaoELinksDaMesa() async throws {
        let modelo = ModeloDoLeitor(dados: try pdfComSenha(), arquivo: nil)
        let aceita = await modelo.destrancar("teste")
        XCTAssertTrue(aceita)
        let documento = try XCTUnwrap(modelo.documento)
        let mesa = MesaPDF(frame: NSRect(x: 0, y: 0, width: 500, height: 400))
        mesa.document = documento
        XCTAssertTrue(mesa.delegate?.responds(to: #selector(PDFViewDelegate.pdfViewWillClick(onLink:with:))) == true)
        let selecao = try XCTUnwrap(documento.selectionForEntireDocument)
        XCTAssertTrue(selecao.string?.contains("Review") == true)
        mesa.currentSelection = selecao
        let geracao = NSPasteboard.general.changeCount
        mesa.copy(nil)
        XCTAssertEqual(NSPasteboard.general.changeCount, geracao)

        let delegado = DelegadoDeTeste()
        mesa.delegate = delegado
        let url = try XCTUnwrap(URL(string: "about:blank"))
        mesa.perform(PDFActionURL(url: url))
        XCTAssertFalse(delegado.recebeuLink)

        let segunda = try XCTUnwrap(documento.page(at: 1))
        mesa.perform(PDFActionGoTo(destination: PDFDestination(page: segunda, at: NSPoint(x: 0, y: 760))))
        XCTAssertTrue(mesa.currentPage === segunda)
    }

    func testAvisoDeEscalaForaDaPrincipal() async {
        let mesa = MesaPDF(frame: .zero)
        var chamada = false
        mesa.aoMudarEscala = { _, _ in
            XCTAssertTrue(Thread.isMainThread)
            chamada = true
        }
        await Task.detached {
            NotificationCenter.default.post(name: .PDFViewScaleChanged, object: mesa)
        }.value
        XCTAssertTrue(chamada)
    }

    func testEncerramentoComSelo() throws {
        let modelo = ModeloDoLeitor(dados: try pdfComSenha(), arquivo: nil)
        modelo.mostrar(Selo(titulo: .conferido, detalhe: ""))
        XCTAssertNotNil(modelo.selo)
        modelo.encerrar()
        XCTAssertNil(modelo.selo)
    }

    func testTamanhoDaMiniaturaEmPaginaExtrema() throws {
        let pagina = PDFPage()
        pagina.setBounds(CGRect(x: 0, y: 0, width: 612, height: 1e20), for: .mediaBox)
        XCTAssertEqual(FichaDoPDF.formatoDa(pagina), "?")
        let tamanho = try XCTUnwrap(GeometriaDaMiniatura.tamanho(pagina, largura: 100))
        XCTAssertTrue((1...512).contains(tamanho.width))
        XCTAssertTrue((1...512).contains(tamanho.height))
    }
}

private final class DelegadoDeTeste: NSObject, PDFViewDelegate {
    var recebeuLink = false
    func pdfViewWillClick(onLink sender: PDFView, with url: URL) { recebeuLink = true }
}
