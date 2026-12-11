//
//  ImageFramer.swift
//  Wayfolio
//
//  Created by ZAKA on 12/2/26.
//

import SwiftUI
import PhotosUI
import UIKit

/// A photo chosen from the library, ready to frame before it is saved.
struct FramingImage: Identifiable {
    let id = UUID()
    let image: UIImage

    /// Decodes the picked photo and waits for the picker to leave the screen.
    @MainActor
    static func load(from item: PhotosPickerItem?) async -> FramingImage? {
        guard let data = try? await item?.loadTransferable(type: Data.self),
              let image = UIImage(data: data)?.preparedForFraming() else { return nil }
        try? await Task.sleep(for: .milliseconds(350))
        return FramingImage(image: image)
    }
}

/// Drag and pinch a photo behind a fixed frame, then save the visible part.
struct ImageFramer: View {
    enum Kind {
        /// Square crop, shown through a circle.
        case avatar
        /// 3:4 crop, matching the adventure cover.
        case cover

        var instruction: LocalizedStringKey {
            switch self {
            case .avatar: "Drag and pinch to frame your avatar"
            case .cover: "Drag and pinch to frame the cover"
            }
        }

        var frameLabel: LocalizedStringKey {
            switch self {
            case .avatar: "Avatar frame"
            case .cover: "Cover frame"
            }
        }

        fileprivate var outputMaxEdge: CGFloat {
            switch self {
            case .avatar: 960
            case .cover: 1600
            }
        }
    }

    let image: UIImage
    let kind: Kind
    let onCancel: () -> Void
    let onChoose: (Data) -> Void

    @State private var viewport: CGSize = .zero
    @State private var scale: CGFloat = 1
    @State private var committedScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var committedOffset: CGSize = .zero
    @State private var isMagnifying = false
    @State private var pinchGeneration = 0
    @State private var dragIsActive = false
    @State private var dragPinchGeneration = 0
    @State private var resetCount = 0

    private static let minimumScale: CGFloat = 1
    private static let maximumScale: CGFloat = 4

    private var crop: CGSize { cropSize(fitting: viewport) }

