import SwiftUI

/// The Hideout logo (ghost and outlined wordmark), drawn from the logo's own paths.
struct LogoMark: View {
    var showsGhost = true

    var body: some View {
        let box = frame
        Canvas { context, size in
            let scale = min(size.width / box.width, size.height / box.height)
            context.translateBy(x: -box.minX * scale, y: (size.height - box.height * scale) / 2 - box.minY * scale)
            context.scaleBy(x: scale, y: scale)
            let style = StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
            var paths = [LogoPaths.wordmark]
            if showsGhost { paths += [LogoPaths.body, LogoPaths.hat, LogoPaths.band] }
            for d in paths { context.stroke(Path(GhostShapes.parse(d)), with: .color(Brand.paper), style: style) }
            if showsGhost {
                for d in [LogoPaths.leftEye, LogoPaths.rightEye] {
                    context.fill(Path(GhostShapes.parse(d)), with: .color(Brand.paper))
                }
            }
        }
        .aspectRatio(box.width / box.height, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Hideout")
    }

    private var frame: CGRect {
        let full = LogoPaths.viewBox
        // The letters start at x = 4; without the ghost, crop to them.
        return showsGhost ? full : CGRect(x: -6, y: full.minY, width: full.maxX + 6, height: full.height)
    }
}
