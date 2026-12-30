import AppKit
import SwiftUI

/// Título com uma linha de explicação embaixo, pros ajustes dos fixes.
struct Caption: View {
    /// Quanto a linha de base de um texto do sistema fica abaixo do meio das letras.
    private static let baselineBelowCenter = NSFont.preferredFont(forTextStyle: .body).capHeight / 2

    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        // O `Form` alinha o controle ao lado pela primeira linha do texto. Aqui ela vira o meio do bloco,
        // pro controle ficar centralizado com o título e a explicação juntos.
        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + Self.baselineBelowCenter }
    }
}
