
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
    }

    public init(text: Binding<String>, autocommit: Bool = true) {
        self._text = text
        self.autocommit = autocommit
        self.recognizer = SpeechRecognizer(locale: Locale(identifier: "en-US"))
    }
}
