import ApplicationServices

/// Reports whether the keyboard focus is somewhere that accepts typed text.
enum FocusInspector {
    /// - Returns: true when the focused UI element is a text field, text area or any element
    ///   exposing an editable text selection. Unknown or unreachable focus returns false.
    static func focusIsTextInput() -> Bool {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, Config.accessibilityTimeout)
        guard let focused = copyElement(systemWide, kAXFocusedUIElementAttribute) else {
            return false
        }
        AXUIElementSetMessagingTimeout(focused, Config.accessibilityTimeout)
        if let role = copyString(focused, kAXRoleAttribute), Config.textInputRoles.contains(role) {
            return true
        }
        // Custom-drawn editors (browser text boxes, rename fields in some apps) skip standard
        // roles but still expose a settable text selection.
        var settable: DarwinBoolean = false
        let status = AXUIElementIsAttributeSettable(
            focused, kAXSelectedTextRangeAttribute as CFString, &settable)
        return status == .success && settable.boolValue
    }

    private static func copyElement(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
            let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return (value as! AXUIElement)
    }

    private static func copyString(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success
        else { return nil }
        return value as? String
    }
}
