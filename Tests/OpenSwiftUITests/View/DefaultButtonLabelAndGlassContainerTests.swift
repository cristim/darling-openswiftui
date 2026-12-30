//
//  DefaultButtonLabelAndGlassContainerTests.swift
//  OpenSwiftUITests

import OpenCoreGraphicsShims
@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct DefaultButtonLabelAndGlassContainerTests {
    @Test
    @available(OpenSwiftUI_v7_0, *)
    func buttonRoleCloseAndConfirmAreDistinct() {
        let roles: [ButtonRole] = [.destructive, .cancel, .close, .confirm]
        for i in roles.indices {
            for j in roles.indices {
                #expect((roles[i] == roles[j]) == (i == j))
            }
        }
        #expect(ButtonRole.close == ButtonRole.close)
        #expect(ButtonRole.confirm == ButtonRole.confirm)
    }

    @Test
    @available(OpenSwiftUI_v7_0, *)
    func defaultButtonLabelBodyAndRoleInitializer() throws {
        let expectedTitles: [(ButtonRole, String)] = [
            (.close, "Close"),
            (.confirm, "Confirm"),
            (.cancel, "Cancel"),
            (.destructive, "Delete"),
        ]
        for (role, title) in expectedTitles {
            let label = DefaultButtonLabel(role: role)
            #expect(label.resolvedTitle == title)
            let conditional = try #require(label.body as? _ConditionalContent<Text, EmptyView>)
            if case let .trueContent(text) = conditional.storage {
                #expect(text == Text(verbatim: title))
            } else {
                Issue.record("Expected .trueContent for role \(role)")
            }
        }

        for emptyRole in [nil as ButtonRole?, ButtonRole(rawValue: 99)] {
            let label = DefaultButtonLabel(role: emptyRole)
            #expect(label.resolvedTitle == nil)
            let conditional = try #require(label.body as? _ConditionalContent<Text, EmptyView>)
            if case .falseContent = conditional.storage {
                // Expected EmptyView branch.
            } else {
                Issue.record("Expected .falseContent for empty/unknown role")
            }
        }

        var firedCount = 0
        let closeButton: Button<DefaultButtonLabel> = Button(role: .close) {
            firedCount += 1
        }
        #expect(firedCount == 0)

        let closeMirror = Mirror(reflecting: closeButton)
        let storedRole = try #require(closeMirror.descendant("role") as? ButtonRole)
        let storedLabel = try #require(closeMirror.descendant("label") as? DefaultButtonLabel)
        let storedAction = try #require(closeMirror.descendant("action") as? () -> Void)
        #expect(storedRole == .close)
        #expect(storedLabel.role == .close)
        storedAction()
        #expect(firedCount == 1)

        let confirmButton: Button<DefaultButtonLabel> = Button(role: .confirm) {
            firedCount += 10
        }
        let confirmMirror = Mirror(reflecting: confirmButton)
        #expect((confirmMirror.descendant("role") as? ButtonRole) == .confirm)
        #expect((confirmMirror.descendant("label") as? DefaultButtonLabel)?.role == .confirm)
        (try #require(confirmMirror.descendant("action") as? () -> Void))()
        #expect(firedCount == 11)
    }

    @Test
    @available(OpenSwiftUI_v7_0, *)
    func glassEffectContainerStoresSpacingAndWritesEnvironment() throws {
        var env = EnvironmentValues()
        #expect(env.glassEffectContainerSpacing == nil)

        let defaultContainer = GlassEffectContainer {
            Color.red
        }
        #expect(defaultContainer.spacing == nil)
        #expect(defaultContainer.content == Color.red)

        let defaultBody = defaultContainer.body
        let defaultMod = try #require(
            defaultBody as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<CGFloat?>>
        )
        #expect(defaultMod.content == Color.red)
        #expect(defaultMod.modifier.value == nil)

        let spacedContainer = GlassEffectContainer(spacing: 16) {
            Color.blue
        }
        #expect(spacedContainer.spacing == 16)
        #expect(spacedContainer.content == Color.blue)

        let spacedBody = spacedContainer.body
        let spacedMod = try #require(
            spacedBody as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<CGFloat?>>
        )
        #expect(spacedMod.content == Color.blue)
        #expect(spacedMod.modifier.value == 16)
        env[keyPath: spacedMod.modifier.keyPath] = spacedMod.modifier.value
        #expect(env.glassEffectContainerSpacing == 16)

        env[keyPath: defaultMod.modifier.keyPath] = defaultMod.modifier.value
        #expect(env.glassEffectContainerSpacing == nil)
    }
}
