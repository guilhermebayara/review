import AppKit
import SwiftUI

/// A mira da identidade: círculo de raio 6,5 numa caixa de 24, com cruz de ponta a ponta
/// (de 2 a 22). Traço sempre em ciano onde é marca.
struct Mira: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        let escala = min(rect.width, rect.height) / 24
        let centro = CGPoint(x: rect.midX, y: rect.midY)
        var caminho = Path()
        caminho.addEllipse(in: CGRect(x: centro.x - 6.5 * escala, y: centro.y - 6.5 * escala, width: 13 * escala, height: 13 * escala))
        caminho.move(to: CGPoint(x: centro.x, y: centro.y - 10 * escala))
        caminho.addLine(to: CGPoint(x: centro.x, y: centro.y + 10 * escala))
        caminho.move(to: CGPoint(x: centro.x - 10 * escala, y: centro.y))
        caminho.addLine(to: CGPoint(x: centro.x + 10 * escala, y: centro.y))
        return caminho
    }

    /// Traço na escala do desenho: `tracoNaCaixa` é a espessura na caixa de 24, como no artboard.
    nonisolated static func traco(tamanho: CGFloat, tracoNaCaixa: CGFloat) -> CGFloat {
        tracoNaCaixa * tamanho / 24
    }

    /// A mira como imagem modelo, para barra de ferramentas e menus, que tingem com a cor do
    /// controle (ligado em marinho, desligado em cinza).
    static func imagem(tamanho: CGFloat = 16, tracoNaCaixa: CGFloat = 1.7) -> NSImage {
        // O caminho e o traço saem prontos, porque o desenho pode rodar fora da linha principal.
        let lado = NSSize(width: tamanho, height: tamanho)
        let caminho = Mira().path(in: CGRect(origin: .zero, size: lado).insetBy(dx: 0.5, dy: 0.5))
        let espessura = Mira.traco(tamanho: tamanho, tracoNaCaixa: tracoNaCaixa)
        let imagem = NSImage(size: lado, flipped: false) { _ in
            guard let contexto = NSGraphicsContext.current?.cgContext else { return false }
            contexto.addPath(caminho.cgPath)
            contexto.setLineWidth(espessura)
            contexto.setLineCap(.round)
            contexto.setStrokeColor(NSColor.black.cgColor)
            contexto.strokePath()
            return true
        }
        imagem.isTemplate = true
        return imagem
    }
}

/// A mira desenhada em ciano, no tamanho pedido.
struct MiraDesenhada: View {
    var tamanho: CGFloat
    var tracoNaCaixa: CGFloat

    var body: some View {
        Mira()
            .stroke(Cores.cianoTraco, style: StrokeStyle(lineWidth: Mira.traco(tamanho: tamanho, tracoNaCaixa: tracoNaCaixa), lineCap: .round))
            .frame(width: tamanho, height: tamanho)
            .accessibilityHidden(true)
    }
}

/// Quatro cantoneiras em L em volta do retângulo, afastadas `afastamento` para fora.
/// Página: lado 22, afastamento 14. Miniatura selecionada: lado 10, afastamento 6.
/// O desenho é simétrico, então serve com eixo virado (AppKit) ou não.
struct Cantoneiras: Shape {
    var lado: CGFloat
    var afastamento: CGFloat

    nonisolated func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: -afastamento, dy: -afastamento)
        var caminho = Path()
        // Superior esquerdo, superior direito, inferior direito, inferior esquerdo.
        caminho.move(to: CGPoint(x: r.minX, y: r.minY + lado))
        caminho.addLine(to: CGPoint(x: r.minX, y: r.minY))
        caminho.addLine(to: CGPoint(x: r.minX + lado, y: r.minY))

        caminho.move(to: CGPoint(x: r.maxX - lado, y: r.minY))
        caminho.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        caminho.addLine(to: CGPoint(x: r.maxX, y: r.minY + lado))

        caminho.move(to: CGPoint(x: r.maxX, y: r.maxY - lado))
        caminho.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        caminho.addLine(to: CGPoint(x: r.maxX - lado, y: r.maxY))

        caminho.move(to: CGPoint(x: r.minX + lado, y: r.maxY))
        caminho.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        caminho.addLine(to: CGPoint(x: r.minX, y: r.maxY - lado))
        return caminho
    }
}
