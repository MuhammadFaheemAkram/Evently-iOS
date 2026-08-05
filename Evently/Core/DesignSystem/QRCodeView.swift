//
//  QRCodeView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI
import CoreImage.CIFilterBuiltins

/// Renders a scannable QR code from a ticket's payload string.
///
/// Uses Core Image's built-in generator (no third-party dependency). The result
/// is cached per string so it isn't regenerated on every layout pass.
struct QRCodeView: View {
    let text: String
    var size: CGFloat = 160

    var body: some View {
        Group {
            if let image = Self.qrImage(for: text) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "qrcode")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Theme.Colors.primaryText)
            }
        }
        .frame(width: size, height: size)
        .padding(Theme.Spacing.sm)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .accessibilityLabel("QR code")
    }

    // MARK: - Generation

    private static let context = CIContext()
    private static let filter = CIFilter.qrCodeGenerator()
    private static var cache: [String: UIImage] = [:]

    private static func qrImage(for text: String) -> UIImage? {
        if let cached = cache[text] { return cached }
        filter.message = Data(text.utf8)
        guard let output = filter.outputImage?
            .transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cgImage = context.createCGImage(output, from: output.extent) else {
            return nil
        }
        let image = UIImage(cgImage: cgImage)
        cache[text] = image
        return image
    }
}

#Preview {
    QRCodeView(text: "EVENTLY-evt-1-ABCD1234")
        .padding()
}
