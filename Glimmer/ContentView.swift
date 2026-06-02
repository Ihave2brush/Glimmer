//
//  ContentView.swift
//  Glimmer
//
//  Created by Kimi on 2026/5/24.
//

import SwiftUI
import GlimmerCoreEngine

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
        }
        .padding()
        .onAppear {
            GlimmerCore.testEngine()
        }
    }
}

#Preview {
    ContentView()
}
