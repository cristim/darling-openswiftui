//
//  PlatformViewRepresentableCompatibilityTests.swift
//  OpenSwiftUICompatibilityTests

#if os(iOS) || os(macOS) || os(visionOS)
import OpenSwiftUITestsSupport
import Testing
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

@MainActor
struct PlatformViewRepresentableCompatibilityTests {
    @Test
    func overrideSizeThatFitsAdjustsDefaultSize() async throws {
        let recorder = SizingRecorder()
        var measuredSizes: [CGSize] = []

        struct ContentView: View {
            let recorder: SizingRecorder
            let onMeasure: (CGSize) -> Void
            @State private var expanded = false

            var body: some View {
                SizingRepresentedView(
                    explicitSize: nil,
                    overrideSize: CGSize(width: expanded ? 190 : 174, height: 36),
                    recorder: recorder
                )
                .readSize(onMeasure)
                .frame(width: expanded ? 220 : 200, height: 80)
                .onAppear {
                    DispatchQueue.main.async {
                        expanded = true
                    }
                }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            var resumed = false
            return PlatformHostingController(
                rootView: ContentView(recorder: recorder) { size in
                    measuredSizes.append(size)
                    if size == CGSize(width: 190, height: 36), !resumed {
                        resumed = true
                        continuation.resume()
                    }
                }
            )
        }
        #expect(recorder.initialSizes.contains(CGSize(width: 80, height: 24)))
        #expect(measuredSizes.contains(CGSize(width: 174, height: 36)))
        #expect(measuredSizes.last == CGSize(width: 190, height: 36))
        #expect(recorder.proposals.first != recorder.proposals.last)
    }

    @Test
    func explicitSizeThatFitsBypassesOverrideSizeThatFits() async throws {
        let recorder = SizingRecorder()
        var measuredSize: CGSize = .zero
        let root = SizingRepresentedView(
            explicitSize: CGSize(width: 120, height: 30),
            overrideSize: CGSize(width: 174, height: 36),
            recorder: recorder
        )
        .readSize { measuredSize = $0 }
        .frame(width: 200, height: 80)

        try await triggerLayoutWithWindow(expectedCount: 0) { _ in
            PlatformHostingController(rootView: root)
        }
        #expect(recorder.initialSizes.isEmpty)
        #expect(measuredSize == CGSize(width: 120, height: 30))
    }

    private final class SizingRecorder {
        var initialSizes: [CGSize] = []
        var proposals: [_ProposedSize] = []
    }

    private final class IntrinsicSizedView: PlatformView {
        override var intrinsicContentSize: CGSize {
            CGSize(width: 80, height: 24)
        }
    }

    private struct SizingRepresentedView: PlatformViewRepresentable {
        let explicitSize: CGSize?
        let overrideSize: CGSize
        let recorder: SizingRecorder

        private func makeView() -> IntrinsicSizedView {
            let view = IntrinsicSizedView(frame: .zero)
            view.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            view.setContentHuggingPriority(.defaultHigh, for: .vertical)
            view.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
            view.setContentCompressionResistancePriority(.defaultHigh, for: .vertical)
            return view
        }

        private func recordOverride(_ size: inout CGSize, in proposedSize: _ProposedSize) {
            recorder.initialSizes.append(size)
            recorder.proposals.append(proposedSize)
            size = overrideSize
        }

        #if os(macOS)
        func makeNSView(context: Context) -> IntrinsicSizedView { makeView() }
        func updateNSView(_ nsView: IntrinsicSizedView, context: Context) {}

        func sizeThatFits(
            _ proposal: ProposedViewSize,
            nsView: IntrinsicSizedView,
            context: Context
        ) -> CGSize? {
            explicitSize
        }

        func _overrideSizeThatFits(
            _ size: inout CGSize,
            in proposedSize: _ProposedSize,
            nsView: IntrinsicSizedView
        ) {
            recordOverride(&size, in: proposedSize)
        }
        #else
        func makeUIView(context: Context) -> IntrinsicSizedView { makeView() }
        func updateUIView(_ uiView: IntrinsicSizedView, context: Context) {}

        func sizeThatFits(
            _ proposal: ProposedViewSize,
            uiView: IntrinsicSizedView,
            context: Context
        ) -> CGSize? {
            explicitSize
        }

        func _overrideSizeThatFits(
            _ size: inout CGSize,
            in proposedSize: _ProposedSize,
            uiView: IntrinsicSizedView
        ) {
            recordOverride(&size, in: proposedSize)
        }
        #endif
    }
}

extension View {
    fileprivate func readSize(_ perform: @escaping (CGSize) -> Void) -> some View {
        background {
            GeometryReader { proxy in
                let _ = perform(proxy.size)
                Color.clear
            }
        }
    }
}
#endif
