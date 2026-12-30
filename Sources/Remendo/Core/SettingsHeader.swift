import SwiftUI

/// Topo de uma página dos ajustes: ícone, nome e o que ela faz, no estilo dos Ajustes do Sistema.
struct SettingsHeader: View {
    let symbol: String
    let tint: Color
    let title: String
    let summary: String

    var body: some View {
        Section {
            VStack(spacing: 4) {
                SymbolTile(symbol: symbol, tint: tint, size: 56)
                    .padding(.bottom, 6)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.title2.bold())
                Text(summary)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
    }
}

/// Símbolo branco num quadradinho colorido. O desenho acompanha o tamanho.
struct SymbolTile: View {
    let symbol: String
    let tint: Color
    let size: CGFloat

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.45, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
    }
}
