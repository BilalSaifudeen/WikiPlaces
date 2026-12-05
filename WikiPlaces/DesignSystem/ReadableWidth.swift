import SwiftUI

/// The widest content gets on large screens (iPad, landscape), so rows and buttons stay easy to read and tap. It plays
/// the role of UIKit's readable content guide, which SwiftUI doesn't have. Every iPhone is narrower, so its layout
/// doesn't change.
enum ReadableWidth {
    static let maximum: CGFloat = 700

    /// The side margin that centres content of at most `maximum` width in a container of the given width, or `nil`
    /// when the container is narrow enough. `nil` keeps the system's own margin: a margin of 0 would remove the
    /// inset of an inset-grouped list on iPhone.
    static func margin(in containerWidth: CGFloat) -> CGFloat? {
        containerWidth > maximum ? (containerWidth - maximum) / 2 : nil
    }
}

extension View {
    /// Keeps a scroll view's content (e.g. a `List`) at most `ReadableWidth.maximum` wide, centred. The scroll view
    /// itself stays full width, so it scrolls and pulls to refresh from anywhere on screen.
    func readableScrollContentWidth() -> some View {
        // `GeometryReader` reads the width in the same layout pass, so the first frame already has the margins.
        GeometryReader { proxy in
            contentMargins(.horizontal, ReadableWidth.margin(in: proxy.size.width), for: .scrollContent)
        }
    }
}
