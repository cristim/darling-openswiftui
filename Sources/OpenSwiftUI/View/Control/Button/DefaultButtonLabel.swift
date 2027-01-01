// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

// MARK: - ButtonRole Additions

@available(OpenSwiftUI_v7_0, *)
extension ButtonRole {
    /// A role that indicates a button closes the current view or presentation.
    public static var close: ButtonRole {
        ButtonRole(rawValue: 5)
    }

    /// A role that indicates a button confirms an action.
    public static var confirm: ButtonRole {
        ButtonRole(rawValue: 6)
    }
}

// MARK: - DefaultButtonLabel

/// The default label rendered for a role-based button when no custom label is provided.
@available(OpenSwiftUI_v7_0, *)
public struct DefaultButtonLabel: View {
    package let role: ButtonRole?

    package init(role: ButtonRole? = nil) {
        self.role = role
    }

    package var resolvedTitle: String? {
        guard let role else { return nil }
        switch role {
        case .close:
            return "Close"
        case .confirm:
            // GUESS: macOS shows "Done", inferred from the width of its button.
            return "Done"
        case .cancel:
            return "Cancel"
        case .destructive:
            return "Delete"
        default:
            return nil
        }
    }

    public var body: some View {
        if let title = resolvedTitle {
            Text(verbatim: title)
        } else {
            EmptyView()
        }
    }
}

@available(OpenSwiftUI_v7_0, *)
extension Button where Label == DefaultButtonLabel {
    /// Creates a button with a semantic role and default label for that role.
    public init(role: ButtonRole, action: @escaping () -> Void) {
        self.init(role: role, action: action) {
            DefaultButtonLabel(role: role)
        }
    }
}
