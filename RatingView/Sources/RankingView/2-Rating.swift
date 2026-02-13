
import SwiftUI

#Preview {
    VStack {
        RatingWithStyle(0.42)
        RatingWithStyle(0.42, style: .hearts)
    }
}

#Preview {
    VStack {
        Rating(0.42)
        Rating(0.42)
            .ratingStyle(.hearts)
    }
}

// MARK: - RatingStyle protocol definition

public struct RatingConfiguration {
    public let rating: Double
    public let count: Int
}

public protocol RatingStyle {
    typealias Configuration = RatingConfiguration
    associatedtype Body: View
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

// MARK: - Symbol definition of our rating style

// public struct with internal modifier
public struct SymbolRatingStyle: RatingStyle {
    let systemName: String

    public func makeBody(configuration: Configuration) -> some View {
        HStack {
            ForEach(0..<(configuration.count), id: \.self) { _ in
                Image(systemName: systemName)
            }
        }
        // There are probably **way** better implementations for this
        // But the point of this workflow is to make call sites neat. Who cares about the body? :)
        .mask(
            GeometryReader { geometry in
                Rectangle().frame(width: geometry.size.width * configuration.rating)
            }
        )
    }
}

// public var and func to use our styles in a SwiftUI style
public extension RatingStyle where Self == SymbolRatingStyle {
    static var stars: SymbolRatingStyle {
        SymbolRatingStyle(systemName: "star.fill")
    }
    static var hearts: SymbolRatingStyle {
        SymbolRatingStyle(systemName: "heart.fill")
    }
    static func symbol(_ systemName: String) -> SymbolRatingStyle {
        SymbolRatingStyle(systemName: systemName)
    }
}

// MARK: - Use RatingStyle using generics

// probably the best idea, as we keep the style type around for better performances
// Therefore, the style is constrained to be in the initializer, so it's not quite "like" SwiftUI
public struct RatingWithStyle<Style: RatingStyle>: View {
    let rating: Double
    let style: Style

    public var body: some View {
        // Responsability of the implementation is now delegated to the "style"
        style.makeBody(configuration: .init(rating: rating, count: 5))
    }

    public init(_ rating: Double) where Style == SymbolRatingStyle {
        self.rating = rating
        self.style = .stars
    }

    public init(_ rating: Double, style: Style) {
        self.rating = rating
        self.style = style
    }
}

// MARK: - Use RatingStyle using a style modifier

// if we really are to make "SwiftUI style modifier", we must use type erasure
// WARNING: type erasure comes with a high performance cost.
public struct Rating: View {
    let rating: Double
    @Environment(\.ratingStyle)
    private var style

    public var body: some View {
        // Responsability of the implementation is now delegated to the "style"
        style.makeBody(configuration: .init(rating: rating, count: 5))
    }

    public init(_ rating: Double){
        self.rating = rating
    }
}

// fileprivate EnvironmentValue entry to store our type erased style
private extension EnvironmentValues {
    @Entry
    var ratingStyle: AnyRatingStyle = AnyRatingStyle(.stars)
}

// public modifier to set the style like SwiftUI expect us to
public extension View {
    func ratingStyle<Style: RatingStyle>(_ style: Style) -> some View {
        environment(\.ratingStyle, AnyRatingStyle(style))
    }
}

// MARK: - Type erasing our RatingStyle implementation with AnyView

private struct AnyRatingStyle: RatingStyle {
    private var _makeBody: (Configuration) -> AnyView

    init<Style: RatingStyle>(_ style: Style) {
        self._makeBody = style.makeBodyTypeErased
    }

    func makeBody(configuration: Configuration) -> AnyView {
        self._makeBody(configuration)
    }
}

private extension RatingStyle {
    func makeBodyTypeErased(configuration: Configuration) -> AnyView {
        AnyView(self.makeBody(configuration: configuration))
    }
}
