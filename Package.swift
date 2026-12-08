// swift-tools-version: 6.2
// Os módulos do Review. O app, gerado pelo XcodeGen a partir do project.yml, depende deste pacote.
// Os testes dos módulos rodam pelo pacote, sem compilar o app:
//   swift test --scratch-path build/pacote
import PackageDescription

let package = Package(
    name: "ReviewModulos",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "Regras", targets: ["Regras"]),
    ],
    targets: [
        // Seleção de páginas e outras funções puras, só com a biblioteca padrão.
        .target(name: "Regras", path: "Fontes/Regras"),

        .testTarget(name: "RegrasTestes", dependencies: ["Regras"], path: "Testes/RegrasTestes"),
    ]
)
