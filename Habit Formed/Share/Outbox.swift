import Contacts
import ContactsUI
import MessageUI
import UIKit

/// The system screens a card leaves through: contacts, Messages and the share
/// sheet. Presented from the top of the window, over the share sheet.
final class Outbox: NSObject {
    static let shared = Outbox()

    private var picked: ([Person]) -> Void = { _ in }
    private var sent: () -> Void = {}

    func pickPeople(_ done: @escaping ([Person]) -> Void) {
        picked = done
        let picker = CNContactPickerViewController()
        picker.delegate = self
        picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        top?.present(picker, animated: true)
    }

    /// Messages with the card and the people filled in, or the share sheet on
    /// a device that cannot text.
    func text(_ picture: UIImage, to numbers: [String], sent: @escaping () -> Void) {
        guard MFMessageComposeViewController.canSendText(), MFMessageComposeViewController.canSendAttachments(),
              let data = picture.pngData() else { return share(picture, sent: sent) }
        self.sent = sent
        let composer = MFMessageComposeViewController()
        composer.messageComposeDelegate = self
        composer.recipients = numbers
        composer.addAttachmentData(data, typeIdentifier: "public.png", filename: "Card.png")
        top?.present(composer, animated: true)
    }

    func share(_ picture: UIImage, sent: @escaping () -> Void) {
        guard let top else { return }
        let sheet = UIActivityViewController(activityItems: [picture], applicationActivities: nil)
        // These take the card without sending it to anyone.
        sheet.excludedActivityTypes = [.assignToContact, .print]
        sheet.completionWithItemsHandler = { activity, completed, _, _ in
            // Keeping a copy is not sending it.
            let kept: [UIActivity.ActivityType] = [.copyToPasteboard, .saveToCameraRoll]
            if completed, activity.map({ !kept.contains($0) }) ?? true { sent() }
        }
        sheet.popoverPresentationController?.sourceView = top.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 60, width: 1, height: 1)
        top.present(sheet, animated: true)
    }

    private var top: UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var controller = scene?.keyWindow?.rootViewController
        while let next = controller?.presentedViewController { controller = next }
        return controller
    }
}

extension Outbox: CNContactPickerDelegate {
    func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
        let people = contacts.compactMap { contact -> Person? in
            let mobile = [CNLabelPhoneNumberMobile, CNLabelPhoneNumberiPhone]
            let phone = contact.phoneNumbers.first { mobile.contains($0.label ?? "") } ?? contact.phoneNumbers.first
            guard let number = phone?.value.stringValue else { return nil }
            let name = contact.givenName.isEmpty ? CNContactFormatter.string(from: contact, style: .fullName) ?? number : contact.givenName
            return Person(name: name, number: number)
        }
        if !people.isEmpty { picked(people) }
    }
}

extension Outbox: MFMessageComposeViewControllerDelegate {
    func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        controller.dismiss(animated: true)
        if result == .sent { sent() }
    }
}
