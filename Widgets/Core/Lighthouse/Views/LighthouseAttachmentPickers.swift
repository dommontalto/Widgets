//
//  LighthouseAttachmentPickers.swift
//  Widgets
//

import PDFKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

extension View {
    // Presents the camera, photos or files picker the bar's "+" chose, and adds what comes back to
    // the attachments waiting in the bar. Shared by Lighthouse and the ask bar on inner screens.
    func lighthouseAttachmentPickers(
        source: Binding<BrightChatAttachmentSource?>,
        attachments: Binding<[BrightChatAttachment]>
    ) -> some View {
        modifier(LighthouseAttachmentPickers(source: source, attachments: attachments))
    }
}

private struct LighthouseAttachmentPickers: ViewModifier {
    @Binding var source: BrightChatAttachmentSource?
    @Binding var attachments: [BrightChatAttachment]

    @State private var pickedPhotos = [PhotosPickerItem]()

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: picking(.photos),
                selection: $pickedPhotos,
                maxSelectionCount: Constants.maxAttachments,
                matching: .images
            )
            .onChange(of: pickedPhotos) { _, items in
                guard !items.isEmpty else { return }
                pickedPhotos = []
                Task { await attach(items) }
            }
            .fullScreenCover(isPresented: picking(.camera)) {
                BrightCameraPicker { image in
                    attachments.append(BrightChatAttachment(image: image))
                }
                .ignoresSafeArea()
            }
            .fileImporter(
                isPresented: picking(.files),
                allowedContentTypes: [.image, .pdf],
                allowsMultipleSelection: true
            ) { result in
                attach(try? result.get())
            }
    }

    private func picking(_ picker: BrightChatAttachmentSource) -> Binding<Bool> {
        Binding(
            get: { source == picker },
            set: { if !$0, source == picker { source = nil } }
        )
    }

    private func attach(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { continue }
            attachments.append(BrightChatAttachment(image: image))
        }
    }

    private func attach(_ urls: [URL]?) {
        for url in urls ?? [] {
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            guard let data = try? Data(contentsOf: url) else { continue }
            if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true {
                guard let preview = PDFDocument(data: data)?.page(at: 0)?.thumbnail(of: Constants.pdfPreviewSize, for: .mediaBox) else { continue }
                attachments.append(BrightChatAttachment(image: preview, file: data, contentType: "application/pdf"))
            } else if let image = UIImage(data: data) {
                attachments.append(BrightChatAttachment(image: image))
            }
        }
    }

    private enum Constants {
        static let maxAttachments = 4
        static let pdfPreviewSize = CGSize(width: 240, height: 320)
    }
}
