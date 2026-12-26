import AppKit

/// Asks for the recovery code when an encrypted history was moved to another Mac.
enum RecoveryPrompt {
    /// Returns whether the history can be opened now. Repeats until the code works or the user gives up.
    static func recover(_ vault: KeyVault) -> Bool {
        var problem: String?
        while let text = askForCode(problem: problem) {
            do {
                guard let code = RecoveryCode(text: text) else { throw KeyVault.VaultError.wrongRecoveryCode }
                try vault.recover(with: code)
                return true
            } catch {
                problem = error.localizedDescription
            }
        }
        return false
    }

    private static func askForCode(problem: String?) -> String? {
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 440, height: 24))
        field.placeholderString = "XXXX-XXXX-XXXX-…"

        let alert = NSAlert()
        alert.messageText = String(localized: "Unlock history with recovery code")
        alert.informativeText = problem ?? String(
            localized: "The history was encrypted on another Mac. Enter the recovery code you saved back then."
        )
        alert.accessoryView = field
        alert.addButton(withTitle: String(localized: "Unlock"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.window.initialFirstResponder = field
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
    }
}
