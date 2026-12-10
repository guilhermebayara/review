// Textos da ficha do PDF e da numeração em mono (docs/briefs/personalidade.md).
import Regras
import Testing

@Suite("Ficha técnica")
struct FichaTecnicaTestes {

    // MARK: - Tamanho

    @Test("Tamanhos do brief", arguments: [
        (2_400_000, "2,4 MB"),
        (620_000, "620 KB"),
        (1_100_000, "1,1 MB"),
        (4_800_000, "4,8 MB"),
        (115_000_000, "115 MB"),
        (29_000_000, "29 MB"),
    ])
    func doBrief(bytes: Int, esperado: String) {
        #expect(TamanhoDeArquivo.texto(bytes: bytes, idioma: .portugues) == esperado)
    }

    @Test("Bytes, singular e zero")
    func bytes() {
        #expect(TamanhoDeArquivo.texto(bytes: 0, idioma: .portugues) == "0 bytes")
        #expect(TamanhoDeArquivo.texto(bytes: 1, idioma: .portugues) == "1 byte")
        #expect(TamanhoDeArquivo.texto(bytes: 999, idioma: .portugues) == "999 bytes")
        #expect(TamanhoDeArquivo.texto(bytes: 1000, idioma: .portugues) == "1 KB")
    }

    @Test("Arredondamento que passa para a próxima unidade")
    func viraProximaUnidade() {
        #expect(TamanhoDeArquivo.texto(bytes: 999_600, idioma: .portugues) == "1,0 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 9_960_000, idioma: .portugues) == "10 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 999_600_000, idioma: .portugues) == "1,0 GB")
    }

    @Test("Casa decimal só abaixo de 10")
    func casaDecimal() {
        #expect(TamanhoDeArquivo.texto(bytes: 9_940_000, idioma: .portugues) == "9,9 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 10_400_000, idioma: .portugues) == "10 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 2_000_000, idioma: .portugues) == "2,0 MB")
        #expect(TamanhoDeArquivo.texto(bytes: 3_250_000_000, idioma: .portugues) == "3,3 GB")
    }

    @Test("Fronteiras de tamanho nos dois idiomas") func fronteiras() {
        for idioma in [Idioma.portugues, .ingles] {
            #expect(TamanhoDeArquivo.texto(bytes: -1, idioma: idioma) == "0 bytes")
            #expect(TamanhoDeArquivo.texto(bytes: 999_999, idioma: idioma) == idioma.texto("1,0 MB", "1.0 MB"))
            #expect(TamanhoDeArquivo.texto(bytes: 9_950_000, idioma: idioma) == "10 MB")
        }
        #expect(TamanhoDeArquivo.texto(bytes: Int.max, idioma: .portugues) == "9223372 TB")
    }

    // MARK: - Formato

    @Test("Formatos conhecidos, em pé e deitados", arguments: [
        (595.28, 841.89, "A4"),
        (842.0, 595.0, "A4"),
        (612.0, 792.0, "Carta"),
        (612.0, 1008.0, "Legal"),
        (612.0, 935.0, "Ofício"),
        (419.53, 595.28, "A5"),
        (1190.55, 841.89, "A3"),
    ])
    func conhecidos(largura: Double, altura: Double, esperado: String) {
        #expect(FormatoDePapel.nome(largura: largura, altura: altura, idioma: .portugues) == esperado)
    }

    @Test("Fora dos conhecidos, em milímetros")
    func milimetros() {
        #expect(FormatoDePapel.nome(largura: 283.46, altura: 425.2, idioma: .portugues) == "100×150 mm")
    }

    @Test("A4 deitado na fronteira de 3 pontos") func folga() {
        for largura in [844.88, 844.89] {
            #expect(FormatoDePapel.nome(largura: largura, altura: 595.28, idioma: .ingles) == "A4")
        }
        #expect(FormatoDePapel.nome(largura: 844.90, altura: 595.28, idioma: .ingles) == "298×210 mm")
    }

    @Test("Dimensões inválidas ou fora do alcance", arguments: [0.0, -1, 1e20, .infinity, .nan])
    func dimensaoInvalida(_ lado: Double) {
        #expect(FormatoDePapel.nome(largura: 612, altura: lado, idioma: .portugues) == "?")
    }

    @Test("Resumo do documento")
    func resumo() {
        #expect(FormatoDePapel.resumo(["A4", "A4"], idioma: .portugues) == "A4")
        #expect(FormatoDePapel.resumo(["A4", "Carta"], idioma: .portugues) == "misto")
        #expect(FormatoDePapel.resumo([], idioma: .portugues) == "nenhum")
    }

    // MARK: - Texto, fontes e versão

