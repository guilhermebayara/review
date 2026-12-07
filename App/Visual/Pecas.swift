import SwiftUI

// Peças da casca desenhadas pelo app, com as medidas do artboard "Prova gráfica · rodada 3,
// painéis": cápsula de vidro com botões redondos, botão principal em marinho, botão de ícone e fio.

enum Medidas {
    /// Linha do topo da janela: os três botões da janela, a barra do documento e o topo da barra lateral.
    static let linhaDoTopo: CGFloat = 52
    static let larguraDaBarraLateral: CGFloat = 216
    static let larguraDasFerramentas: CGFloat = 300
    /// Onde a linha do topo começa quando a barra lateral está oculta: depois dos três botões.
    static let recuoDosBotoesDaJanela: CGFloat = 84
}

/// Fio de 1 pt entre áreas.
struct Fio: View {
    enum Direcao { case vertical, horizontal }
    var direcao: Direcao = .vertical

    var body: some View {
        switch direcao {
        case .vertical: Cores.fio.frame(width: 1)
        case .horizontal: Cores.fio.frame(height: 1)
        }
    }
}

/// Grupo de botões numa cápsula de vidro: fundo translúcido, fio e sombra leve.
struct Capsula<Conteudo: View>: View {
    @ViewBuilder var conteudo: Conteudo

    var body: some View {
        HStack(spacing: 2) { conteudo }
            .padding(3)
            .background(Cores.vidro, in: .capsule)
            .overlay(Capsule().strokeBorder(Cores.fio))
            .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
    }
}

/// Botão redondo de dentro da cápsula: 26 pt de altura, ligado com o fundo marinho de seleção.
struct BotaoDaCapsula: ButtonStyle {
    var ligado = false

    func makeBody(configuration: Configuration) -> some View {
        Corpo(configuration: configuration, ligado: ligado)
    }

    private struct Corpo: View {
        let configuration: ButtonStyleConfiguration
        let ligado: Bool
        @State private var sobre = false

        var body: some View {
            configuration.label
                .font(.system(size: 12))
                .foregroundStyle(ligado ? Cores.marinho : Cores.tintaSecundaria)
                .padding(.horizontal, 7)
                .frame(minWidth: 30, minHeight: 26)
                .background(fundo, in: .capsule)
                .contentShape(.capsule)
                .onHover { sobre = $0 }
        }

        private var fundo: Color {
            if ligado { return Cores.marinhoFundo }
            if configuration.isPressed || sobre { return Cores.passarMouse }
            return .clear
        }
    }
}

/// Botão principal: pílula em marinho preenchido com texto branco, como "Ferramentas ⌘K".
struct BotaoPrincipal: ButtonStyle {
    var altura: CGFloat = 32

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 13)
            .frame(height: altura)
            .background(Cores.marinhoPreenchido.opacity(configuration.isPressed ? 0.85 : 1), in: .capsule)
            .contentShape(.capsule)
    }
}

/// Botão só de ícone, sem fundo até passar o mouse: barra lateral e abrir.
struct BotaoDeIcone: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Corpo(configuration: configuration)
    }

    private struct Corpo: View {
        let configuration: ButtonStyleConfiguration
        @State private var sobre = false

        var body: some View {
            configuration.label
                .font(.system(size: 14))
                .foregroundStyle(sobre ? Cores.tinta : Cores.tintaSecundaria)
                .frame(width: 30, height: 26)
                .background(sobre || configuration.isPressed ? Cores.passarMouse : .clear, in: .capsule)
                .contentShape(.capsule)
                .onHover { sobre = $0 }
        }
    }
}

extension View {
    /// Faixa que arrasta a janela, como a barra de título que a casca esconde.
    func arrastaAJanela() -> some View {
        background {
            Color.clear
                .contentShape(.rect)
                .gesture(WindowDragGesture())
        }
        .allowsWindowActivationEvents(true)
    }
}
