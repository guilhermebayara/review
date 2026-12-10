import AppKit
import Regras
import SwiftUI

/// Barra lateral: a identidade no topo e as miniaturas em duas colunas, com o número em mono
/// abaixo. A página atual ganha as cantoneiras em ciano no lugar do contorno de seleção.
struct BarraLateral: View {
    let modelo: ModeloDoLeitor

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Linha do topo: os três botões da janela à esquerda (postos pela MolduraDaJanela),
            // ocultar a barra e abrir PDF à direita.
            HStack(spacing: 2) {
                Spacer(minLength: Medidas.recuoDosBotoesDaJanela)
                Button { modelo.barraVisivel = false } label: {
                    Image(systemName: "sidebar.left")
                }
                .buttonStyle(BotaoDeIcone())
                .help("Ocultar barra lateral (⌃⌘S)")
                .accessibilityLabel("Ocultar barra lateral")
                Button { NSDocumentController.shared.openDocument(nil) } label: {
                    Image(systemName: "folder")
                }
                .buttonStyle(BotaoDeIcone())
                .help("Abrir PDF (⌘O)")
                .accessibilityLabel("Abrir PDF")
            }
            .padding(.horizontal, 8)
            .frame(height: Medidas.linhaDoTopo)
            .arrastaAJanela()

            Identidade()
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 10)
            Miniaturas(modelo: modelo)
        }
    }
}

/// Mira de 18 pt em ciano ao lado de "Review" em 15 pt negrito.
struct Identidade: View {
    var body: some View {
        HStack(spacing: 7) {
            MiraDesenhada(tamanho: 18, tracoNaCaixa: 1.5)
            Text(verbatim: "Review")
                .font(.system(size: 15, weight: .bold))
                .tracking(-0.15)
        }
        .accessibilityElement(children: .combine)
    }
}

struct Miniaturas: View {
    let modelo: ModeloDoLeitor

    private let colunas = [
        GridItem(.flexible(), spacing: 16, alignment: .top),
        GridItem(.flexible(), spacing: 16, alignment: .top),
    ]

    var body: some View {
        ScrollViewReader { rolagem in
            ScrollView {
                LazyVGrid(columns: colunas, spacing: 14) {
                    ForEach(0..<modelo.totalDePaginas, id: \.self) { indice in
                        Miniatura(modelo: modelo, indice: indice, selecionada: indice == modelo.paginaAtual)
                            .id(indice)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .onChange(of: modelo.paginaAtual) { _, pagina in
                withAnimation(.easeOut(duration: 0.2)) { rolagem.scrollTo(pagina) }
            }
        }
    }
}

private struct Miniatura: View {
    let modelo: ModeloDoLeitor
    let indice: Int
    let selecionada: Bool

    @State private var imagem: NSImage?

    var body: some View {
        Button {
            modelo.irPara(pagina: indice)
        } label: {
            VStack(spacing: 8) {
                folha
                Text(Numeracao.pagina(indice + 1, digitos: Numeracao.digitos(total: modelo.totalDePaginas)))
                    .font(Mono.fonte(11))
                    .foregroundStyle(selecionada ? Cores.tinta : Cores.tintaTerciaria)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Página \(indice + 1)")
        .accessibilityAddTraits(selecionada ? .isSelected : [])
    }

    private var folha: some View {
        GeometryReader { espaco in
            ZStack {
                Color.white
                if let imagem {
                    Image(nsImage: imagem)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                }
            }
            .clipShape(.rect(cornerRadius: 3))
            .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
            .task(id: indice) {
                imagem = await modelo.miniatura(indice, largura: espaco.size.width)
            }
        }
        .aspectRatio(1 / modelo.proporcao(indice), contentMode: .fit)
        .overlay {
            if selecionada {
                Cantoneiras(lado: 10, afastamento: 6)
                    .stroke(Cores.cianoTraco, lineWidth: 1.5)
                    .accessibilityHidden(true)
            }
        }
    }
}
