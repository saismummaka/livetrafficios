import SwiftUI

// MARK: - Color Extensions

/// Semantic color accessors for traffic severity theming.
extension TrafficSeverity {
    var swiftUIColor: Color {
        switch self {
        case .unknown:  return .secondary
        case .clear:    return .green
        case .light:    return .mint
        case .moderate: return .yellow
        case .heavy:    return .orange
        case .severe:   return .red
        }
    }

    /// A softer background tint for cards and badges.
    var backgroundTint: Color {
        swiftUIColor.opacity(0.15)
    }
}

// MARK: - View Modifiers

/// Applies a consistent card style used throughout the app.
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardModifier())
    }
}
