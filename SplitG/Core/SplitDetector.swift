import UIKit
import Vision
import CoreImage

struct SplitMeasurement {
    let gBoxInImage: CGRect   // in image pixel coords (origin top-left)
    let splitRatio: Double    // 0.0 = top, 1.0 = bottom of G
    let confidence: Double    // 0.0...1.0
}

enum SplitDetectorError: Error {
    case cgImageUnavailable
    case logoNotFound
    case pixelsUnavailable
}

enum SplitDetector {
    /// Analyse a captured photo and return a SplitScore.
    static func analyse(image: UIImage, completion: @escaping (Result<SplitScore, Error>) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(.failure(SplitDetectorError.cgImageUnavailable))
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let measurement = try findGAndSplit(in: cgImage, orientation: cgOrientation(from: image.imageOrientation))
                let score = ScoreCalculator.score(splitRatio: measurement.splitRatio, confidence: measurement.confidence)
                DispatchQueue.main.async { completion(.success(score)) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }
    }

    // MARK: - Pipeline

    private static func findGAndSplit(in cgImage: CGImage, orientation: CGImagePropertyOrientation) throws -> SplitMeasurement {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.customWords = ["GUINNESS"]
        request.minimumTextHeight = 0.02

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        try handler.perform([request])

        let observations = (request.results ?? [])
        guard let best = bestGuinnessObservation(observations) else {
            throw SplitDetectorError.logoNotFound
        }

        // Bounding box of the whole GUINNESS word (Vision coords: 0..1, origin bottom-left).
        let wordBox = best.observation.boundingBox

        // Approximate the G by taking the leftmost 1/length of the word box.
        let length = max(best.text.count, 1)
        let gWidthFraction = 1.0 / CGFloat(length)
        let gBoxNormalised = CGRect(
            x: wordBox.minX,
            y: wordBox.minY,
            width: wordBox.width * gWidthFraction,
            height: wordBox.height
        )

        // Convert Vision normalised coords → image pixel coords (origin top-left).
        let width  = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let gBoxPixels = CGRect(
            x: gBoxNormalised.minX * width,
            y: (1.0 - gBoxNormalised.maxY) * height,
            width: gBoxNormalised.width * width,
            height: gBoxNormalised.height * height
        ).integral

        // Expand a little above/below the G so we can see whether the beer level is near the centre.
        let padded = expand(rect: gBoxPixels, fractionY: 0.1, imageSize: CGSize(width: width, height: height))

        let (splitRatio, transitionStrength) = try detectStoutFoamBoundary(in: cgImage, rect: padded)

        let textConfidence = Double(best.confidence)
        let confidence = min(1.0, textConfidence * transitionStrength)

        return SplitMeasurement(
            gBoxInImage: padded,
            splitRatio: splitRatio,
            confidence: confidence
        )
    }

    private struct GuinnessHit {
        let observation: VNRecognizedTextObservation
        let text: String
        let confidence: Float
    }

    private static func bestGuinnessObservation(_ observations: [VNRecognizedTextObservation]) -> GuinnessHit? {
        var best: GuinnessHit?
        for obs in observations {
            guard let candidate = obs.topCandidates(1).first else { continue }
            let upper = candidate.string.uppercased()
            let score: Float
            if upper == "GUINNESS" {
                score = candidate.confidence + 0.2
            } else if upper.hasPrefix("GUIN") || upper.hasSuffix("NESS") {
                score = candidate.confidence + 0.1
            } else if upper.hasPrefix("G") {
                score = candidate.confidence - 0.05
            } else {
                continue
            }
            if best == nil || score > best!.confidence {
                best = GuinnessHit(observation: obs, text: candidate.string, confidence: score)
            }
        }
        return best
    }

    private static func detectStoutFoamBoundary(in cgImage: CGImage, rect: CGRect) throws -> (ratio: Double, strength: Double) {
        guard let cropped = cgImage.cropping(to: rect) else {
            throw SplitDetectorError.pixelsUnavailable
        }
        let w = cropped.width
        let h = cropped.height
        guard w > 0, h > 4 else { throw SplitDetectorError.pixelsUnavailable }

        // Render to a single-channel (grayscale) 8-bit buffer.
        var pixels = [UInt8](repeating: 0, count: w * h)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            throw SplitDetectorError.pixelsUnavailable
        }
        ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: w, height: h))

        // Mean luminance per row.
        var rowMean = [Double](repeating: 0, count: h)
        for y in 0..<h {
            var sum: Int = 0
            let base = y * w
            for x in 0..<w {
                sum += Int(pixels[base + x])
            }
            rowMean[y] = Double(sum) / Double(w)
        }

        // Find strongest dark→light transition using an 8px differential.
        let k = max(2, h / 20)
        var bestY = 0
        var bestDelta = 0.0
        for y in k..<h {
            let delta = rowMean[y] - rowMean[y - k]
            if delta > bestDelta {
                bestDelta = delta
                bestY = y - k / 2
            }
        }

        // Ratio within padded box.
        let ratio = Double(bestY) / Double(h)
        // Normalise the transition delta to 0...1 (250 ~= very sharp dark→light).
        let strength = min(1.0, max(0.0, bestDelta / 120.0))
        return (ratio, strength)
    }

    private static func expand(rect: CGRect, fractionY: CGFloat, imageSize: CGSize) -> CGRect {
        let dy = rect.height * fractionY
        let newY = max(0, rect.minY - dy)
        let newH = min(imageSize.height - newY, rect.height + 2 * dy)
        return CGRect(x: rect.minX, y: newY, width: rect.width, height: newH).integral
    }

    private static func cgOrientation(from orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .up:            return .up
        case .down:          return .down
        case .left:          return .left
        case .right:         return .right
        case .upMirrored:    return .upMirrored
        case .downMirrored:  return .downMirrored
        case .leftMirrored:  return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default:    return .up
        }
    }
}
