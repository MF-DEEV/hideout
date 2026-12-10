// Writes the demo documents the recordings open: a made-up bank statement (PNG) and a
// .env with fake keys. Nothing in them is real.
// Usage: swift scripts/demos/make-assets.swift <out-dir>
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

let size = NSSize(width: 900, height: 620)
let image = NSImage(size: size)
image.lockFocus()
NSColor.white.setFill()
NSRect(origin: .zero, size: size).fill()
func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ font: NSFont, _ color: NSColor = .black) {
    (s as NSString).draw(at: NSPoint(x: x, y: size.height - y), withAttributes: [.font: font, .foregroundColor: color])
}
text("Northwind Bank", 48, 70, .systemFont(ofSize: 30, weight: .bold), NSColor(srgbRed: 0.1, green: 0.3, blue: 0.6, alpha: 1))
text("Statement · November 2026 · Account •••• 4821", 48, 110, .systemFont(ofSize: 15), .darkGray)
let rows = [
    ("Nov 03", "Salary", "+ 8,420.00"), ("Nov 05", "Rent", "− 2,150.00"), ("Nov 09", "Card ending 0917", "− 312.40"),
    ("Nov 14", "Transfer to savings", "− 1,500.00"), ("Nov 21", "Pharmacy", "− 46.20"), ("Nov 28", "Insurance", "− 189.00"),
]
var y: CGFloat = 180
for (date, what, amount) in rows {
    text(date, 48, y, .monospacedDigitSystemFont(ofSize: 17, weight: .regular), .darkGray)
    text(what, 170, y, .systemFont(ofSize: 17))
    text(amount, 700, y, .monospacedDigitSystemFont(ofSize: 17, weight: .medium))
    y += 46
}
text("Balance  24,906.18", 600, y + 30, .systemFont(ofSize: 20, weight: .semibold))
image.unlockFocus()
let png = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
try png.write(to: out.appendingPathComponent("Bank statement.png"))

let env = """
    # demo values, not real
    DATABASE_URL=postgres://app:hunter2@db.internal:5432/app
    STRIPE_SECRET_KEY=sk_live_51Hdemo0000000000000000000000
    OPENAI_API_KEY=sk-proj-demo00000000000000000000
    AWS_SECRET_ACCESS_KEY=demo/K7MDENG/bPxRfiCYEXAMPLEKEY

    """
try env.write(to: out.appendingPathComponent(".env"), atomically: true, encoding: .utf8)
try "Interview notes, Private\n\nCandidate seemed strong on systems design.\n".write(
    to: out.appendingPathComponent("Private notes.txt"), atomically: true, encoding: .utf8)
print(out.path)