    @Test("Texto pesquisável pela amostra")
    func texto() {
        #expect(TextoDoPDF(paginasComTexto: 8, paginasLidas: 8).texto(em: .portugues) == "pesquisável")
        #expect(TextoDoPDF(paginasComTexto: 3, paginasLidas: 8).texto(em: .portugues) == "em parte")
        #expect(TextoDoPDF(paginasComTexto: 0, paginasLidas: 8).texto(em: .portugues) == "só imagem")
        #expect(TextoDoPDF(paginasComTexto: 0, paginasLidas: 0) == .soImagem)
    }

    @Test("Resumo das fontes")
    func fontes() {
        #expect(FontesDoPDF.resumo(total: 3, embutidas: 3, idioma: .portugues) == "3 embutidas")
        #expect(FontesDoPDF.resumo(total: 1, embutidas: 1, idioma: .portugues) == "1 embutida")
        #expect(FontesDoPDF.resumo(total: 3, embutidas: 2, idioma: .portugues) == "2 de 3 embutidas")
        #expect(FontesDoPDF.resumo(total: 0, embutidas: 0, idioma: .portugues) == "nenhuma")
    }

    @Test("Prefixo de subconjunto sai só quando é de seis maiúsculas")
    func subconjunto() {
        #expect(FontesDoPDF.nomeSemSubconjunto("ABCDEF+Helvetica") == "Helvetica")
        #expect(FontesDoPDF.nomeSemSubconjunto("Helvetica") == "Helvetica")
        #expect(FontesDoPDF.nomeSemSubconjunto("ABC+Helvetica") == "ABC+Helvetica")
        #expect(FontesDoPDF.nomeSemSubconjunto("abcdef+Helvetica") == "abcdef+Helvetica")
    }

    @Test("Versão")
    func versao() {
        #expect(VersaoDoPDF.texto(maior: 1, menor: 7) == "PDF 1.7")
    }

    // MARK: - Numeração

    @Test("Miniaturas com dois dígitos")
    func miniaturas() {
        #expect(Numeracao.pagina(1) == "01")
        #expect(Numeracao.pagina(12) == "12")
        #expect(Numeracao.pagina(120) == "120")
    }

    @Test("Linha de detalhe do brief")
    func linhaDeDetalhe() {
        #expect(Numeracao.linhaDeDetalhe(pagina: 3, total: 12, formato: "A4", tamanho: "2,4 MB") == "p. 03/12 · A4 · 2,4 MB")
        #expect(Numeracao.linhaDeDetalhe(pagina: 3, total: 120, formato: "A4", tamanho: "9 MB") == "p. 003/120 · A4 · 9 MB")
        #expect(Numeracao.linhaDeDetalhe(pagina: 1, total: 1, formato: "", tamanho: "80 KB") == "p. 01/01 · 80 KB")
    }
}

@Suite("Catálogo de ferramentas")
struct CatalogoDeFerramentasTestes {
    @Test("Treze ferramentas em quatro seções numeradas")
    func estrutura() {
        let secoes = CatalogoDeFerramentas.secoes(em: .portugues)
        #expect(secoes.map(\.numero) == ["01", "02", "03", "04"])
        #expect(secoes.flatMap(\.ferramentas).count == 13)
        let ids = secoes.flatMap(\.ferramentas).map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("Busca sem acento e sem maiúscula")
    func semAcento() {
        let paginas = CatalogoDeFerramentas.filtrar("PAGINAS", em: .portugues).flatMap(\.ferramentas).map(\.id)
        #expect(paginas.contains("numerar"))
        #expect(paginas.contains("reordenar"))
        let titulo = CatalogoDeFerramentas.filtrar("título", em: .portugues).flatMap(\.ferramentas).map(\.id)
        #expect(titulo == ["metadados"])
        let semAcento = CatalogoDeFerramentas.filtrar("titulo", em: .portugues).flatMap(\.ferramentas).map(\.id)
        #expect(semAcento == ["metadados"])
    }

    @Test("Busca pelo detalhe e seção vazia sai")
    func peloDetalhe() {
        let secoes = CatalogoDeFerramentas.filtrar("menor", em: .portugues)
        #expect(secoes.map(\.numero) == ["04"])
        #expect(secoes.first?.ferramentas.map(\.id) == ["comprimir"])
    }

    @Test("Vários termos valem juntos")
    func variosTermos() {
        let ids = CatalogoDeFerramentas.filtrar("texto ocr", em: .portugues).flatMap(\.ferramentas).map(\.id)
        #expect(ids == ["ocr"])
    }

    @Test("Busca vazia devolve tudo")
    func vazia() {
        #expect(CatalogoDeFerramentas.filtrar("   ", em: .portugues) == CatalogoDeFerramentas.secoes(em: .portugues))
    }
}
