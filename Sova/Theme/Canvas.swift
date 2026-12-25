import SwiftUI

/// The page: one flat color, edge to edge.
struct CanvasBackground: View {
    var glow: Double = 0

    var body: some View {
        Color.canvas
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
