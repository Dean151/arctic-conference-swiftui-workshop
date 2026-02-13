//
//  Gauge.swift
//  RatingView
//
//  Created by Thomas Durand on 10/02/2026.
//

import SwiftUI

#Preview {
    // Using built-in Gauge, which is made to solve this problem to begin with
    Gauge(value: 1) {
        Text("My workshop rating")
    }
    .gaugeStyle(.stars)
    .ratingSymbolsCount(5)
}

// MARK: - Symbol Gauge Style — Probably the best approach for this problem

// public struct (but internal initializer)
public struct SymbolGaugeStyle: GaugeStyle {
    let systemName: String
    @Environment(\.ratingSymbolsCount)
    var ratingSymbolsCount: Int

    public func makeBody(configuration: Configuration) -> some View {
        HStack {
            ForEach(0..<(ratingSymbolsCount), id: \.self) { _ in
                Image(systemName: systemName)
            }
        }
        // There are probably **way** better implementations for this
        // But the point of this workflow is to make call sites neat. Who cares about the body? :)
        .mask(
            GeometryReader { geometry in
                Rectangle().frame(width: geometry.size.width * configuration.value)
            }
        )
    }
}

// public var and func to use this style in a SwiftUI style
public extension GaugeStyle where Self == SymbolGaugeStyle {
    static var stars: SymbolGaugeStyle {
        .symbol("star.fill")
    }
    static var hearts: SymbolGaugeStyle {
        .symbol("heart.fill")
    }
    static func symbol(_ systemName: String) -> SymbolGaugeStyle {
        .init(systemName: systemName)
    }
}

// MARK: - Rating symbol count modifier

// fileprivate environment value entry
private extension EnvironmentValues {
    @Entry
    var ratingSymbolsCount: Int = 5
}

// public setter
public extension View {
    func ratingSymbolsCount(_ count: Int) -> some View {
        environment(\.ratingSymbolsCount, count)
    }
}
