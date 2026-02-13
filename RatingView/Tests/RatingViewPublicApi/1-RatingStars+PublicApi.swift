
import Testing
import RatingView

struct RatingStarsApiTest {
    @Test("Ensure initializer is public")
    func testPublicInitializer() async throws {
        _ = RatingStars(rating: 0.3)
    }

    @Test("Ensure parameters")
    func testInitializerWithParameters() async throws {
        _ = RatingStars(rating: 0.3, numberOfStars: 5)
    }

    @Test("Number of stars modifier")
    func testInitializerWithModifier() async throws {
        _ = RatingStars(rating: 0.3)
            .numberOfStars(7)
    }
}
