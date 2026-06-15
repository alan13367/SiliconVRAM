import Foundation
import Security

enum PrivilegedHelperConstants {
    static let launchDaemonPlistName = "com.siliconvram.helper.plist"
    static let machServiceName = "com.siliconvram.helper"
    static let appBundleIdentifier = "com.siliconvram.app"
    static let helperBundleIdentifier = "com.siliconvram.helper"
}

enum CodeSigningRequirement {
    static func forCurrentTeam(bundleIdentifier: String) -> String? {
        guard let executableURL = Bundle.main.executableURL else {
            return nil
        }

        var currentCode: SecStaticCode?
        guard SecStaticCodeCreateWithPath(
            executableURL as CFURL,
            [],
            &currentCode
        ) == errSecSuccess,
        let currentCode else {
            return nil
        }

        var signingInformation: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation)
        guard SecCodeCopySigningInformation(
            currentCode,
            flags,
            &signingInformation
        ) == errSecSuccess,
        let information = signingInformation as? [CFString: Any],
        let teamIdentifier = information[kSecCodeInfoTeamIdentifier] as? String,
        !teamIdentifier.isEmpty else {
            return nil
        }

        return """
        anchor apple generic and identifier "\(bundleIdentifier)" and certificate leaf[subject.OU] = "\(teamIdentifier)"
        """
    }
}

@objc protocol PrivilegedHelperProtocol {
    func setLimit(
        megabytes: Int,
        key: String,
        withReply reply: @escaping (Bool, String?) -> Void
    )
}
