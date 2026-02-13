
import Foundation
import SwiftUI

public struct SpeechButton: View {
    @Binding var text: String
    let autocommit: Bool

    @State private var recognizer: SpeechRecognizer
    @State private var session: SpeechRecognizerSession?

    public var body: some View {
        Toggle(isOn: .init(get: {
            session?.state.isOngoing ?? false
        }, set: { isOn in
            if isOn {
                // Toggle was enabled, start
                Task {
                    do {
                        session = try await recognizer.startRecordingSession(autocommit: autocommit)
                    } catch {
                        print(error)
                    }
                }
            } else {
                // Toggle was disabled, cancel current session
                session?.cancel()
            }
        })) {
            switch session?.state {
            case nil, .idle:
                Text("Press me")
            case .listening:
                Text("Listening…")
            case .processing:
                Text("Processing…")
            case .completed(let reason):
                Text("Completed: \(reason)")
            }
        }
        .toggleStyle(.button)
        .disabled(!recognizer.canEnable)
        .onChange(of: session?.output) {
            guard let session, !session.output.isEmpty else {
                return
            }
            text = session.output
        }
        // Preference modifier allow you to assign a preference to follow a specific value
        .preference(key: LastSpeechRecognitionStatePreferenceKey.self, value: session?.state ?? .idle)
    }

    public init(text: Binding<String>, autocommit: Bool = true, onStateChanged: (SpeechRecognizerState) -> Void = { _ in }) {
        self._text = text
        self.autocommit = autocommit
        self.recognizer = SpeechRecognizer(locale: Locale(identifier: "en-US"))
    }
}

// MARK: - custom PreferenceKey to store the latest state

// fileprivate preference key ensures that we do not set it from irrelevant files
private struct LastSpeechRecognitionStatePreferenceKey: PreferenceKey {
    static var defaultValue: SpeechRecognizerState = .idle

    // As the preference can be set by multiple inner views of a single hierarchy, we must reduce them
    static func reduce(value: inout SpeechRecognizerState, nextValue: () -> SpeechRecognizerState) {
        // You might need to have a better debouncing logic here.
        // But in our case, it's likely that we're only going to have a single SpeechButton in the view hierarchy anyway
        // And for sure, during the workshop, it'll be our case
        let next = nextValue()
        if value != next {
            value = next
        }
    }
}

// typealias makes the code more readable
public typealias StateChangedCallback = (SpeechRecognizerState) -> Void
// public modifier style with a closure as an argument to access the "output only" value
public extension View {
    func onSpeechRecognitionStateChanged(_ callback: @escaping StateChangedCallback) -> some View {
        onPreferenceChange(LastSpeechRecognitionStatePreferenceKey.self) { state in
            callback(state)
        }
    }
}

// MARK: - BONUS ; building your own "Reader" loop to access an output only value within a @ViewBuilder closure

public struct SpeechRecognizerReader<Content: View>: View {
    let content: (SpeechRecognizerState) -> Content

    // Store the current state
    @State var state: SpeechRecognizerState = .idle

    public var body: some View {
        // Build the content using the state
        content(state)
            .onSpeechRecognitionStateChanged { state in
                // Set the state when it changes
                self.state = state
            }
    }

    // Note the @ViewBuilder syntax that allow us to build whatever SwiftUI hierarchy in the closure.
    // It's escaping because we have to store the closure as is. If you can avoid @escaping, it's better
    public init(@ViewBuilder content: @escaping (SpeechRecognizerState) -> Content) {
        // Since the content depends on the input of the closure, we have to store the closure
        // When it's not the case, it's usually best practice to store the result of the closure instead.
        self.content = content
    }
}
