
import SwiftUI

#Preview {
    @Previewable @State var rank: Double = 0.42
    @Previewable @State var numberOfStars: Int = 5

    Group {
        RatingStars(rating: rank)
            .numberOfStars(numberOfStars)

        LabeledContent {
            Slider(value: $rank, in: 0...1, step: 0.01)
        } label: {
            Text("Ranking (\(rank, format: .percent)")
        }
        .labeledContentStyle(.automatic)

        Stepper(value: $numberOfStars) {
            Text("Number of stars (\(numberOfStars))")
        }
    }
    .padding()
}

#Preview {
    VStack {
        RatingStars(rating: 0.9)
        RatingStars(rating: 0.9)
        RatingStars(rating: 0.9, numberOfStars: 5)
        RatingStars(rating: 0.9)
        RatingStars(rating: 0.9).numberOfStars(10)
        RatingStars(rating: 0.9)
        RatingStars(rating: 0.9)
    }
    .numberOfStars(8)
}

public struct RatingStars: View {
    let rating: Double

    @Environment(\.numberOfStars)
    var numberOfStars: Int
    // We keep the "old" way of setting number of stars in the legacy inializer
    var legacyNumberOfStars: Int?

    public var body: some View {
        HStack {
            // legacyNumberOfStars have predecence over the modifier, as it's more precise and specific at call site.
            ForEach(0..<(legacyNumberOfStars ?? numberOfStars), id: \.self) { _ in
                Image(systemName: "star.fill")
            }
        }
        // There are probably **way** better implementations for this
        // But the point of this workflow is to make call sites neat. Who cares about the body? :)
        .mask(
            GeometryReader { geometry in
                Rectangle().frame(width: geometry.size.width * rating)
            }
        )
    }

    public init(rating: Double) {
        self.rating = max(0, min(1, rating))
    }

    @available(*, deprecated, message: "numberOfStars should be used as a modifier instead of a parameter")
    public init(rating: Double, numberOfStars: Int) {
        self.rating = max(0, min(1, rating))
        self.legacyNumberOfStars = numberOfStars
    }
}

// MARK: - Custom modifier

// fileprivate environment value entry to store the number of stars
private extension EnvironmentValues {
    @Entry
    var numberOfStars = 5
}

// public modifier to set the number of stars
// Note that this is a modifier by the "pattern" ; but we're not implementing ViewModifier
// ViewModifier is only usefull when you require access to environment, or you need a @State or a @Binding
public extension View {
    func numberOfStars(_ number: Int) -> some View {
        assert(number > 0, "Number of stars must be positive and greater than 0")
        return environment(\.numberOfStars, number)
    }
}
