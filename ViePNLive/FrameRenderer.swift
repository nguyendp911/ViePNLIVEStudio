import AVFoundation
import CoreImage
import UIKit
import Vision

final class FrameRenderer {
    static let size = CGSize(width: 720, height: 1280)
    private let bounds = CGRect(x: 0, y: 0, width: 720, height: 1280)
    private let context = CIContext(options: [.cacheIntermediates: false])
    private let colorSpace = CGColorSpaceCreateDeviceRGB()
    private let segment = VNGeneratePersonSegmentationRequest()
    private var pool: CVPixelBufferPool?
    private var overlay: CIImage?
    private var lastSettings: StudioSettings?
    private var lastCaption = ""
    private var trackingOffset: CGFloat = 0
    init() {
        segment.qualityLevel = .fast
        segment.outputPixelFormat = kCVPixelFormatType_OneComponent8
        let attrs: [String: Any] = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: 720, kCVPixelBufferHeightKey as String: 1280, kCVPixelBufferIOSurfacePropertiesKey as String: [:]]
        CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &pool)
    }
    func render(_ sample: CMSampleBuffer, media: CVPixelBuffer?, settings: StudioSettings, caption: String, preview: Bool) -> (CMSampleBuffer, UIImage?)? {
        guard let camera = CMSampleBufferGetImageBuffer(sample), let pool else { return nil }
        let isMedia = settings.scene == .media
        var frame = CIImage(cvPixelBuffer: media ?? camera)
        let e = frame.extent
        let zoom = isMedia ? 1 : max(CGFloat(settings.zoom), settings.autoFraming ? 1.25 : 1)
        let scale = max(bounds.width / e.width, bounds.height / e.height) * zoom
        if settings.autoFraming && !isMedia && settings.scene != .pause {
            let req = VNDetectFaceRectanglesRequest()
            if (try? VNImageRequestHandler(ciImage: frame, options: [:]).perform([req])) != nil, let face = req.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width }) {
                let target = (0.5 - face.boundingBox.midX) * e.width * scale
                let limit = max(0, (e.width * scale - bounds.width) / 2)
                trackingOffset = trackingOffset * 0.85 + min(limit, max(-limit, target)) * 0.15
            }
        } else { trackingOffset = 0 }
        frame = frame.transformed(by: CGAffineTransform(translationX: -e.minX, y: -e.minY)).transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        frame = frame.transformed(by: CGAffineTransform(translationX: (bounds.width - frame.extent.width) / 2 + trackingOffset, y: (bounds.height - frame.extent.height) / 2)).cropped(to: bounds)
        if settings.backgroundBlur && !isMedia && settings.scene != .pause {
            let handler = VNImageRequestHandler(ciImage: frame, options: [:])
            if (try? handler.perform([segment])) != nil, let maskBuffer = segment.results?.first?.pixelBuffer {
                var mask = CIImage(cvPixelBuffer: maskBuffer)
                mask = mask.transformed(by: CGAffineTransform(scaleX: bounds.width / mask.extent.width, y: bounds.height / mask.extent.height)).cropped(to: bounds)
                let blurred: CIImage
                if settings.backgroundStyle == "Midnight" { blurred = CIImage(color: CIColor(red: 0.055, green: 0.06, blue: 0.13)).cropped(to: bounds) }
                else if settings.backgroundStyle == "Studio" { blurred = CIImage(color: CIColor(red: 0.035, green: 0.21, blue: 0.25)).cropped(to: bounds) }
                else { blurred = frame.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 24]).cropped(to: bounds) }
                frame = frame.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: blurred, kCIInputMaskImageKey: mask])
            }
        }
        if settings.softness > 0 && !isMedia {
            let soft = frame.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: settings.softness * 3]).cropped(to: bounds)
            frame = soft.applyingFilter("CIDissolveTransition", parameters: [kCIInputTargetImageKey: frame, kCIInputTimeKey: 0.65]).cropped(to: bounds)
        }
        if settings.faceLight > 0 && !isMedia && settings.scene != .pause {
            let request = VNDetectFaceRectanglesRequest()
            let handler = VNImageRequestHandler(ciImage: frame, options: [:])
            if (try? handler.perform([request])) != nil, let face = request.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width }) {
                let r = face.boundingBox
                let center = CIVector(x: r.midX * bounds.width, y: r.midY * bounds.height)
                let radius = max(r.width * bounds.width, r.height * bounds.height) * 0.55
                let mask = CIFilter(name: "CIRadialGradient", parameters: ["inputCenter": center, "inputRadius0": radius * 0.25, "inputRadius1": radius * 1.35, "inputColor0": CIColor.white, "inputColor1": CIColor.black])?.outputImage?.cropped(to: bounds)
                if let mask { let lit = frame.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: settings.faceLight * 0.65]); frame = lit.applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: frame, kCIInputMaskImageKey: mask]) }
            }
        }
        switch settings.look {
        case .natural: break
        case .cinema: frame = frame.applyingFilter("CIPhotoEffectProcess")
        case .warm: frame = frame.applyingFilter("CITemperatureAndTint", parameters: ["inputNeutral": CIVector(x: 6500, y: 0), "inputTargetNeutral": CIVector(x: 7800, y: 0)])
        case .mono: frame = frame.applyingFilter("CIPhotoEffectNoir")
        }
        frame = frame.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: settings.exposure]).applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: settings.saturation])
        if settings.scene == .pause || (isMedia && media == nil) { frame = CIImage(color: CIColor(red: 0.035, green: 0.04, blue: 0.075)).cropped(to: bounds) }
        if lastSettings != settings || lastCaption != caption { overlay = makeOverlay(settings, caption: caption); lastSettings = settings; lastCaption = caption }
        if let overlay { frame = overlay.composited(over: frame) }
        var buffer: CVPixelBuffer?
        let limit = [kCVPixelBufferPoolAllocationThresholdKey as String: 16] as CFDictionary
        guard CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(nil, pool, limit, &buffer) == kCVReturnSuccess, let buffer else { return nil }
        context.render(frame, to: buffer, bounds: bounds, colorSpace: colorSpace)
        var desc: CMVideoFormatDescription?
        guard CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: buffer, formatDescriptionOut: &desc) == noErr, let desc else { return nil }
        var timing = CMSampleTimingInfo(duration: CMSampleBufferGetDuration(sample), presentationTimeStamp: CMSampleBufferGetPresentationTimeStamp(sample), decodeTimeStamp: .invalid)
        var out: CMSampleBuffer?
        guard CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: buffer, formatDescription: desc, sampleTiming: &timing, sampleBufferOut: &out) == noErr, let out else { return nil }
        let thumb = preview ? context.createCGImage(frame, from: bounds).map { UIImage(cgImage: $0) } : nil
        return (out, thumb)
    }
    private func makeOverlay(_ s: StudioSettings, caption: String) -> CIImage? {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = false
        let image = UIGraphicsImageRenderer(size: Self.size, format: format).image { _ in
            func draw(_ text: String, at y: CGFloat, size: CGFloat, weight: UIFont.Weight) {
                let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineBreakMode = .byTruncatingTail
                (text as NSString).draw(in: CGRect(x: 48, y: y, width: 624, height: size * 2.6), withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: UIColor.white, .paragraphStyle: p])
            }
            if s.scene == .pause { draw("TẠM NGHỈ", at: 480, size: 46, weight: .heavy); draw("Chúng tôi sẽ trở lại", at: 560, size: 26, weight: .medium) }
            if s.scene == .media { UIColor.black.withAlphaComponent(0.7).setFill(); UIBezierPath(roundedRect: CGRect(x: 40,y: 130,width: 310,height: 50),cornerRadius: 12).fill(); ("VIDEO ĐÃ GHI" as NSString).draw(at: CGPoint(x: 60,y: 140),withAttributes:[.font:UIFont.boldSystemFont(ofSize: 24),.foregroundColor:UIColor.white]) }
            if !s.logoText.isEmpty { draw(String(s.logoText.prefix(30)), at: 220, size: 25, weight: .bold) }
            if s.showBanner {
                UIColor.black.withAlphaComponent(0.78).setFill()
                UIBezierPath(roundedRect: CGRect(x: 35,y: 940,width: 650,height: 144),cornerRadius: 20).fill()
                draw(s.title, at: 956, size: 34, weight: .heavy); draw(s.subtitle, at: 1007, size: 24, weight: .medium)
            }
            if s.captions && !caption.isEmpty {
                UIColor.black.withAlphaComponent(0.72).setFill(); UIBezierPath(roundedRect: CGRect(x: 35,y: 790,width: 650,height: 132),cornerRadius: 16).fill()
                draw(String(caption.suffix(130)), at: 810, size: 30, weight: .semibold)
            }
        }
        return CIImage(image: image)
    }
}
