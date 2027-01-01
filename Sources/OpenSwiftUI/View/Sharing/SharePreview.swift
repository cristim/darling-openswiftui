// Copyright (C) 2026 Darling contributors

#if os(macOS)
import AppKit
public import CoreTransferable
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - SharePreview

/// A representation of a type to display in a share preview.
@available(OpenSwiftUI_v4_0, *)
public struct SharePreview<Image, Icon> where Image: Transferable, Icon: Transferable {
    package let title: Text?
    package let image: Image?
    package let icon: Icon?
    package let metadata: Any?

    nonisolated package init(title: Text?, image: Image?, icon: Icon?, metadata: Any? = nil) {
        self.title = title
        self.image = image
        self.icon = icon
        self.metadata = metadata
    }

    /// Creates a preview with a localized title, an image, and an icon.
    nonisolated public init(_ titleKey: LocalizedStringKey, image: Image, icon: Icon) {
        self.init(title: Text(titleKey), image: image, icon: icon)
    }

    /// Creates a preview with a string title, an image, and an icon.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, image: Image, icon: Icon) where S: StringProtocol {
        self.init(title: Text(title), image: image, icon: icon)
    }

    /// Creates a preview with a text title, an image, and an icon.
    nonisolated public init(_ title: Text, image: Image, icon: Icon) {
        self.init(title: title, image: image, icon: icon)
    }
}

@available(*, unavailable)
extension SharePreview: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension SharePreview where Icon == Never {
    /// Creates a preview with a localized title and an image.
    nonisolated public init(_ titleKey: LocalizedStringKey, image: Image) {
        self.init(title: Text(titleKey), image: image, icon: nil)
    }

    /// Creates a preview with a string title and an image.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, image: Image) where S: StringProtocol {
        self.init(title: Text(title), image: image, icon: nil)
    }

    /// Creates a preview with a text title and an image.
    nonisolated public init(_ title: Text, image: Image) {
        self.init(title: title, image: image, icon: nil)
    }
}

@available(OpenSwiftUI_v4_0, *)
extension SharePreview where Image == Never {
    /// Creates a preview with a localized title and an icon.
    nonisolated public init(_ titleKey: LocalizedStringKey, icon: Icon) {
        self.init(title: Text(titleKey), image: nil, icon: icon)
    }

    /// Creates a preview with a string title and an icon.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, icon: Icon) where S: StringProtocol {
        self.init(title: Text(title), image: nil, icon: icon)
    }

    /// Creates a preview with a text title and an icon.
    nonisolated public init(_ title: Text, icon: Icon) {
        self.init(title: title, image: nil, icon: icon)
    }
}

@available(OpenSwiftUI_v4_0, *)
extension SharePreview where Image == Never, Icon == Never {
    /// Creates a preview with a localized title.
    nonisolated public init(_ titleKey: LocalizedStringKey) {
        self.init(title: Text(titleKey), image: nil, icon: nil)
    }

    /// Creates a preview with a string title.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S) where S: StringProtocol {
        self.init(title: Text(title), image: nil, icon: nil)
    }

    /// Creates a preview with a text title.
    nonisolated public init(_ title: Text) {
        self.init(title: title, image: nil, icon: nil)
    }

    // GUESS: the shape of this initializer is invented; the metadata is only kept.
    /// Creates a preview backed by platform link-presentation metadata.
    nonisolated public init(metadata: Any) {
        self.init(title: nil, image: nil, icon: nil, metadata: metadata)
    }
}

// MARK: - ShareLink Preview & String Initializers

@available(OpenSwiftUI_v4_0, *)
extension ShareLink {
    /// Creates a share link with a custom label and preview for a single transferable item.
    nonisolated public init<T>(
        item: T,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>,
        @ViewBuilder label: () -> Label
    ) where Data == CollectionOfOne<T>, T: Transferable {
        _ = preview
        self.init(items: CollectionOfOne(item), subject: subject, message: message, label: label())
    }

    /// Creates a share link with a custom label and per-item previews for a collection of transferable items.
    nonisolated public init(
        items: Data,
        subject: Text? = nil,
        message: Text? = nil,
        preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>,
        @ViewBuilder label: () -> Label
    ) {
        _ = preview
        self.init(items: items, subject: subject, message: message, label: label())
    }
}

