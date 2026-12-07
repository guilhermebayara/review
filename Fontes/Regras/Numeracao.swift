// Números em mono da interface: miniaturas ("01", "02") e a linha de detalhe da barra do
// documento ("p. 03/12 · A4 · 2,4 MB"), como no brief docs/briefs/personalidade.md.

public enum Numeracao {
    /// O número da página com pelo menos dois dígitos: 1 vira "01", 12 fica "12", 120 fica "120".
    public static func pagina(_ numero: Int, digitos: Int = 2) -> String {
        let texto = String(max(numero, 0))
        guard texto.count < digitos else { return texto }
        return String(repeating: "0", count: digitos - texto.count) + texto
    }

    /// Dígitos do total, no mínimo dois, para que a página atual e o total fiquem alinhados.
    public static func digitos(total: Int) -> Int {
        max(String(max(total, 0)).count, 2)
    }

    /// "p. 03/12 · A4 · 2,4 MB". A página conta a partir de 1.
    public static func linhaDeDetalhe(pagina: Int, total: Int, formato: String, tamanho: String) -> String {
        let largura = digitos(total: total)
        let paginas = "p. \(Numeracao.pagina(pagina, digitos: largura))/\(Numeracao.pagina(total, digitos: largura))"
        return [paginas, formato, tamanho].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