    private var isAtIdentity: Bool {
        abs(scale - 1) < 0.01 && abs(offset.width) < 0.5 && abs(offset.height) < 0.5
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                topBar
                canvas
                bottomBar
            }
            .padding(restoredSafePadding(in: geo))
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(Color.black)
        .presentationBackground(Color.black)
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled()
        .sensoryFeedback(.selection, trigger: resetCount)
    }

    /// The cover shown after the photo picker can be laid out under the status bar and Home indicator.
    /// Add back only the inset that SwiftUI did not already apply.
    private func restoredSafePadding(in geo: GeometryProxy) -> EdgeInsets {
        let frame = geo.frame(in: .global)
        guard frame.width > 1, frame.height > 1,
              let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows)
                .first(where: \.isKeyWindow) else { return EdgeInsets() }
        let insets = window.safeAreaInsets
        let bounds = window.bounds
        return EdgeInsets(
            top: max(0, insets.top - frame.minY),
            leading: max(0, insets.left - frame.minX),
            bottom: max(0, insets.bottom - (bounds.maxY - frame.maxY)),
            trailing: max(0, insets.right - (bounds.maxX - frame.maxX))
        )
    }

    private var topBar: some View {
        ZStack {
            Text("Move and Scale")
                .font(.headline)
            HStack {
                Button("Cancel", action: onCancel)
                Spacer()
                Button("Choose", action: choose)
                    .fontWeight(.semibold)
            }
            .font(.body)
        }
        .foregroundStyle(.white)
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .frame(minHeight: 44)
    }

    private var canvas: some View {
        GeometryReader { geo in
            let crop = cropSize(fitting: geo.size)
            let base = baseSize(covering: crop)
            ZStack {
                Color.black
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: base.width, height: base.height)
                    .scaleEffect(scale)
                    .offset(offset)
                dimmer(crop: crop)
                ThirdsGrid()
                    .stroke(.white.opacity(0.55), lineWidth: 0.5)
                    .frame(width: crop.width, height: crop.height)
                    .clipShape(clipShape)
                    .allowsHitTesting(false)
                frameStroke(crop: crop)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(dragGesture(crop: crop))
            .simultaneousGesture(magnifyGesture(crop: crop, viewport: geo.size))
            .onAppear { updateViewport(geo.size) }
            .onChange(of: geo.size) { _, newSize in
                updateViewport(newSize)
            }
            .accessibilityLabel(kind.frameLabel)
            .accessibilityHint("Drag to move the photo. Pinch to zoom.")
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 6) {
            Button("Reset") { reset() }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.plain)
                .disabled(isAtIdentity)
                .opacity(isAtIdentity ? 0.35 : 1)
            Text(kind.instruction)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private func dimmer(crop: CGSize) -> some View {
        Color.black.opacity(0.55)
            .mask {
                Rectangle()
                    .overlay {
                        cutout
                            .frame(width: crop.width, height: crop.height)
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
            }
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var cutout: some View {
        switch kind {
        case .avatar:
            Circle()
        case .cover:
            Rectangle()
        }
    }

    private var clipShape: AnyShape {
        switch kind {
        case .avatar: AnyShape(Circle())
        case .cover: AnyShape(Rectangle())
        }
    }

    @ViewBuilder
    private func frameStroke(crop: CGSize) -> some View {
        switch kind {
        case .avatar:
            Circle()
                .strokeBorder(.black.opacity(0.45), lineWidth: 3)
                .overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }
                .frame(width: crop.width, height: crop.height)
                .allowsHitTesting(false)
        case .cover:
            Rectangle()
                .strokeBorder(.black.opacity(0.45), lineWidth: 3)
                .overlay { Rectangle().strokeBorder(.white, lineWidth: 1.5) }
                .frame(width: crop.width, height: crop.height)
                .allowsHitTesting(false)
        }
    }

    private func dragGesture(crop: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if !dragIsActive {
                    dragIsActive = true
                    dragPinchGeneration = pinchGeneration
                }
                guard dragPinchGeneration == pinchGeneration else { return }
                offset = clamped(
                    CGSize(
                        width: committedOffset.width + value.translation.width,
                        height: committedOffset.height + value.translation.height
                    ),
                    scale: scale,
                    crop: crop
                )
            }
            .onEnded { value in
                defer { dragIsActive = false }
                guard dragPinchGeneration == pinchGeneration else { return }
                offset = clamped(
                    CGSize(
                        width: committedOffset.width + value.translation.width,
                        height: committedOffset.height + value.translation.height
                    ),
                    scale: scale,
                    crop: crop
                )
                committedOffset = offset
            }
    }

    private func magnifyGesture(crop: CGSize, viewport: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if !isMagnifying {
                    isMagnifying = true
                    pinchGeneration += 1
                }
                applyMagnification(value.magnification, around: value.startLocation, viewport: viewport, crop: crop)
            }
            .onEnded { value in
                applyMagnification(value.magnification, around: value.startLocation, viewport: viewport, crop: crop)
                committedScale = scale
                committedOffset = offset
                isMagnifying = false
            }
    }

    /// Keeps the photo point under the pinch in place while the scale changes.
    private func applyMagnification(_ magnification: CGFloat, around location: CGPoint, viewport: CGSize, crop: CGSize) {
        let nextScale = min(max(committedScale * magnification, Self.minimumScale), Self.maximumScale)
        let zoom = committedScale > 0 ? nextScale / committedScale : 1
        let pinch = CGPoint(x: location.x - viewport.width / 2, y: location.y - viewport.height / 2)
        let proposed = CGSize(
            width: pinch.x * (1 - zoom) + committedOffset.width * zoom,
            height: pinch.y * (1 - zoom) + committedOffset.height * zoom
        )
        scale = nextScale
        offset = clamped(proposed, scale: nextScale, crop: crop)
    }

    private func updateViewport(_ size: CGSize) {
        viewport = size
        let crop = cropSize(fitting: size)
        offset = clamped(offset, scale: scale, crop: crop)
        committedOffset = offset
    }

    private func reset() {
        withAnimation(.spring(duration: 0.35)) {
            scale = 1
            committedScale = 1
            offset = .zero
            committedOffset = .zero
        }
        resetCount += 1
    }

    private func choose() {
        guard let data = framedJPEG() else { return }
        onChoose(data)
    }

    /// The frame, centered in the space between the bars.
    private func cropSize(fitting viewport: CGSize) -> CGSize {
        guard viewport.width > 1, viewport.height > 1 else { return .zero }
        let inset: CGFloat = 28
        let maxWidth = max(viewport.width - inset * 2, 1)
        let maxHeight = max(viewport.height - inset * 2, 1)
        switch kind {
        case .avatar:
            let side = min(maxWidth, maxHeight)
            return CGSize(width: side, height: side)
        case .cover:
            let aspect: CGFloat = 3.0 / 4.0
            var width = maxWidth
            var height = width / aspect
            if height > maxHeight {
                height = maxHeight
                width = height * aspect
            }
            return CGSize(width: width, height: height)
        }
    }

    /// Display size at scale 1: the photo covers the frame and can still be moved.
    private func baseSize(covering crop: CGSize) -> CGSize {
        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0, crop.width > 0, crop.height > 0 else {
            return .zero
        }
        let imageAspect = imageSize.width / imageSize.height
        let cropAspect = crop.width / crop.height
        if imageAspect > cropAspect {
            return CGSize(width: crop.height * imageAspect, height: crop.height)
        } else {
            return CGSize(width: crop.width, height: crop.width / imageAspect)
        }
    }

    private func clamped(_ proposed: CGSize, scale: CGFloat, crop: CGSize) -> CGSize {
        let base = baseSize(covering: crop)
        let displayed = CGSize(width: base.width * scale, height: base.height * scale)
        let maxX = max(0, (displayed.width - crop.width) / 2)
        let maxY = max(0, (displayed.height - crop.height) / 2)
        return CGSize(
            width: min(max(proposed.width, -maxX), maxX),
            height: min(max(proposed.height, -maxY), maxY)
        )
    }

    /// JPEG of the region inside the frame. Avatar output is square; cover output is 3:4.
    private func framedJPEG() -> Data? {
        let crop = crop
        guard crop.width > 1, crop.height > 1 else { return nil }
        let base = baseSize(covering: crop)
        let displayed = CGSize(width: base.width * scale, height: base.height * scale)
        guard displayed.width > 1, displayed.height > 1 else { return nil }

        let normX = ((displayed.width - crop.width) / 2 - offset.width) / displayed.width
        let normY = ((displayed.height - crop.height) / 2 - offset.height) / displayed.height
        let pixel = CGRect(
            x: normX * image.size.width,
            y: normY * image.size.height,
            width: crop.width / displayed.width * image.size.width,
            height: crop.height / displayed.height * image.size.height
        ).intersection(CGRect(origin: .zero, size: image.size))
        guard pixel.width > 1, pixel.height > 1 else { return nil }

        let longest = max(pixel.width, pixel.height)
        let factor = longest > kind.outputMaxEdge ? kind.outputMaxEdge / longest : 1
        let output = CGSize(width: max(pixel.width * factor, 1), height: max(pixel.height * factor, 1))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: output, format: format).image { _ in
            let drawScale = output.width / pixel.width
            image.draw(in: CGRect(
                x: -pixel.origin.x * drawScale,
                y: -pixel.origin.y * drawScale,
                width: image.size.width * drawScale,
                height: image.size.height * drawScale
            ))
        }
        return rendered.jpegData(compressionQuality: 0.8)
    }
}

/// Rule-of-thirds lines drawn inside the frame.
private struct ThirdsGrid: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for index in 1...2 {
            let x = rect.minX + rect.width * CGFloat(index) / 3
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
            let y = rect.minY + rect.height * CGFloat(index) / 3
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}

private extension UIImage {
    /// An upright copy, limited so framing stays smooth. The crop is taken from this copy.
    @MainActor
    func preparedForFraming(maxEdge: CGFloat = 3072) -> UIImage? {
        guard size.width > 1, size.height > 1 else { return nil }
        let longest = max(size.width, size.height)
        let ratio = longest > maxEdge ? maxEdge / longest : 1
        let newSize = CGSize(
            width: max((size.width * ratio).rounded(.down), 1),
            height: max((size.height * ratio).rounded(.down), 1)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

#Preview("Cover") {
    ImageFramer(
        image: UIImage(imageLiteralResourceName: "davinci_code"),
        kind: .cover,
        onCancel: {},
        onChoose: { _ in }
    )
}

#Preview("Avatar") {
    ImageFramer(
        image: UIImage(imageLiteralResourceName: "apple"),
        kind: .avatar,
        onCancel: {},
        onChoose: { _ in }
    )
}
