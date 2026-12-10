import Regras
import SwiftUI

/// O painel de Ferramentas, versão ficha técnica: título, busca, ficha do PDF e as seções 01 a
/// 04 com fio. As ferramentas ainda não estão construídas: abrir uma mostra só o nome e o aviso.
struct PainelDeFerramentas: View {
    let modelo: ModeloDoLeitor

    @State private var busca = ""
    @State private var escolhida: Ferramenta?
    @FocusState private var buscaEmFoco: Bool

    var body: some View {
        Group {
            if let escolhida {
                PainelDaFerramenta(ferramenta: escolhida) { self.escolhida = nil }
            } else {
                lista
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: atenderBusca)
        .onChange(of: modelo.buscaPedida) { atenderBusca() }
    }

    /// ⌘K: volta à lista e põe o foco na busca.
    private func atenderBusca() {
        guard modelo.buscaPedida else { return }
        modelo.buscaPedida = false
        escolhida = nil
        // Um ciclo depois, para o campo já estar na janela quando o painel acabou de abrir.
        Task { buscaEmFoco = true }
    }

    private var lista: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Ferramentas")
                .font(.system(size: 15, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.top, 6)
                .padding(.bottom, 8)

            CampoDeBusca(texto: $busca, emFoco: $buscaEmFoco)
                .padding(.horizontal, 4)

            if let ficha = modelo.ficha {
                CartaoDaFicha(ficha: ficha)
                    .padding(.horizontal, 4)
                    .padding(.top, 10)
            }

            ScrollView {
                let secoes = CatalogoDeFerramentas.filtrar(busca, em: .doApp)
                VStack(alignment: .leading, spacing: 0) {
                    if secoes.isEmpty {
                        Text("Nenhuma ferramenta com “\(busca)”.")
                            .font(.callout)
                            .foregroundStyle(Cores.tintaTerciaria)
                            .padding(10)
                    }
                    ForEach(secoes) { secao in
                        SecaoView(secao: secao) { escolhida = $0 }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .padding(8)
    }
}

/// Campo de busca no estilo do artboard: lupa, texto e ⌘K à direita.
private struct CampoDeBusca: View {
    @Binding var texto: String
    var emFoco: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Cores.tintaTerciaria)
            TextField("Buscar ferramenta", text: $texto)
                .textFieldStyle(.plain)
                .focused(emFoco)
                .onExitCommand { texto = "" }
            Text(verbatim: "⌘K")
                .font(.system(size: 11))
                .foregroundStyle(Cores.tintaTerciaria)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 9)
        .frame(height: 30)
        .background(Cores.cartao, in: .rect(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Cores.fio))
    }
}

/// Ficha do PDF: grade de três colunas e duas linhas. Rótulo em 10 pt, caixa alta e cor
/// terciária; valor em mono de 11,5 pt.
struct CartaoDaFicha: View {
    let ficha: FichaDoPDF

    private let colunas = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10, alignment: .leading), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: colunas, alignment: .leading, spacing: 8) {
                item("Formato", ficha.formato)
                item("Páginas", ficha.paginas)
                item("Tamanho", ficha.tamanho)
                item("Texto", ficha.texto)
                item("Fontes", ficha.fontes)
                item("Versão", ficha.versao)
            }
            if ficha.protegido {
                Label("Protegido por senha. A ficha completa aparece depois de destrancar.", systemImage: "lock")
                    .font(.system(size: 11))
                    .foregroundStyle(Cores.tintaTerciaria)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Cores.cartao, in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Cores.fio))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ficha do PDF")
    }

    private func item(_ rotulo: LocalizedStringKey, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(rotulo)
                .textCase(.uppercase)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(Cores.tintaTerciaria)
            Text(valor)
                .font(Mono.fonte(11.5))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .textSelection(.disabled)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Seção numerada: "01" em mono e ciano, título em caixa alta e um fio até a borda.
private struct SecaoView: View {
    let secao: SecaoDeFerramentas
    let escolher: (Ferramenta) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 8) {
                Text(secao.numero)
                    .font(Mono.fonte(10, peso: .semibold))
                    .foregroundStyle(Cores.cianoTexto)
                Text(secao.nome.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.9)
                    .foregroundStyle(Cores.tintaTerciaria)
                    .fixedSize()
                Rectangle()
                    .fill(Cores.fio)
                    .frame(height: 1)
            }
            .padding(EdgeInsets(top: 14, leading: 8, bottom: 4, trailing: 8))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            ForEach(secao.ferramentas) { ferramenta in
                Button { escolher(ferramenta) } label: {
                    HStack(spacing: 8) {
                        Text(ferramenta.nome)
                            .fontWeight(.medium)
                        Spacer(minLength: 6)
                        Text(ferramenta.detalhe)
                            .font(Mono.fonte(10.5))
                            .foregroundStyle(Cores.tintaTerciaria)
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Cores.tintaTerciaria)
                    }
                }
                .buttonStyle(LinhaDeFerramenta())
            }
        }
    }
}

/// Linha clicável com fundo ao passar o mouse, raio 8 como no artboard.
private struct LinhaDeFerramenta: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Linha(configuration: configuration)
    }

    private struct Linha: View {
        let configuration: ButtonStyleConfiguration
        @State private var sobre = false

        var body: some View {
            configuration.label
                .padding(.horizontal, 8)
                .frame(minHeight: 28)
                .contentShape(.rect)
                .background(
                    configuration.isPressed || sobre ? Cores.passarMouse : Color.clear,
                    in: .rect(cornerRadius: 8)
                )
                .onHover { sobre = $0 }
        }
    }
}

/// O que aparece ao abrir uma ferramenta que ainda não existe.
private struct PainelDaFerramenta: View {
    let ferramenta: Ferramenta
    let voltar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: voltar) {
                Label("Ferramentas", systemImage: "chevron.left")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Cores.tintaTerciaria)
            .keyboardShortcut(.cancelAction)
            .padding(.horizontal, 6)
            .padding(.top, 6)

            Text(ferramenta.nome)
                .font(.system(size: 15, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.top, 8)
            Text(ferramenta.detalhe)
                .font(Mono.fonte(10.5))
                .foregroundStyle(Cores.tintaTerciaria)
                .padding(.horizontal, 8)
                .padding(.top, 2)

            Text("Esta ferramenta ainda não foi construída. Ela entra quando o recorte da primeira versão for decidido.")
                .font(.callout)
                .foregroundStyle(Cores.tintaTerciaria)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)
                .padding(.top, 14)
        }
        .padding(8)
    }
}
