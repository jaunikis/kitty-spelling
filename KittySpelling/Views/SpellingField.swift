import AppKit
import SwiftUI

/// A big one-line text box with every Mac typing helper turned off
/// (no autocorrect, no spell check, no word suggestions), so the
/// child's own spelling is what gets checked.
struct SpellingField: NSViewRepresentable {
    @Binding var text: String
    var fontSize: CGFloat = 56
    var isEnabled: Bool = true
    /// Change this number to put the cursor back in the box.
    var focusToken: Int = 0
    var onSubmit: () -> Void
    var onType: () -> Void = {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> PlainTextView {
        let view = PlainTextView()
        view.delegate = context.coordinator
        view.onSubmit = { context.coordinator.parent.onSubmit() }
        view.font = NSFont.systemFont(ofSize: fontSize, weight: .bold).rounded
        view.alignment = .center
        view.textColor = NSColor(calibratedRed: 0.20, green: 0.18, blue: 0.35, alpha: 1)
        view.insertionPointColor = NSColor.systemPurple
        view.drawsBackground = false
        view.isRichText = false
        view.allowsUndo = true
        view.isAutomaticSpellingCorrectionEnabled = false
        view.isContinuousSpellCheckingEnabled = false
        view.isGrammarCheckingEnabled = false
        view.isAutomaticTextCompletionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticDataDetectionEnabled = false
        view.isAutomaticLinkDetectionEnabled = false
        if #available(macOS 14.0, *) {
            view.inlinePredictionType = .no
        }
        view.textContainer?.maximumNumberOfLines = 1
        view.textContainer?.lineBreakMode = .byClipping
        view.textContainer?.widthTracksTextView = true
        view.isHorizontallyResizable = false
        view.isVerticallyResizable = false
        view.string = text
        DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
        return view
    }

    func updateNSView(_ view: PlainTextView, context: Context) {
        context.coordinator.parent = self
        if view.string != text { view.string = text }
        view.isEditable = isEnabled
        view.isSelectable = isEnabled
        if context.coordinator.lastFocusToken != focusToken {
            context.coordinator.lastFocusToken = focusToken
            DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: SpellingField
        var lastFocusToken: Int

        init(_ parent: SpellingField) {
            self.parent = parent
            self.lastFocusToken = parent.focusToken
        }

        func textDidChange(_ notification: Notification) {
            guard let view = notification.object as? NSTextView else { return }
            // Keep it to one line.
            let clean = view.string.replacingOccurrences(of: "\n", with: "")
            if clean != view.string { view.string = clean }
            parent.text = clean
            parent.onType()
        }
    }
}

final class PlainTextView: NSTextView {
    var onSubmit: () -> Void = {}
    private var keyMonitor: Any?

    // Always ready for typing: the box takes the cursor as soon as it is
    // shown, and any key pressed anywhere in the window goes into it.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        guard let window else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.window != nil, self.isEditable else { return }
            window.makeFirstResponder(self)
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let window = self.window, event.window === window,
                  self.isEditable, window.firstResponder !== self,
                  !event.modifierFlags.contains(.command) else { return event }
            window.makeFirstResponder(self)
            return event
        }
    }

    override func insertNewline(_ sender: Any?) { onSubmit() }
    override func insertLineBreak(_ sender: Any?) { onSubmit() }
    override func insertTab(_ sender: Any?) { window?.selectNextKeyView(sender) }
    // Turn off the Esc / F5 word completion list.
    override func complete(_ sender: Any?) {}

    // Keep the text vertically centred in the box.
    override func layout() {
        super.layout()
        guard let font else { return }
        let lineHeight = font.ascender - font.descender + font.leading
        let inset = max(0, (bounds.height - lineHeight) / 2)
        if abs(textContainerInset.height - inset) > 0.5 {
            textContainerInset = NSSize(width: 8, height: inset)
        }
    }
}

extension NSFont {
    /// The friendly rounded version of the system font.
    var rounded: NSFont {
        guard let descriptor = fontDescriptor.withDesign(.rounded) else { return self }
        return NSFont(descriptor: descriptor, size: pointSize) ?? self
    }
}
