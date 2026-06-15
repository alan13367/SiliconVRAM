import Foundation

enum PrivilegedHelperStatus: Equatable, Sendable {
    case enabled
    case requiresApproval
    case notRegistered
    case notFound
    case failed(String)

    var isEnabled: Bool {
        self == .enabled
    }

    var title: String {
        switch self {
        case .enabled:
            return "Helper Ready"
        case .requiresApproval:
            return "Approval Required"
        case .notRegistered:
            return "Helper Not Installed"
        case .notFound:
            return "Helper Missing"
        case .failed:
            return "Helper Error"
        }
    }

    var detail: String {
        switch self {
        case .enabled:
            return "VRAM changes can be applied without another password prompt."
        case .requiresApproval:
            return "Allow Silicon VRAM in Login Items & Extensions, then authenticate once."
        case .notRegistered:
            return "Install the privileged helper once to manage the kernel limit."
        case .notFound:
            return "This build does not contain the privileged helper. Run the signed Xcode app."
        case .failed(let message):
            return message
        }
    }
}
