import SwiftUI

/// O momento de conclusão: cápsula de vidro discreta no canto inferior direito da mesa, com a
/// mira em ciano, "Conferido" e uma linha com o resultado e o caminho de volta.
/// Aparece ao aplicar uma ferramenta, ao cobrir dados e ao terminar um lote.
struct Selo: Equatable, Identifiable {
    enum Titulo: Equatable {
        /// "Conferido".
        case conferido
        /// No lote, a contagem em mono: "48/48 conferidos".
        case lote(feitos: Int, total: Int)
    }

    let id = UUID()
    var titulo: Titulo
    /// Resultado e caminho de volta, como "Numeração em 11 páginas · ⌘Z desfaz".
    var detalhe: String
}

struct SeloConferido: View {
    let selo: Selo

    var body: some View {
        HStack(spacing: 10) {
            MiraDesenhada(tamanho: 22, tracoNaCaixa: 1.3)
            VStack(alignment: .leading, spacing: 1) {
                titulo.fontWeight(.semibold)
                Text(selo.detalhe)
                    .font(.system(size: 11))
                    .foregroundStyle(Cores.tintaTerciaria)
            }
        }
        .padding(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 14))
        // A mesma cápsula de vidro dos grupos da linha do documento, com raio de 14.
        .background(Cores.vidro, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Cores.fio))
        .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
        .accessibilityElement(children: .combine)
    }

    private var titulo: Text {
        switch selo.titulo {
        case .conferido:
            return Text("Conferido")
        case .lote(let feitos, let total):
            let contagem = Text(verbatim: "\(feitos)/\(total)").font(Mono.fonte(13, peso: .semibold))
            return Text("\(contagem) conferidos")
        }
    }
}

extension View {
    /// Põe o selo no canto inferior direito, 18 pt das bordas. Entra subindo 8 pt com fade em
    /// 0,3 s; com Reduzir Movimento ligado no Mac, só o fade.
    func seloConferido(_ selo: Selo?) -> some View {
        modifier(ColocaSelo(selo: selo))
    }
}

private struct ColocaSelo: ViewModifier {
    let selo: Selo?
    @Environment(\.accessibilityReduceMotion) private var reduzirMovimento

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottomTrailing) {
            ZStack {
                if let selo {
                    SeloConferido(selo: selo)
                        .id(selo.id)
                        .transition(reduzirMovimento ? .opacity : .opacity.combined(with: .offset(y: 8)))
                }
            }
            .padding(18)
            .animation(.easeOut(duration: 0.3), value: selo)
        }
    }
}

#Preview("Selo") {
    VStack(spacing: 20) {
        SeloConferido(selo: Selo(titulo: .conferido, detalhe: "Numeração em 11 páginas · ⌘Z desfaz"))
        SeloConferido(selo: Selo(titulo: .lote(feitos: 48, total: 48), detalhe: "115 MB viraram 29 MB · em Prontos"))
    }
    .padding(40)
    .background(Color(nsColor: .mesa))
}
