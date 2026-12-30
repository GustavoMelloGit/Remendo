import Testing
@testable import Remendo

struct ResourceUsageTests {
    @Test("a faixa segue a porcentagem mostrada", arguments: [
        (0.744, 74, ResourceUsage.Level.normal),
        (0.746, 75, .high),
        (0.894, 89, .high),
        (0.896, 90, .critical),
    ])
    func level(fraction: Double, percent: Int, level: ResourceUsage.Level) {
        let usage = ResourceUsage(fraction: fraction)
        #expect(usage.percent == percent)
        #expect(usage.level == level)
    }

    @Test("leitura fora da escala não estoura o anel")
    func clamps() {
        #expect(ResourceUsage(fraction: 1.3).percent == 100)
        #expect(ResourceUsage(fraction: -0.2).percent == 0)
    }
}

struct ProcessorTicksTests {
    @Test("o uso é só o do intervalo entre as leituras")
    func usage() {
        let before = ProcessorTicks(user: 1000, system: 500, nice: 0, idle: 9000)
        let after = ProcessorTicks(user: 1020, system: 505, nice: 5, idle: 9070)
        #expect(after.usage(since: before)?.percent == 30)
    }

    @Test("contador que deu a volta não estraga a conta")
    func wraps() {
        let before = ProcessorTicks(user: .max - 9, system: 0, nice: 0, idle: 0)
        let after = ProcessorTicks(user: 15, system: 0, nice: 0, idle: 75)
        #expect(after.usage(since: before)?.percent == 25)
    }

    @Test("sem tempo entre as leituras não há uso pra mostrar")
    func noInterval() {
        let ticks = ProcessorTicks(user: 1, system: 1, nice: 1, idle: 1)
        #expect(ticks.usage(since: ticks) == nil)
    }
}

struct GraphicsTimeTests {
    @Test("o uso é o tempo fora do estado desligado, em qualquer frequência")
    func usage() {
        let before = GraphicsTime(residencies: [("OFF", 9000), ("P1", 500), ("P2", 500)])
        let after = GraphicsTime(residencies: [("OFF", 9070), ("P1", 520), ("P2", 510)])
        #expect(after.usage(since: before)?.percent == 30)
    }

    @Test("sem tempo entre as leituras não há uso pra mostrar")
    func noInterval() {
        let time = GraphicsTime(idle: 1, total: 2)
        #expect(time.usage(since: time) == nil)
    }
}
