
import SwiftUI

public struct RatingStars: View {
    let rating: Double
    let numberOfStars: Int

    public var body: some View {
        HStack {
            ForEach(0..<numberOfStars, id: \.self) { _ in
                Image(systemName: "star.fill")
            }
        }
        .mask(
            GeometryReader { geometry in
                Rectangle().frame(width: geometry.size.width * rating)
            }
        )
    }

    public init(rating: Double, numberOfStars: Int = 5) {
        assert(numberOfStars > 0, "Number of stars must be positive and greater than 0")
        self.rating = max(0, min(1, rating))
        self.numberOfStars = numberOfStars
    }
}

#Preview {
    @Previewable @State var rank: Double = 0.42
    @Previewable @State var numberOfStars: Int = 5

    Group {
        RatingStars(rating: rank, numberOfStars: numberOfStars)

        LabeledContent {
            Slider(value: $rank, in: 0...1, step: 0.01)
        } label: {
            Text("Ranking (\(rank, format: .percent))")
        }
        .labeledContentStyle(.automatic)

        Stepper(value: $numberOfStars) {
            Text("Number of stars (\(numberOfStars))")
        }
    }
    .padding()
}
