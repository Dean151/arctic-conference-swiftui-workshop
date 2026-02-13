
import Testing
import RatingView
import SwiftUI

struct GaugeApiTest {
    @Test("Ensure style is public")
    func testPublicInitializer() async throws {
        _ = Gauge(value: 0.42, label: {}).gaugeStyle(.stars)
        _ = Gauge(value: 0.42, label: {}).gaugeStyle(.hearts)
        _ = Gauge(value: 0.42, label: {}).gaugeStyle(.symbol("diamond.fill"))
    }

    @Test("Ensure modifier is public")
    func testPublicInitializerWithStyle() async throws {
        _ = Gauge(value: 0.42, label: {}).ratingSymbolsCount(10)
    }
}
