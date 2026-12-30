import SwiftUI

/// Aviso no topo da página de um fix quando falta uma permissão do macOS, com o botão pra resolver.
/// O título diz o que não está habilitado, e a explicação, o que a pessoa faz pra habilitar.
/// Com a permissão dada, a página não mostra nada.
struct PermissionNotice: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let button: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Section {
            LabeledContent {
                Button(button, action: action)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title2)
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                    Caption(title, detail: detail)
                }
            }
        }
    }
}
