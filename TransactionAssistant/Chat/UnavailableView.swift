// TransactionAssistant

import SwiftUI

/// Shown when Apple Intelligence / Foundation Models is unavailable on the device.
struct UnavailableView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Apple Intelligence Required", systemImage: "brain.head.profile")
        } description: {
            Text("Transaction Assistant uses on-device AI provided by Apple Intelligence. Please enable Apple Intelligence in Settings to use this app.")
        } actions: {
            Button("Open Settings", systemImage: "gear") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
