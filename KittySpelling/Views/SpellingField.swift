import SwiftUI

#if os(macOS)
import AppKit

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

#else
import UIKit

/// iPad / iPhone version: a big one-line text box with autocorrect,
/// spell check, capitals and word suggestions all turned off. It keeps
/// the keyboard up so the child can always type straight away.
struct SpellingField: UIViewRepresentable {
    @Binding var text: String
    var fontSize: CGFloat = 56
    var isEnabled: Bool = true
    var focusToken: Int = 0
    var onSubmit: () -> Void
    var onType: () -> Void = {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        let base = UIFont.systemFont(ofSize: fontSize, weight: .bold)
        field.font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: fontSize) } ?? base
        field.textAlignment = .center
        field.textColor = UIColor(red: 0.20, green: 0.18, blue: 0.35, alpha: 1)
        field.tintColor = .systemPurple
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.autocapitalizationType = .none
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.smartInsertDeleteType = .no
        field.inlinePredictionType = .no
        field.returnKeyType = .done
        field.keyboardType = .asciiCapable
        field.adjustsFontSizeToFitWidth = true
        field.minimumFontSize = fontSize * 0.4
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.text = text
        DispatchQueue.main.async { field.becomeFirstResponder() }
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
        field.isEnabled = isEnabled
        if context.coordinator.lastFocusToken != focusToken {
            context.coordinator.lastFocusToken = focusToken
            DispatchQueue.main.async { field.becomeFirstResponder() }
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: SpellingField
        var lastFocusToken: Int

        init(_ parent: SpellingField) {
            self.parent = parent
            self.lastFocusToken = parent.focusToken
        }

        @objc func changed(_ field: UITextField) {
            parent.text = field.text ?? ""
            parent.onType()
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.onSubmit()
            return false   // keep the keyboard up
        }
    }
}
#endif
