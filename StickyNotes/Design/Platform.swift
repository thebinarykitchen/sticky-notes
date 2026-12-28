import SwiftUI

/// What the reader works a board with. The one place a platform is named: a view asks these rather
/// than writing `#if os` itself.
nonisolated enum Pointing: Sendable {
    /// Fingers, on iPhone and iPad.
    case touch
    /// A pointer, and maybe a trackpad, on the Mac.
    case pointer

    static var current: Pointing {
        #if os(macOS)
            .pointer
        #else
            .touch
        #endif
    }
}

/// The color of a label on a button tinted `.primary`: the background's while the button is filled.
/// The filled style writes its own in white, and in dark mode the fill is white too.
private struct PrimaryButtonLabel: ViewModifier {
    let isFilled: Bool
    #if os(macOS)
        /// Behind another window, the Mac turns a filled button gray.
        @Environment(\.appearsActive) private var keepsItsFill
    #else
        private let keepsItsFill = true
    #endif

    func body(content: Content) -> some View {
        content.foregroundStyle(
            isFilled && keepsItsFill ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
    }
}

extension View {
    /// For the label of a button tinted `.primary`, so it can be read on the button in light and
    /// dark mode. `isFilled` is whether the button is `.borderedProminent`.
    func primaryButtonLabel(isFilled: Bool) -> some View {
        modifier(PrimaryButtonLabel(isFilled: isFilled))
    }

    /// Gives a board's overview a size on the Mac, where a sheet is as big as what is in it and a
    /// map takes whatever it is given. On iPhone and iPad the sheet decides.
    func overviewSheetSize() -> some View {
        #if os(macOS)
            frame(width: 640, height: 520)
        #else
            self
        #endif
    }
}
