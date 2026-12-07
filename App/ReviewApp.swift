import Regras
import SwiftUI

// A casca mínima, só para o app compilar e abrir uma janela. A interface vem do conceito visual
// que o Gui traz do projeto de chats (docs/decisoes.md, 07/12).
@main
struct ReviewApp: App {
    var body: some Scene {
        WindowGroup {
            Text("Review")
                .font(.title)
                .frame(minWidth: 480, minHeight: 320)
        }
    }
}
