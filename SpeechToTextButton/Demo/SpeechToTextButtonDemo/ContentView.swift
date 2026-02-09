//
//  ContentView.swift
//  SpeechToTextButtonDemo
//
//  Created by Thomas Durand on 09/02/2026.
//

import SpeechToTextButton
import SwiftUI

struct ContentView: View {
    @State var text = ""

    var body: some View {
        VStack {
            SpeechButton(text: $text)

            Text(text)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
