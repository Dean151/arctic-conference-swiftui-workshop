
import Testing
import RatingView

struct RatingApiTest {
    @Test("Ensure initializer is public")
    func testPublicInitializer() async throws {
        _ = Rating(0.3)
    }

    @Test("Ensure initializer is public")
    func testPublicInitializerWithStyle() async throws {
        _ = Rating(0.3)
            .ratingStyle(.symbol("heart.fill"))
            .ratingStyle(.hearts)
            .ratingStyle(.stars)
    }
}
