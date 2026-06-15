import Foundation

struct OperationNotice: Equatable, Identifiable {
    enum Kind {
        case information
        case success
        case error
    }

    let id = UUID()
    let kind: Kind
    let message: String
}
