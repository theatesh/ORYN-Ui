import SwiftUI

@main
struct OrynApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var tapped = false

    var body: some View {
        VStack(spacing: 24) {
            Text("ORYN")
                .font(.system(size: 48, weight: .bold))
            Text(tapped ? "Çalışıyor!" : "İlk deneme")
                .foregroundStyle(.secondary)
            Button("Başla") {
                tapped = true
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
