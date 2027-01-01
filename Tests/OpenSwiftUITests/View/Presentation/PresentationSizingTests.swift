//
//  PresentationSizingTests.swift
//  OpenSwiftUITests

import OpenCoreGraphicsShims
@testable import OpenSwiftUI
@_spi(Private)
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct PresentationSizingTests {
    @Test
    @available(OpenSwiftUI_v4_4, *)
    func presentationAdaptationValuesAndCompactAdaptationModifier() throws {
        let kinds = Set([
            PresentationAdaptation.automatic.kind,
            PresentationAdaptation.none.kind,
            PresentationAdaptation.popover.kind,
            PresentationAdaptation.sheet.kind,
            PresentationAdaptation.fullScreenCover.kind,
        ])
        #expect(kinds.count == 5)
        #expect(PresentationCompactAdaptationPreferenceKey._isReadableByHost == true)

        let single = Color.red.presentationCompactAdaptation(.popover)
        let singleMod = try #require(
            single as? ModifiedContent<Color, _PreferenceTransformModifier<PresentationCompactAdaptationPreferenceKey>>
        )
        var value = PresentationCompactAdaptationPreferenceKey.defaultValue
        #expect(value == nil)
        singleMod.modifier.transform(&value)
        #expect(value == PresentationCompactAdaptationValue(horizontal: .popover, vertical: .popover))

        let split = Color.red.presentationCompactAdaptation(horizontal: .none, vertical: .sheet)
        let splitMod = try #require(
            split as? ModifiedContent<Color, _PreferenceTransformModifier<PresentationCompactAdaptationPreferenceKey>>
        )
        splitMod.modifier.transform(&value)
        #expect(value == PresentationCompactAdaptationValue(horizontal: .none, vertical: .sheet))

        var reduced = value
        PresentationCompactAdaptationPreferenceKey.reduce(value: &reduced) { nil }
        #expect(reduced == PresentationCompactAdaptationValue(horizontal: .none, vertical: .sheet))
        PresentationCompactAdaptationPreferenceKey.reduce(value: &reduced) {
            PresentationCompactAdaptationValue(horizontal: .fullScreenCover, vertical: .automatic)
        }
        #expect(reduced == PresentationCompactAdaptationValue(horizontal: .fullScreenCover, vertical: .automatic))
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func presentationSizingBuiltInsAndModifiers() throws {
        var recordedProposals: [ProposedViewSize] = []
        // Flexible root: adopts proposed dimensions when non-nil, returns ideal (320, 240) when nil.
        let root = PresentationSizingRoot { proposal in
            recordedProposals.append(proposal)
            return CGSize(
                width: proposal.width ?? 320,
                height: proposal.height ?? 240
            )
        }

        let largeContext = PresentationSizingContext(containerSize: CGSize(width: 1200, height: 900))
        let smallContext = PresentationSizingContext(containerSize: CGSize(width: 400, height: 500))
        let zeroContext = PresentationSizingContext(containerSize: .zero)
        let negativeContext = PresentationSizingContext(containerSize: CGSize(width: -100, height: -50))
        let nanContext = PresentationSizingContext(containerSize: CGSize(width: CGFloat.nan, height: CGFloat.infinity))

        #expect(AutomaticPresentationSizing.automatic.proposedSize(for: root, context: largeContext) == .unspecified)

        #expect(FormPresentationSizing.form.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 470, height: 400))
        #expect(FormPresentationSizing.form.proposedSize(for: root, context: smallContext) == ProposedViewSize(width: 400, height: 400))
        #expect(FormPresentationSizing.form.proposedSize(for: root, context: zeroContext) == ProposedViewSize(width: 470, height: 400))
        #expect(FormPresentationSizing.form.proposedSize(for: root, context: negativeContext) == ProposedViewSize(width: 470, height: 400))
        #expect(FormPresentationSizing.form.proposedSize(for: root, context: nanContext) == ProposedViewSize(width: 470, height: 400))

        #expect(PagePresentationSizing.page.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 704, height: 704 * 2.0.squareRoot()))
        #expect(PagePresentationSizing.page.proposedSize(for: root, context: smallContext) == ProposedViewSize(width: 400, height: 500))
        #expect(PagePresentationSizing.page.proposedSize(for: root, context: negativeContext) == ProposedViewSize(width: 704, height: 704 * 2.0.squareRoot()))

        #expect(FittedPresentationSizing.fitted.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 320, height: 240))
        #expect(recordedProposals.last == .unspecified)

        let fittedVertical = FormPresentationSizing.form.fitted(horizontal: false, vertical: true)
        #expect(fittedVertical.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 470, height: 240))
        #expect(recordedProposals.last == ProposedViewSize(width: 470, height: nil))

        let fittedHorizontal = FormPresentationSizing.form.fitted(horizontal: true, vertical: false)
        #expect(fittedHorizontal.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 320, height: 400))
        #expect(recordedProposals.last == ProposedViewSize(width: nil, height: 400))

        let fittedDefault = FormPresentationSizing.form.fitted()
        #expect(fittedDefault.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 320, height: 240))
        #expect(recordedProposals.last == .unspecified)

        let countBefore = recordedProposals.count
        let fittedNone = FormPresentationSizing.form.fitted(horizontal: false, vertical: false)
        #expect(fittedNone.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 470, height: 400))
        #expect(recordedProposals.count == countBefore)

        let stickyDefault = try #require(
            PagePresentationSizing.page.sticky() as? StickyPresentationSizing<PagePresentationSizing>
        )
        #expect(stickyDefault.horizontal == false)
        #expect(stickyDefault.vertical == false)

        let stickyPage = try #require(
            PagePresentationSizing.page.sticky(horizontal: true, vertical: false) as? StickyPresentationSizing<PagePresentationSizing>
        )
        #expect(stickyPage.horizontal == true)
        #expect(stickyPage.vertical == false)
        #expect(stickyPage.proposedSize(for: root, context: largeContext) == ProposedViewSize(width: 704, height: 704 * 2.0.squareRoot()))

        #expect(PresentationSizingPreferenceKey._isReadableByHost == true)
        let view = Color.red.presentationSizing(.form)
        let mod = try #require(
            view as? ModifiedContent<Color, _PreferenceTransformModifier<PresentationSizingPreferenceKey>>
        )
        var stored = PresentationSizingPreferenceKey.defaultValue
        #expect(stored == nil)
        mod.modifier.transform(&stored)
        #expect(stored is FormPresentationSizing)

        PresentationSizingPreferenceKey.reduce(value: &stored) { nil }
        #expect(stored is FormPresentationSizing)
        PresentationSizingPreferenceKey.reduce(value: &stored) { PagePresentationSizing.page }
        #expect(stored is PagePresentationSizing)
    }
}
