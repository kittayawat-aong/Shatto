import SwiftUI

struct ThumbnailPreviewView: View {
    let result: CaptureResult
    let onClose: () -> Void
    let onSave: () -> Void
    let onCopyImage: () -> Void
    let onCopyPath: () -> Void

    @State private var showCopyImageFeedback = false
    @State private var showCopyPathFeedback = false

    var body: some View {
        thumbnail
            .overlay(alignment: .topTrailing) {
                closeButton.padding(6)
            }
            .overlay {
                saveButton
            }
            .overlay(alignment: .bottomLeading) {
                copyImageButton.padding(6)
            }
            .overlay(alignment: .bottomTrailing) {
                copyPathButton.padding(6)
            }
            .padding(12)
    }

    private var thumbnail: some View {
        Image(nsImage: result.image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: 220, maxHeight: 160)
            .background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 4)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, .black.opacity(0.55))
                .font(.system(size: 30))
        }
        .buttonStyle(.plain)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
    }

    private var saveButton: some View {
        Button(action: onSave) {
            Label("Save", systemImage: "square.and.arrow.down.fill")
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .background(.black.opacity(0.6), in: Capsule())
    }

    private var copyImageButton: some View {
        Button(action: {
            onCopyImage()
            flash($showCopyImageFeedback)
        }) {
            Image(systemName: showCopyImageFeedback ? "checkmark.circle.fill" : "photo.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, showCopyImageFeedback ? Color.green.opacity(0.85) : .black.opacity(0.55))
                .font(.system(size: 28))
        }
        .buttonStyle(.plain)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .help("Copy Image")
    }

    private var copyPathButton: some View {
        Button(action: {
            onCopyPath()
            flash($showCopyPathFeedback)
        }) {
            Image(systemName: showCopyPathFeedback ? "checkmark.circle.fill" : "link.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, showCopyPathFeedback ? Color.green.opacity(0.85) : .black.opacity(0.55))
                .font(.system(size: 28))
        }
        .buttonStyle(.plain)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .help("Copy Path")
    }

    private func flash(_ flag: Binding<Bool>) {
        flag.wrappedValue = true
        Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            flag.wrappedValue = false
        }
    }
}