@available(OpenSwiftUI_v4_0, *)
extension ShareLink where Label == DefaultShareLinkLabel {
    /// Creates a share link with the default label and a preview for a single transferable item.
    nonisolated public init<T>(
        item: T,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>
    ) where Data == CollectionOfOne<T>, T: Transferable {
        self.init(item: item, subject: subject, message: message, preview: preview) {
            DefaultShareLinkLabel(title: nil)
        }
    }

    /// Creates a share link with a localized title and a preview for a single transferable item.
    nonisolated public init<T>(
        _ titleKey: LocalizedStringKey,
        item: T,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>
    ) where Data == CollectionOfOne<T>, T: Transferable {
        self.init(item: item, subject: subject, message: message, preview: preview) {
            DefaultShareLinkLabel(title: Text(titleKey))
        }
    }

    /// Creates a share link with a string title and a preview for a single transferable item.
    @_disfavoredOverload
    nonisolated public init<S, T>(
        _ title: S,
        item: T,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>
    ) where S: StringProtocol, Data == CollectionOfOne<T>, T: Transferable {
        self.init(item: item, subject: subject, message: message, preview: preview) {
            DefaultShareLinkLabel(title: Text(title))
        }
    }

    /// Creates a share link with the default label and per-item previews for a collection of transferable items.
    nonisolated public init(
        items: Data,
        subject: Text? = nil,
        message: Text? = nil,
        preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>
    ) {
        self.init(items: items, subject: subject, message: message, preview: preview) {
            DefaultShareLinkLabel(title: nil)
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Label == DefaultShareLinkLabel {
    /// Creates a share link with the default label that shares a string.
    nonisolated public init(
        item: String,
        subject: Text? = nil,
        message: Text? = nil
    ) where Data == CollectionOfOne<String> {
        self.init(items: CollectionOfOne(item), subject: subject, message: message, label: .init(title: nil))
    }

    /// Creates a share link with a localized title that shares a string.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        item: String,
        subject: Text? = nil,
        message: Text? = nil
    ) where Data == CollectionOfOne<String> {
        self.init(items: CollectionOfOne(item), subject: subject, message: message, label: .init(title: Text(titleKey)))
    }

    /// Creates a share link with a string title that shares a string.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        item: String,
        subject: Text? = nil,
        message: Text? = nil
    ) where S: StringProtocol, Data == CollectionOfOne<String> {
        self.init(items: CollectionOfOne(item), subject: subject, message: message, label: .init(title: Text(title)))
    }
}

// MARK: - View.sharingPicker

@available(OpenSwiftUI_v4_0, *)
extension View {
    // GUESS: the shape of this modifier is invented, and the preview is not used.
    /// Presents a system sharing picker when `isPresented` becomes `true`.
    nonisolated public func sharingPicker<T, PreviewImage, PreviewIcon>(
        isPresented: Binding<Bool>,
        item: T,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>
    ) -> some View where T: Transferable, PreviewImage: Transferable, PreviewIcon: Transferable {
        modifier(
            SharingPickerModifier(
                isPresented: isPresented,
                item: item,
                subject: subject,
                message: message,
                preview: preview
            )
        )
    }
}

@available(OpenSwiftUI_v4_0, *)
nonisolated package struct SharingPickerModifier<T, PreviewImage, PreviewIcon>: ViewModifier
where T: Transferable, PreviewImage: Transferable, PreviewIcon: Transferable {
    package let isPresented: Binding<Bool>
    package let item: T
    package let subject: Text?
    package let message: Text?
    package let preview: SharePreview<PreviewImage, PreviewIcon>

    @Environment(\.self) private var environment
    @State private var presenter = SharingPickerPresenter()

    @MainActor
    package func presentIfNeeded(_ presented: Bool) {
        guard presented else { return }
        let resolvedSubject = subject?.resolveString(in: environment)
        presenter.present(sharingItems(CollectionOfOne(item)), subject: resolvedSubject)
        isPresented.wrappedValue = false
    }

    @MainActor
    package func body(content: Content) -> some View {
        let presented = isPresented.wrappedValue
        content
            .background { SharingPickerAnchor(presenter: presenter) }
            .modifier(_ValueActionModifier2(value: presented) { _, newValue in
                presentIfNeeded(newValue)
            })
            .modifier(_AppearanceActionModifier(appear: {
                presentIfNeeded(presented)
            }, disappear: nil))
    }
}
#endif
