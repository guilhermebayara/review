import Foundation
import Regras

extension Idioma {
    /// O idioma em que o sistema abriu o Review: o mesmo do catálogo de textos
    /// (Recursos/Localizable.xcstrings). Segue o idioma do Mac, ou o que a pessoa escolheu para o
    /// Review em Ajustes do Sistema, Geral, Idioma e Região. Os textos do módulo Regras usam este.
    static let doApp = Idioma.escolher(Bundle.main.preferredLocalizations)
}
