import SwiftUI

// A focused view receives only this window's key codes. No event tap, text or ordering is retained.
private struct KeySurface: NSViewRepresentable {
    let hit: (UInt16) -> Void
    @Binding var focused: Bool

    final class Receiver: NSView {
        var hit: (UInt16) -> Void = { _ in }
        var focus: (Bool) -> Void = { _ in }
        override var acceptsFirstResponder: Bool { true }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.window?.makeFirstResponder(self)
            }
        }
        override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }
        override func becomeFirstResponder() -> Bool {
            focus(true)
            return true
        }
        override func resignFirstResponder() -> Bool {
            focus(false)
            return true
        }
        override func keyDown(with event: NSEvent) {
            if event.keyCode == 53 {
                window?.makeFirstResponder(nil)
            } else if event.keyCode == 48 && event.modifierFlags.contains(.control) {
                window?.selectNextKeyView(self)
            } else {
                hit(event.keyCode)
            }
        }
        override func flagsChanged(with event: NSEvent) { hit(event.keyCode) }
    }
    func makeNSView(context: Context) -> Receiver {
        let view = Receiver()
        view.hit = hit
        view.focus = { value in DispatchQueue.main.async { focused = value } }
        return view
    }
    func updateNSView(_ view: Receiver, context: Context) {}
}

struct KeyboardTest: View {
    @State private var keys = Set<UInt16>()
    @State private var focused = false
    // Turkish Q, including the additional ISO key. Unknown keyboards can differ physically.
    private let rows: [[(UInt16, String)]] = [
        [
            (50, "é"), (18, "1"), (19, "2"), (20, "3"), (21, "4"), (23, "5"), (22, "6"), (26, "7"), (28, "8"),
            (25, "9"), (29, "0"), (27, "*"), (24, "-"), (51, "⌫"),
        ],
        [
            (48, "⇥"), (12, "Q"), (13, "W"), (14, "E"), (15, "R"), (17, "T"), (16, "Y"), (32, "U"), (34, "I"),
            (31, "O"), (35, "P"), (33, "Ğ"), (30, "Ü"), (42, ","),
        ],
        [
            (57, "⇪"), (0, "A"), (1, "S"), (2, "D"), (3, "F"), (5, "G"), (4, "H"), (38, "J"), (40, "K"), (37, "L"),
            (41, "Ş"), (39, "İ"), (36, "↩"),
        ],
        [
            (56, "⇧"), (10, "<"), (6, "Z"), (7, "X"), (8, "C"), (9, "V"), (11, "B"), (45, "N"), (46, "M"),
            (43, "Ö"), (47, "Ç"), (44, "."), (60, "⇧"),
        ],
        [
            (63, "fn"), (59, "⌃"), (58, "⌥"), (55, "⌘"), (49, L("Boşluk")), (54, "⌘"), (61, "⌥"), (123, "←"),
            (126, "↑"), (125, "↓"), (124, "→"),
        ],
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(focused ? L("Tuşlara basın · Türkçe Q") : L("Başlamak için klavyeye tıklayın")).roundText(13)
                Spacer()
                Text(L("{0} farklı tuş", keys.count)).monospacedDigit()
                Button(L("Temizle")) { keys.removeAll() }
            }
            VStack(spacing: 5) {
                ForEach(rows.indices, id: \.self) { i in
                    HStack(spacing: 4) {
                        ForEach(rows[i], id: \.0) { code, key in
                            Text(key).roundText(12, .bold).foregroundStyle(
                                keys.contains(code) ? Art.onAccent : Art.ink
                            )
                            .lineLimit(1).minimumScaleFactor(0.85)
                            .frame(minWidth: code == 49 ? 68 : 0, maxWidth: .infinity, minHeight: 29)
                            .background(
                                keys.contains(code) ? Art.mint : Art.control.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }.padding(8).overlay(KeySurface(hit: { keys.insert($0) }, focused: $focused))
                .overlay(
                    RoundedRectangle(cornerRadius: 10).stroke(focused ? Art.mint : .clear).allowsHitTesting(false))
            Text(
                L("Yalnızca bu alandaki tuşlar işaretlenir. Sistem kısayolları ve bazı işlev tuşları görünmeyebilir.")
            ).font(.caption)
        }
    }
}

private struct PadSurface: NSViewRepresentable {
    let mark: (Int) -> Void
    let gesture: (String) -> Void
    final class Pad: NSView {
        var mark: (Int) -> Void = { _ in }
        var gesture: (String) -> Void = { _ in }
        private var tracking: NSTrackingArea?
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let tracking { removeTrackingArea(tracking) }
            let area = NSTrackingArea(
                rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self)
            addTrackingArea(area)
            tracking = area
        }
        override func mouseMoved(with event: NSEvent) {
            let p = convert(event.locationInWindow, from: nil)
            guard bounds.contains(p), bounds.width > 0, bounds.height > 0 else { return }
            mark((3 - min(3, Int(4 * p.y / bounds.height))) * 6 + min(5, Int(6 * p.x / bounds.width)))
        }
        override func mouseDragged(with event: NSEvent) {
            mouseMoved(with: event)
            gesture(L("Sürükleme"))
        }
        override func mouseDown(with event: NSEvent) {
            mouseMoved(with: event)
            gesture(L("Tıklama"))
        }
        override func rightMouseDown(with event: NSEvent) { gesture(L("Sağ tık")) }
        override func scrollWheel(with event: NSEvent) { gesture(L("Kaydırma")) }
        override func magnify(with event: NSEvent) { gesture(L("Yakınlaştırma")) }
    }
    func makeNSView(context: Context) -> Pad {
        let view = Pad()
        view.mark = mark
        view.gesture = gesture
        return view
    }
    func updateNSView(_ view: Pad, context: Context) {}
}

struct TrackpadTest: View {
    @State private var hit = Set<Int>()
    @State private var gestures = Set<String>()
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 6), spacing: 4) {
                ForEach(0..<24, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 6).fill(hit.contains(i) ? Art.mint : Art.control.opacity(0.14))
                        .frame(height: 32)
                }
            }.overlay(PadSurface(mark: { hit.insert($0) }, gesture: { gestures.insert($0) }))
            HStack {
                Text(L("{0}/24 alan · ", hit.count) + gestures.sorted().joined(separator: " · ")).font(.callout)
                Spacer()
                Button(L("Temizle")) {
                    hit.removeAll()
                    gestures.removeAll()
                }
            }
        }
    }
}
