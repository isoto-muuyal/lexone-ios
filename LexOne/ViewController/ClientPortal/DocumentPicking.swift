//
//  DocumentPicking.swift
//  LexOne
//
//  Shared "upload a document" flow: action sheet (Files / Photos), size check and MIME type.
//  Used by ClientDocumentsPage (client) and LawyerCaseDocumentsPage (lawyer).
//

import UIKit
import UniformTypeIdentifiers
import PhotosUI

final class DocumentPickerCoordinator: NSObject {

    static let MAX_BYTES = 25 * 1024 * 1024

    struct PickedFile {
        let data: Data
        let fileName: String
        let mimeType: String
    }

    private weak var presenter: UIViewController?
    private let onPicked: (PickedFile) -> Void

    init(presenter: UIViewController, onPicked: @escaping (PickedFile) -> Void) {
        self.presenter = presenter
        self.onPicked = onPicked
    }

    func present(from sourceView: UIView) {
        guard let presenter = presenter else { return }
        let sheet = UIAlertController(title: Utility.shared.localized("documents_upload", fallback: "Subir documento"), message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("documents_from_files", fallback: "Archivos (PDF, Word)"), style: .default) { [weak self] _ in
            self?.pickFile()
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("documents_from_photos", fallback: "Fotos"), style: .default) { [weak self] _ in
            self?.pickPhoto()
        })
        sheet.addAction(UIAlertAction(title: Utility.shared.localized("cancel", fallback: "Cancelar"), style: .cancel))
        sheet.popoverPresentationController?.sourceView = sourceView
        presenter.present(sheet, animated: true)
    }

    static func mimeType(forExtension ext: String) -> String {
        switch ext.lowercased() {
        case "pdf": return "application/pdf"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "heic": return "image/heic"
        case "doc": return "application/msword"
        case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        default: return "application/octet-stream"
        }
    }

    private func pickFile() {
        var types: [UTType] = [.pdf, .jpeg, .png, .heic]
        if let doc = UTType(filenameExtension: "doc") { types.append(doc) }
        if let docx = UTType(filenameExtension: "docx") { types.append(docx) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        presenter?.present(picker, animated: true)
    }

    private func pickPhoto() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        presenter?.present(picker, animated: true)
    }

    private func deliver(_ file: PickedFile) {
        guard file.data.count <= DocumentPickerCoordinator.MAX_BYTES else {
            presenter?.showCalendarMessage(Utility.shared.localized("documents_too_big", fallback: "El archivo supera 25 MB."))
            return
        }
        onPicked(file)
    }
}

extension DocumentPickerCoordinator: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        do {
            let data = try Data(contentsOf: url)
            deliver(PickedFile(data: data, fileName: url.lastPathComponent,
                               mimeType: DocumentPickerCoordinator.mimeType(forExtension: url.pathExtension)))
        } catch {
            print("DOCUMENT PICKER read error: \(error)")
            presenter?.showCalendarMessage(nil)
        }
    }
}

extension DocumentPickerCoordinator: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            DispatchQueue.main.async {
                guard let image = object as? UIImage, let data = image.jpegData(compressionQuality: 0.85) else {
                    if let error = error { print("DOCUMENT PICKER photo error: \(error)") }
                    self?.presenter?.showCalendarMessage(nil)
                    return
                }
                self?.deliver(PickedFile(data: data, fileName: "foto_\(Int(Date().timeIntervalSince1970)).jpg", mimeType: "image/jpeg"))
            }
        }
    }
}
