import SwiftUI

/// The Hideout logo (ghost and outlined wordmark), drawn from the logo's own paths. Without the
/// ghost it's just the wordmark, cropped to the letters, for headers.
struct LogoMark: View {
    var showsGhost = true

    /// Thinnest line, in points, so the outline stays crisp when the logo is small.
    static let minimumLine: CGFloat = 1.3

    var body: some View {
        let box = frame
        Canvas { context, size in
            let scale = min(size.width / box.width, size.height / box.height)
            context.translateBy(
                x: (size.width - box.width * scale) / 2 - box.minX * scale,
                y: (size.height - box.height * scale) / 2 - box.minY * scale)
            context.scaleBy(x: scale, y: scale)
            let line = max(4.5, Self.minimumLine / scale)
            let style = StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round)
            var paths = [Self.wordmark]
            if showsGhost { paths += [Self.body, Self.hat, Self.band] }
            for p in paths { context.stroke(Path(p), with: .color(Brand.paper), style: style) }
            if showsGhost {
                for p in Self.eyes { context.fill(Path(p), with: .color(Brand.paper)) }
            }
        }
        .aspectRatio(box.width / box.height, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Hideout")
    }

    private var frame: CGRect {
        // Room for the line around the shapes.
        showsGhost ? LogoPaths.viewBox : Self.wordmark.boundingBoxOfPath.insetBy(dx: -6, dy: -6)
    }

    // Built once; CGPath isn't marked Sendable, but these never change.
    nonisolated(unsafe) private static let wordmark = GhostShapes.parse(LogoPaths.wordmark)
    nonisolated(unsafe) private static let body = GhostShapes.parse(LogoPaths.body)
    nonisolated(unsafe) private static let hat = GhostShapes.parse(LogoPaths.hat)
    nonisolated(unsafe) private static let band = GhostShapes.parse(LogoPaths.band)
    nonisolated(unsafe) private static let eyes = [
        GhostShapes.parse(LogoPaths.leftEye), GhostShapes.parse(LogoPaths.rightEye),
    ]
}
