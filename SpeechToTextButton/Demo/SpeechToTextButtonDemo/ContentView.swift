//
//  ContentView.swift
//  SpeechToTextButtonDemo
//
//  Created by Thomas Durand on 09/02/2026.
//

import SpeechToTextButton
import SwiftUI

// MARK: - Using the speech button and the output only modifier

struct ContentView: View {
    @State var text = ""
    @State var recognitionState = SpeechRecognizerState.idle

    var body: some View {
        VStack {
            // Note that in that case, text is probably an output-only as well.
            // You can exercise to tranform the parameter to be a (String) -> Void instead
            SpeechButton(text: $text, onStateChanged: { newState in
                recognitionState = newState
            })

            Text(text)
                .foregroundStyle(.secondary)

            Text("\(String(describing: recognitionState))")
        }
        .padding()
    }
}

// MARK: - Using the provider pattern with SpeechRecognizerReader

struct ContentViewWithProvider: View {
    @State var text = ""

    var body: some View {
        VStack {
            SpeechRecognizerReader { recognitionState in
                SpeechButton(text: $text)

                Text(text)
                    .foregroundStyle(.secondary)

                Text("\(String(describing: recognitionState))")
            }
        }
        .padding()
    }
}
