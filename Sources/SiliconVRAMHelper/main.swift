import Foundation

final class HelperListenerDelegate: NSObject, NSXPCListenerDelegate {
    private let helper = PrivilegedHelper()

    func listener(
        _ listener: NSXPCListener,
        shouldAcceptNewConnection newConnection: NSXPCConnection
    ) -> Bool {
        guard let requirement = CodeSigningRequirement.forCurrentTeam(
            bundleIdentifier: PrivilegedHelperConstants.appBundleIdentifier
        ) else {
            return false
        }

        newConnection.setCodeSigningRequirement(requirement)
        newConnection.exportedInterface = NSXPCInterface(
            with: PrivilegedHelperProtocol.self
        )
        newConnection.exportedObject = helper
        newConnection.activate()
        return true
    }
}

let delegate = HelperListenerDelegate()
let listener = NSXPCListener(
    machServiceName: PrivilegedHelperConstants.machServiceName
)
listener.delegate = delegate
listener.resume()
