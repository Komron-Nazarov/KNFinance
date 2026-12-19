//
//  ContactPicker.swift
//  KNFinance
//
//  Системный выбор контакта. Не требует доступа ко всей адресной книге
//  и работает в симуляторе с его демо-контактами.
//

import ContactsUI
import SwiftUI
import UIKit

struct PickedContact: Equatable {
  let name: String
  let phone: String
}

@MainActor final class ContactPicker: NSObject, CNContactPickerDelegate {
  static let shared = ContactPicker()
  private var completion: ((PickedContact) -> Void)?

  func present(_ completion: @escaping (PickedContact) -> Void) {
    guard let root = UIApplication.shared.connectedScenes
      .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first?.rootViewController
    else { return }
    var top = root
    while let presented = top.presentedViewController { top = presented }
    let picker = CNContactPickerViewController()
    picker.delegate = self
    picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
    picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
    self.completion = completion
    top.present(picker, animated: true)
  }

  nonisolated func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
    let name = CNContactFormatter.string(from: contact, style: .fullName) ?? ""
    let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
    MainActor.assumeIsolated {
      completion?(PickedContact(name: name, phone: phone))
      completion = nil
    }
  }

  nonisolated func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    MainActor.assumeIsolated { completion = nil }
  }
}
