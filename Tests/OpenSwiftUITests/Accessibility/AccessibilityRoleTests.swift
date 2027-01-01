// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.serialized, .tags(.aigc))
struct AccessibilityRoleTests {
    private var box: some View {
        Color.red.frame(width: 40, height: 20)
    }

    nonisolated private static func applyRolesNonisolated<V: View>(
        _ view: V,
        first: NSAccessibility.Role,
        second: NSAccessibility.Role
    ) -> (
        first: ModifiedContent<V, AccessibilityAttachmentModifier>,
        second: ModifiedContent<V, AccessibilityAttachmentModifier>
    ) {
        let initial = view.accessibilityRole(first)
        let chained = initial.accessibilityRole(second)
        return (initial, chained)
    }

    private func element(_ content: some View) throws -> NSAccessibilityElement {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 200, height: 100)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: content)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        let elements = (host.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityElement }
        #expect(elements.count == 1)
        return try #require(elements.first)
    }

    @Test
    func theElementHasTheRoleThatWasSet() throws {
        #expect(try element(box.accessibilityLabel("Go")).accessibilityRole() == .group)
        #expect(try element(box.accessibilityLabel("Go").accessibilityRole(.button)).accessibilityRole() == .button)
    }

    @Test
    func aRoleAloneMakesAnElement() throws {
        let element = try element(box.accessibilityAddTraits([]).accessibilityRole(.button))
        #expect(element.accessibilityRole() == .button)
    }

    @Test
    func viewModifierSetsRoleDirectlyAndChains() throws {
        #expect(try element(box.accessibilityRole(.button)).accessibilityRole() == .button)
        #expect(try element(box.accessibilityRole(.button).accessibilityRole(.link)).accessibilityRole() == .link)
    }

    @Test
    func viewModifierAttachesRoleNonisolatedWithoutMutatingEarlierBox() {
        let (modified, overridden) = Self.applyRolesNonisolated(
            Text("Action"),
            first: .button,
            second: .link
        )
        #expect(type(of: overridden) == type(of: modified))
        #expect(modified.content == Text("Action"))
        #expect(modified.modifier.storage.value.role == .button)
        #expect(overridden.content == Text("Action"))
        #expect(overridden.modifier.storage.value.role == .link)
    }

    @Test
    func mergingKeepsTheRoleAndPrefersTheOuterOne() {
        var inner = AccessibilityAttachment(label: .verbatim("l"))
        inner.role = .button
        var outer = AccessibilityAttachment(hint: .verbatim("h"))
        #expect(inner.overridden(by: outer).role == .button)
        outer.role = .link
        #expect(inner.overridden(by: outer).role == .link)
    }
}
#endif
