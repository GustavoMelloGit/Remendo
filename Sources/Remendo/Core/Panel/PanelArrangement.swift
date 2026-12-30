/// Parte do painel que dá pra esconder e mudar de lugar. O rodapé não entra, porque é por ele que se chega aos ajustes.
struct PanelItem: Hashable {
    static let meters = PanelItem(id: "meters")

    let id: String

    static func fix(_ fix: Fix) -> PanelItem {
        PanelItem(id: fix.id)
    }
}

/// O que o usuário escolheu pro painel: a ordem dos itens, quais ficam escondidos e quais medidores aparecem.
struct PanelArrangement {
    /// Vazia enquanto o usuário não reordena.
    var order: [PanelItem] = []
    /// Guarda os escondidos, e não os visíveis, pra um fix novo já aparecer.
    var hidden: Set<PanelItem> = []
    /// Nunca tem todos: sem nenhum medidor, quem fica escondido é o item deles.
    private(set) var hiddenMeters: Set<Meter> = []

    var visibleMeters: [Meter] {
        Meter.allCases.filter { !hiddenMeters.contains($0) }
    }

    mutating func show(_ meter: Meter) {
        hiddenMeters.remove(meter)
    }

    /// Esconder o último esconde o item inteiro. Ao mostrar o item de novo, ele volta com esse medidor.
    mutating func hide(_ meter: Meter) {
        if visibleMeters == [meter] {
            hidden.insert(.meters)
        } else {
            hiddenMeters.insert(meter)
        }
    }

    /// Todos os itens na ordem escolhida. Os que ela não conhece, como um fix novo, vão pro fim.
    func sorted(_ available: [PanelItem]) -> [PanelItem] {
        order.filter(available.contains) + available.filter { !order.contains($0) }
    }

    func visible(_ available: [PanelItem]) -> [PanelItem] {
        sorted(available).filter { !hidden.contains($0) }
    }
}
