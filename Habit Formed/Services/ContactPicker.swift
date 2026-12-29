import ContactsUI
import SwiftUI

/// Presents the system Contacts picker out of process (no Contacts permission
/// required) and returns the chosen contact's display name and phone or email.
@MainActor
final class ContactPickerCoordinator: NSObject, CNContactPickerDelegate {
    static let shared = ContactPickerCoordinator()

    private var onPick: ((String, String) -> Void)?

    func present(onPick: @escaping (String, String) -> Void) {
        guard let root = SharePresenter.topViewController else { return }
        self.onPick = onPick
        let picker = CNContactPickerViewController()
        picker.delegate = self
        picker.displayedPropertyKeys = [
            CNContactGivenNameKey,
            CNContactFamilyNameKey,
            CNContactPhoneNumbersKey,
            CNContactEmailAddressesKey,
        ]
        root.present(picker, animated: true)
    }

    nonisolated func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        let name = CNContactFormatter.string(from: contact, style: .fullName)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fallbackName = [contact.givenName, contact.familyName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let displayName = name.isEmpty ? fallbackName : name

        let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
        let email = (contact.emailAddresses.first?.value as String?) ?? ""
        let handle = phone.isEmpty ? email : phone

        MainActor.assumeIsolated {
            let callback = self.onPick
            self.onPick = nil
            callback?(displayName, handle)
        }
    }

    nonisolated func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        MainActor.assumeIsolated {
            self.onPick = nil
        }
    }
}
