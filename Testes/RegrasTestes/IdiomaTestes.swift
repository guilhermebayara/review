// Os textos das regras em inglês e a escolha do idioma (docs/decisoes.md, 07/12). As mensagens do
// intervalo de páginas nos dois idiomas estão em IntervaloDePaginasTestes.
import Regras
import Testing

@Suite("Idioma")
struct IdiomaTestes {

    // MARK: - Escolha

    @Test("Segue o primeiro idioma conhecido da lista", arguments: [
        (["en"], Idioma.ingles),
        (["pt-BR"], .portugues),
        (["pt-PT", "en"], .portugues),
        (["pt"], .portugues),
        (["en-GB", "pt-BR"], .ingles),
        (["en_US"], .ingles),
        (["fr-FR", "pt-BR", "en"], .portugues),
        (["fr-FR", "de"], .ingles),
        ([], .ingles),
        (["PT-br"], .portugues),
    ])
    func escolher(preferidos: [String], esperado: Idioma) {
        #expect(Idioma.escolher(preferidos) == esperado)
    }

    @Test("Códigos das localizações do app")
    func codigos() {
        #expect(Idioma.portugues.rawValue == "pt-BR")
        #expect(Idioma.ingles.rawValue == "en")
    }

    // MARK: - Ficha em inglês

    @Test("Tamanho com ponto decimal em inglês", arguments: [
        (2_400_000, "2.4 MB"),
        (620_000, "620 KB"),
        (115_000_000, "115 MB"),
        (999_600, "1.0 MB"),
        (3_250_000_000, "3.3 GB"),
        (1, "1 byte"),
        (820, "820 bytes"),
    ])
    func tamanho(bytes: Int, esperado: String) {
        #expect(TamanhoDeArquivo.texto(bytes: bytes, idioma: .ingles) == esperado)
    }

    @Test("Mesmo tamanho nos dois idiomas, só o separador muda")
    func separador() {
        #expect(TamanhoDeArquivo.texto(bytes: 2_400_000, idioma: .portugues) == "2,4 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 2_400_000, idioma: .ingles) == "2.4 MB")
    }

    @Test("Formatos em inglês", arguments: [
        (595.28, 841.89, "A4"),
        (612.0, 792.0, "Letter"),
        (612.0, 935.0, "Folio"),
        (612.0, 1008.0, "Legal"),
        (283.46, 425.2, "100×150 mm"),
    ])
    func formatos(largura: Double, altura: Double, esperado: String) {
        #expect(FormatoDePapel.nome(largura: largura, altura: altura, idioma: .ingles) == esperado)
    }

    @Test("Resumo do formato em inglês")
    func resumoDoFormato() {
        #expect(FormatoDePapel.resumo(["Letter", "Letter"], idioma: .ingles) == "Letter")
        #expect(FormatoDePapel.resumo(["A4", "Letter"], idioma: .ingles) == "mixed")
        #expect(FormatoDePapel.resumo([], idioma: .ingles) == "none")
    }

    @Test("Texto e fontes em inglês")
    func textoEFontes() {
        #expect(TextoDoPDF.pesquisavel.texto(em: .ingles) == "searchable")
        #expect(TextoDoPDF.emParte.texto(em: .ingles) == "partial")
        #expect(TextoDoPDF.soImagem.texto(em: .ingles) == "image only")
        #expect(FontesDoPDF.resumo(total: 3, embutidas: 3, idioma: .ingles) == "3 embedded")
        #expect(FontesDoPDF.resumo(total: 1, embutidas: 1, idioma: .ingles) == "1 embedded")
        #expect(FontesDoPDF.resumo(total: 3, embutidas: 2, idioma: .ingles) == "2 of 3 embedded")
        #expect(FontesDoPDF.resumo(total: 0, embutidas: 0, idioma: .ingles) == "none")
    }

    // MARK: - Catálogo em inglês

    @Test("Mesmas ferramentas e mesma ordem nos dois idiomas")
    func mesmaEstrutura() {
        let pt = CatalogoDeFerramentas.secoes(em: .portugues)
        let en = CatalogoDeFerramentas.secoes(em: .ingles)
        #expect(pt.map(\.numero) == en.map(\.numero))
        #expect(pt.flatMap(\.ferramentas).map(\.id) == en.flatMap(\.ferramentas).map(\.id))
    }

    @Test("Toda ferramenta tem nome e detalhe nos dois idiomas")
    func tudoTraduzido() {
        for idioma in Idioma.allCases {
            for secao in CatalogoDeFerramentas.secoes(em: idioma) {
                #expect(!secao.nome.isEmpty)
                for ferramenta in secao.ferramentas {
                    #expect(!ferramenta.nome.isEmpty)
                    #expect(!ferramenta.detalhe.isEmpty)
                }
            }
        }
        // OCR é a única com o mesmo nome; o resto muda de um idioma para o outro.
        let pt = CatalogoDeFerramentas.secoes(em: .portugues).flatMap(\.ferramentas)
        let en = CatalogoDeFerramentas.secoes(em: .ingles).flatMap(\.ferramentas)
        let iguais = zip(pt, en).filter { $0.nome == $1.nome }.map(\.0.id)
        #expect(iguais == ["ocr"])
    }

    @Test("Nomes em inglês")
    func nomesEmIngles() {
        let secoes = CatalogoDeFerramentas.secoes(em: .ingles)
        #expect(secoes.map(\.nome) == ["Organize pages", "Sign and fill", "Protect", "Optimize and check"])
        let tarja = secoes.flatMap(\.ferramentas).first { $0.id == "tarja" }
        #expect(tarja?.nome == "Redact")
        #expect(tarja?.detalhe == "cover for good")
    }

    @Test("Busca em inglês devolve os nomes em inglês")
    func buscaEmIngles() {
        let secoes = CatalogoDeFerramentas.filtrar("password", em: .ingles)
        #expect(secoes.map(\.nome) == ["Protect"])
        #expect(secoes.first?.ferramentas.map(\.nome) == ["Password"])
    }

    @Test("Busca vale nos dois idiomas e responde no idioma do app")
    func buscaCruzada() {
        let emIngles = CatalogoDeFerramentas.filtrar("senha", em: .ingles)
        #expect(emIngles.first?.ferramentas.map(\.nome) == ["Password"])
        let emPortugues = CatalogoDeFerramentas.filtrar("compress", em: .portugues)
        #expect(emPortugues.first?.ferramentas.map(\.nome) == ["Comprimir"])
    }

    @Test("Termos de idiomas diferentes não se somam numa ferramenta")
    func termosMisturados() {
        #expect(CatalogoDeFerramentas.filtrar("senha print", em: .portugues).isEmpty)
    }

    @Test("Busca vazia em inglês devolve tudo")
    func vaziaEmIngles() {
        #expect(CatalogoDeFerramentas.filtrar("", em: .ingles) == CatalogoDeFerramentas.secoes(em: .ingles))
    }
}
