import AppIntents
import Foundation
import Photos
import UIKit

public struct WallpaperRenderInput: Sendable {
    public let dayNumber: Int
    public let referenceTitle: String
    public let scriptureExcerpt: String
    public let translationCode: String
    public let date: SimpleCalendarDate
    public let prefs: WallpaperPreferencesState
}

public enum ScriptureWallpaperRenderer {
    private struct Palette {
        let top: UIColor
        let bottom: UIColor
        let primaryText: UIColor
        let secondaryText: UIColor
        let accent: UIColor
        let card: UIColor
    }

    public static func render(
        input: WallpaperRenderInput,
        size: CGSize = CGSize(width: 1179, height: 2556)
    ) -> UIImage {
        let safeW = min(max(size.width, 480), 1440)
        let safeH = min(max(size.height, 880), 3120)
        let palette = paletteFor(input.prefs.template)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: safeW, height: safeH), format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()

            // 1. Background Linear Gradient
            let colors = [palette.top.cgColor, palette.bottom.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
                cg.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: 0, y: safeH),
                    options: []
                )
            }

            // 2. Atmosphere artwork by template
            drawAtmosphere(in: cg, width: safeW, height: safeH, template: input.prefs.template, palette: palette)

            // 3. Opacity veil for readability
            let veilAlpha = (1.0 - min(max(input.prefs.backgroundOpacity, 0.25), 1.0)) * 0.72
            if veilAlpha > 0.01 {
                palette.bottom.withAlphaComponent(veilAlpha).setFill()
                cg.fill(CGRect(x: 0, y: 0, width: safeW, height: safeH))
            }

            let scale = safeW / 1179.0
            let fontScale = min(max(input.prefs.fontSizeScale, 0.8), 1.35)
            let marginX = 96.0 * scale
            let contentWidth = safeW - marginX * 2.0

            let align: NSTextAlignment = input.prefs.textAlignment == .center ? .center : .left
            let paragraphQuote = NSMutableParagraphStyle()
            paragraphQuote.alignment = align
            paragraphQuote.lineHeightMultiple = 1.28

            let paragraphHeader = NSMutableParagraphStyle()
            paragraphHeader.alignment = align
            paragraphHeader.lineHeightMultiple = 1.08

            let quoteFont: UIFont = {
                switch input.prefs.fontStyle {
                case .serif:
                    return UIFont.firstWordLora(size: 46.0 * scale * fontScale, weightValue: 400)
                case .editorial:
                    return UIFont.firstWordLora(size: 46.0 * scale * fontScale, weightValue: 650)
                case .sans:
                    return UIFont.firstWordJakarta(size: 43.0 * scale * fontScale, weightValue: 450)
                }
            }()

            let refFont = UIFont.firstWordLora(size: 54.0 * scale * min(fontScale, 1.2), weightValue: 700)
            let uiBold = UIFont.firstWordJakarta(size: 28.0 * scale, weightValue: 700)
            let transFont = UIFont.firstWordJakarta(size: 30.0 * scale, weightValue: 500)

            var dayMeta = String(format: "DAY %03d / 365", input.dayNumber)
            if input.prefs.showDate {
                dayMeta += "  •  \(input.date.formatted("MMM d, yyyy").uppercased())"
            }

            let metaAttr = NSAttributedString(
                string: dayMeta,
                attributes: [
                    .font: uiBold,
                    .foregroundColor: palette.accent,
                    .kern: 3.4 * scale,
                    .paragraphStyle: paragraphHeader
                ]
            )
            let refAttr = NSAttributedString(
                string: input.referenceTitle.uppercased(),
                attributes: [
                    .font: refFont,
                    .foregroundColor: palette.primaryText,
                    .paragraphStyle: paragraphHeader
                ]
            )
            let quoteAttr = NSAttributedString(
                string: "“\(input.scriptureExcerpt)”",
                attributes: [
                    .font: quoteFont,
                    .foregroundColor: palette.primaryText,
                    .paragraphStyle: paragraphQuote
                ]
            )
            let transAttr = NSAttributedString(
                string: "— \(input.translationCode)",
                attributes: [
                    .font: transFont,
                    .foregroundColor: palette.secondaryText,
                    .paragraphStyle: paragraphHeader
                ]
            )

            let metaRect = metaAttr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil)
            let refRect = refAttr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil)
            let quoteRect = quoteAttr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil)
            let transRect = transAttr.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil)

            let brandH: CGFloat = input.prefs.showBranding ? 56.0 * scale : 0
            let totalH = brandH + metaRect.height + 24.0 * scale + refRect.height + 34.0 * scale + quoteRect.height + 24.0 * scale + transRect.height

            // iPhone Lock Screen safe zone: below time/date widgets [0.33 .. 0.80]
            let safeTop = safeH * 0.34
            let safeSpan = safeH * 0.45
            var cursorY = safeTop + max(16.0 * scale, (safeSpan - totalH) / 2.0)

            if input.prefs.template == .nature || input.prefs.template == .sunrise {
                let cardRect = CGRect(
                    x: marginX - 32.0 * scale,
                    y: cursorY - 40.0 * scale,
                    width: contentWidth + 64.0 * scale,
                    height: totalH + 80.0 * scale
                )
                let path = UIBezierPath(roundedRect: cardRect, cornerRadius: 36.0 * scale)
                palette.card.setFill()
                path.fill()
            }

            if input.prefs.template == .classicBible {
                let inset = 48.0 * scale
                let frameRect = CGRect(x: inset, y: inset, width: safeW - inset * 2, height: safeH - inset * 2)
                let path = UIBezierPath(roundedRect: frameRect, cornerRadius: 32.0 * scale)
                path.lineWidth = 2.5 * scale
                palette.accent.withAlphaComponent(0.42).setStroke()
                path.stroke()
            }

            if input.prefs.showBranding {
                let brandAttr = NSAttributedString(
                    string: "FIRST WORD",
                    attributes: [
                        .font: uiBold,
                        .foregroundColor: palette.secondaryText,
                        .kern: 5.5 * scale,
                        .paragraphStyle: paragraphHeader
                    ]
                )
                brandAttr.draw(in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: 42.0 * scale))
                cursorY += brandH
            }

            metaAttr.draw(in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: metaRect.height + 6))
            cursorY += metaRect.height + 22.0 * scale

            refAttr.draw(in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: refRect.height + 6))
            cursorY += refRect.height + 16.0 * scale

            // Hairline accent rule
            let ruleW = 120.0 * scale
            let ruleX = align == .center ? (safeW - ruleW) / 2.0 : marginX
            palette.accent.withAlphaComponent(0.75).setFill()
            cg.fill(CGRect(x: ruleX, y: cursorY, width: ruleW, height: 3.0 * scale))
            cursorY += 26.0 * scale

            quoteAttr.draw(in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: quoteRect.height + 8))
            cursorY += quoteRect.height + 24.0 * scale

            transAttr.draw(in: CGRect(x: marginX, y: cursorY, width: contentWidth, height: transRect.height + 6))
        }
    }

    public static func renderAndPersistLatestPNG(
        prefs: WallpaperPreferencesState? = nil
    ) async throws -> URL {
        let userPrefs = try await UserDatabase.shared.loadUserPreferences()
        let wallPrefs: WallpaperPreferencesState
        if let prefs {
            wallPrefs = prefs
        } else {
            wallPrefs = try await UserDatabase.shared.loadWallpaperPreferences()
        }
        let dashboard = try await UserDatabase.shared.loadJourneyDashboard()
        let today = dashboard.activeReadingDay
        let dayNum = today?.dayNumber ?? 1
        let summary = today?.summaryTitle ?? "Matt. 1  •  Gen. 1–2"

        var excerpt = "In the beginning God created the heaven and the earth."
        if let first = today?.passages.first {
            let chapters = try await BibleDatabase.shared.passageChapters(
                translationId: userPrefs.preferredTranslationId,
                passage: first.asPassageRange
            )
            let verses = chapters.flatMap(\.verses).prefix(wallPrefs.excerptLength.maxVerses)
            if !verses.isEmpty {
                excerpt = verses.map(\.text).joined(separator: " ")
            }
        }

        let input = WallpaperRenderInput(
            dayNumber: dayNum,
            referenceTitle: summary,
            scriptureExcerpt: excerpt,
            translationCode: userPrefs.preferredTranslationId,
            date: today?.scheduledDate ?? SimpleCalendarDate.today(timeZoneIdentifier: userPrefs.selectedTimeZoneId),
            prefs: wallPrefs
        )
        let image = render(input: input)
        let outURL = AppGroupPaths.latestWallpaperURL()
        guard let pngData = image.pngData() else {
            throw BibleDatabaseError.invalidTranslationPayload("Unable to encode PNG wallpaper.")
        }
        try pngData.write(to: outURL, options: .atomic)
        return outURL
    }

    public static func saveImageToPhotosLibrary(_ image: UIImage) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw BibleDatabaseError.invalidTranslationPayload("Photos permission is needed to save your Scripture wallpaper.")
        }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }

    private static func drawAtmosphere(
        in cg: CGContext,
        width: CGFloat,
        height: CGFloat,
        template: WallpaperTemplate,
        palette: Palette
    ) {
        switch template {
        case .sunrise:
            let center = CGPoint(x: width * 0.5, y: height * 0.25)
            let colors = [UIColor(red: 0.94, green: 0.78, blue: 0.48, alpha: 0.45).cgColor, UIColor.clear.cgColor] as CFArray
            if let radial = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 1.0]) {
                cg.drawRadialGradient(radial, startCenter: center, startRadius: 10, endCenter: center, endRadius: width * 0.85, options: [])
            }
        case .nature:
            palette.accent.withAlphaComponent(0.18).setFill()
            let ridge = UIBezierPath()
            ridge.move(to: CGPoint(x: 0, y: height * 0.82))
            ridge.addCurve(
                to: CGPoint(x: width, y: height * 0.78),
                controlPoint1: CGPoint(x: width * 0.35, y: height * 0.71),
                controlPoint2: CGPoint(x: width * 0.68, y: height * 0.87)
            )
            ridge.addLine(to: CGPoint(x: width, y: height))
            ridge.addLine(to: CGPoint(x: 0, y: height))
            ridge.close()
            ridge.fill()
        case .classicBible, .minimalist, .darkMode, .elegantTypography:
            palette.accent.withAlphaComponent(0.08).setFill()
            cg.fillEllipse(in: CGRect(x: width * 0.58, y: -height * 0.08, width: width * 0.65, height: width * 0.65))
        }
    }

    private static func paletteFor(_ template: WallpaperTemplate) -> Palette {
        switch template {
        case .minimalist:
            return Palette(
                top: UIColor(red: 0.969, green: 0.957, blue: 0.925, alpha: 1),
                bottom: UIColor(red: 0.925, green: 0.902, blue: 0.847, alpha: 1),
                primaryText: UIColor(red: 0.129, green: 0.129, blue: 0.122, alpha: 1),
                secondaryText: UIColor(red: 0.376, green: 0.361, blue: 0.325, alpha: 1),
                accent: UIColor(red: 0.082, green: 0.224, blue: 0.176, alpha: 1),
                card: UIColor.white.withAlphaComponent(0.75)
            )
        case .classicBible:
            return Palette(
                top: UIColor(red: 0.082, green: 0.224, blue: 0.176, alpha: 1),
                bottom: UIColor(red: 0.047, green: 0.137, blue: 0.106, alpha: 1),
                primaryText: UIColor(red: 0.965, green: 0.949, blue: 0.910, alpha: 1),
                secondaryText: UIColor(red: 0.843, green: 0.729, blue: 0.478, alpha: 1),
                accent: UIColor(red: 0.843, green: 0.729, blue: 0.478, alpha: 1),
                card: UIColor.black.withAlphaComponent(0.25)
            )
        case .nature:
            return Palette(
                top: UIColor(red: 0.118, green: 0.227, blue: 0.204, alpha: 1),
                bottom: UIColor(red: 0.067, green: 0.125, blue: 0.110, alpha: 1),
                primaryText: UIColor(red: 0.949, green: 0.937, blue: 0.902, alpha: 1),
                secondaryText: UIColor(red: 0.722, green: 0.831, blue: 0.773, alpha: 1),
                accent: UIColor(red: 0.576, green: 0.741, blue: 0.655, alpha: 1),
                card: UIColor(red: 0.05, green: 0.10, blue: 0.08, alpha: 0.56)
            )
        case .sunrise:
            return Palette(
                top: UIColor(red: 0.298, green: 0.231, blue: 0.176, alpha: 1),
                bottom: UIColor(red: 0.125, green: 0.149, blue: 0.137, alpha: 1),
                primaryText: UIColor(red: 0.980, green: 0.953, blue: 0.902, alpha: 1),
                secondaryText: UIColor(red: 0.910, green: 0.769, blue: 0.510, alpha: 1),
                accent: UIColor(red: 0.910, green: 0.769, blue: 0.510, alpha: 1),
                card: UIColor(red: 0.12, green: 0.11, blue: 0.09, alpha: 0.55)
            )
        case .darkMode:
            return Palette(
                top: UIColor(red: 0.075, green: 0.090, blue: 0.082, alpha: 1),
                bottom: UIColor(red: 0.031, green: 0.039, blue: 0.035, alpha: 1),
                primaryText: UIColor(red: 0.941, green: 0.925, blue: 0.886, alpha: 1),
                secondaryText: UIColor(red: 0.675, green: 0.655, blue: 0.608, alpha: 1),
                accent: UIColor(red: 0.831, green: 0.718, blue: 0.463, alpha: 1),
                card: UIColor.black.withAlphaComponent(0.35)
            )
        case .elegantTypography:
            return Palette(
                top: UIColor(red: 0.949, green: 0.925, blue: 0.875, alpha: 1),
                bottom: UIColor(red: 0.898, green: 0.867, blue: 0.796, alpha: 1),
                primaryText: UIColor(red: 0.094, green: 0.188, blue: 0.153, alpha: 1),
                secondaryText: UIColor(red: 0.486, green: 0.373, blue: 0.149, alpha: 1),
                accent: UIColor(red: 0.722, green: 0.584, blue: 0.310, alpha: 1),
                card: UIColor.white.withAlphaComponent(0.65)
            )
        }
    }
}

@available(iOS 17.0, *)
public struct GenerateTodayWallpaperIntent: AppIntent {
    public static var title: LocalizedStringResource = "Generate Today's Scripture Wallpaper"
    public static var description = IntentDescription(
        "Renders today's FIRST WORD daily Scripture image so your Apple Shortcuts personal automation can update your Lock Screen wallpaper automatically."
    )

    public init() {}

    public func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let url = try await ScriptureWallpaperRenderer.renderAndPersistLatestPNG()
        let data = try Data(contentsOf: url)
        let file = IntentFile(data: data, filename: "first-word-today-wallpaper.png", typeIdentifier: "public.png")
        return .result(value: file)
    }
}
