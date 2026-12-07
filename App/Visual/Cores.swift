import AppKit
import SwiftUI

// Cores da personalidade do Review (docs/briefs/personalidade.md, tabela "Cores"), em claro e
// escuro. São do Review: o que a Oficina herda está em aberto com o Gui.
//
// Regra do brief: o ciano nunca vira botão, seleção ou texto corrido. Ele só aparece em marca,
// identidade e conclusão. O âmbar fica só para privacidade.
//
// Onde o macOS 27 tem padrão (material da barra lateral e das Ferramentas, controles, raio da
// janela), vale o do sistema. O marinho chega aos controles como cor de destaque do app, pelo
// AccentColor do catálogo de recursos.
enum Cores {
    /// Marinho para texto e ícone.
    static let marinho = Color(nsColor: .dinamica(claro: 0x1B48B0, escuro: 0x9DB9FF))
    /// Marinho preenchido: botão principal e controle ligado.
    static let marinhoPreenchido = Color(nsColor: .dinamica(claro: 0x2456C8, escuro: 0x2F62D9))
    /// Fundo de seleção: linha e aba selecionadas.
    static let marinhoFundo = Color(nsColor: .dinamica(claro: 0x2456C8, alfaClaro: 0.13, escuro: 0x6E96FF, alfaEscuro: 0.2))

    /// Ciano de registro, traço: cantos da página, mira, cantos da miniatura.
    static let cianoTraco = Color(nsColor: .cianoTraco)
    /// Ciano de registro, texto: números das seções.
    static let cianoTexto = Color(nsColor: .dinamica(claro: 0x08789C, escuro: 0x5CCBEE))

    /// Âmbar, só para privacidade.
    static let ambar = Color(nsColor: .dinamica(claro: 0x7A4800, escuro: 0xF2B95C))
    static let ambarFundo = Color(nsColor: .dinamica(claro: 0xE09600, alfaClaro: 0.18, escuro: 0xF0AA28, alfaEscuro: 0.16))

    /// Cartão: ficha do PDF, campos.
    static let cartao = Color(nsColor: .dinamica(claro: 0xFFFFFF, escuro: 0x33322F))
}

extension NSColor {
    /// Mesa, atrás da página.
    static var mesa: NSColor { .dinamica(claro: 0xDCDAD5, escuro: 0x151514) }
    /// Grade da mesa, linhas de 1 pt a cada 24 pt.
    static var gradeDaMesa: NSColor { .dinamica(claro: 0x000000, alfaClaro: 0.045, escuro: 0xFFFFFF, alfaEscuro: 0.035) }
    static var cianoTraco: NSColor { .dinamica(claro: 0x1AA3D0, escuro: 0x3FB4DC) }

    /// Cor que muda com a aparência. Alto contraste segue o claro ou o escuro correspondente.
    static func dinamica(claro: UInt32, alfaClaro: CGFloat = 1, escuro: UInt32, alfaEscuro: CGFloat = 1) -> NSColor {
        NSColor(name: nil) { aparencia in
            let escura = aparencia.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
            let ehEscura = escura == .darkAqua || escura == .accessibilityHighContrastDarkAqua
            return ehEscura ? NSColor(hex: escuro, alfa: alfaEscuro) : NSColor(hex: claro, alfa: alfaClaro)
        }
    }

    convenience init(hex: UInt32, alfa: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alfa
        )
    }
}

/// Tipografia em mono dos detalhes (SF Mono). O nome das coisas continua na fonte do sistema.
enum Mono {
    static func fonte(_ tamanho: CGFloat, peso: Font.Weight = .regular) -> Font {
        .system(size: tamanho, weight: peso, design: .monospaced)
    }
}
