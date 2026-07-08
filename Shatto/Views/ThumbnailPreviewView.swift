import SwiftUI

struct ThumbnailPreviewView: View {
    let result: CaptureResult

    var body: some View {
        Image(nsImage: result.image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: 220, maxHeight: 160)
            .background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 4)
            .padding(8)
    }
}
