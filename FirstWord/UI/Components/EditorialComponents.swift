import SwiftUI
import UIKit

public struct DawnBibleMark: View {
    public var primaryTint: Color = FirstWordColors.primary
    public var goldTint: Color = FirstWordColors.secondary
    public var size: CGFloat = 24

    public init(primaryTint: Color = FirstWordColors.primary, goldTint: Color = FirstWordColors.secondary, size: CGFloat = 24) {
        self.primaryTint = primaryTint
        self.goldTint = goldTint
        self.size = size
    }

    public var body: some View {
        Canvas { ctx, sz in
            let w = sz.width
            let h = sz.height

            let rays: [(CGPoint, CGPoint, CGFloat)] = [
                (CGPoint(x: w * 0.50, y: h * 0.08), CGPoint(x: w * 0.50, y: h * 0.25), w * 0.08),
                (CGPoint(x: w * 0.25, y: h * 0.16), CGPoint(x: w * 0.34, y: h * 0.29), w * 0.07),
                (CGPoint(x: w * 0.75, y: h * 0.16), CGPoint(x: w * 0.66, y: h * 0.29), w * 0.07)
            ]
            for (s, e, lw) in rays {
                var rayPath = Path()
                rayPath.move(to: s)
                rayPath.addLine(to: e)
                ctx.stroke(rayPath, with: .color(goldTint), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            }

            var bookPath = Path()
            bookPath.move(to: CGPoint(x: w * 0.12, y: h * 0.42))
            bookPath.addCurve(
                to: CGPoint(x: w * 0.50, y: h * 0.48),
                control1: CGPoint(x: w * 0.28, y: h * 0.37),
                control2: CGPoint(x: w * 0.41, y: h * 0.40)
            )
            bookPath.addCurve(
                to: CGPoint(x: w * 0.88, y: h * 0.42),
                control1: CGPoint(x: w * 0.59, y: h * 0.40),
                control2: CGPoint(x: w * 0.72, y: h * 0.37)
            )
            bookPath.addLine(to: CGPoint(x: w * 0.88, y: h * 0.84))
            bookPath.addCurve(
                to: CGPoint(x: w * 0.50, y: h * 0.90),
                control1: CGPoint(x: w * 0.72, y: h * 0.79),
                control2: CGPoint(x: w * 0.59, y: h * 0.82)
            )
            bookPath.addCurve(
                to: CGPoint(x: w * 0.12, y: h * 0.84),
                control1: CGPoint(x: w * 0.41, y: h * 0.82),
                control2: CGPoint(x: w * 0.28, y: h * 0.79)
            )
            bookPath.closeSubpath()
            ctx.stroke(bookPath, with: .color(primaryTint), style: StrokeStyle(lineWidth: w * 0.09, lineJoin: .round))

            var spine = Path()
            spine.move(to: CGPoint(x: w * 0.50, y: h * 0.48))
            spine.addLine(to: CGPoint(x: w * 0.50, y: h * 0.90))
            ctx.stroke(spine, with: .color(goldTint), style: StrokeStyle(lineWidth: w * 0.07, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

public struct FirstWordWordmark: View {
    public var subtitle: String?

    public init(subtitle: String? = nil) {
        self.subtitle = subtitle
    }

    public var body: some View {
        HStack(spacing: 9) {
            DawnBibleMark(size: 23)
            VStack(alignment: .leading, spacing: 1) {
                Text("FIRST WORD")
                    .font(FirstWordFont.sans(13.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(FirstWordColors.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(FirstWordFont.sans(12))
                        .foregroundStyle(FirstWordColors.textSecondary)
                }
            }
        }
    }
}

public struct HeroSanctuaryCard<Content: View>: View {
    @ViewBuilder public let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: [FirstWordColors.deepForestGreen, FirstWordColors.deepForestDark],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Canvas { ctx, sz in
                let cx = sz.width * 0.88
                let cy = sz.height * 0.16
                ctx.fill(
                    Circle().path(in: CGRect(x: cx - 105, y: cy - 105, width: 210, height: 210)),
                    with: .color(FirstWordColors.softGoldBright.opacity(0.08))
                )
                ctx.stroke(
                    Circle().path(in: CGRect(x: cx - 145, y: cy - 145, width: 290, height: 290)),
                    with: .color(FirstWordColors.softGoldBright.opacity(0.10)),
                    lineWidth: 1.5
                )
            }
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: FirstWordColors.deepForestDark.opacity(0.18), radius: 12, x: 0, y: 6)
    }
}

public struct CircularProgressRing<CenterContent: View>: View {
    public let progress: Double
    public var size: CGFloat = 64
    public var lineWidth: CGFloat = 6
    public var trackColor: Color = FirstWordColors.warmIvory.opacity(0.18)
    public var progressColor: Color = FirstWordColors.softGoldBright
    @ViewBuilder public let centerContent: CenterContent

    public init(
        progress: Double,
        size: CGFloat = 64,
        lineWidth: CGFloat = 6,
        trackColor: Color = FirstWordColors.warmIvory.opacity(0.18),
        progressColor: Color = FirstWordColors.softGoldBright,
        @ViewBuilder centerContent: () -> CenterContent
    ) {
        self.progress = min(max(progress, 0), 1)
        self.size = size
        self.lineWidth = lineWidth
        self.trackColor = trackColor
        self.progressColor = progressColor
        self.centerContent = centerContent()
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle()
                .trim(from: 0, to: progress)
                .stroke(progressColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.45), value: progress)
            centerContent
        }
        .frame(width: size, height: size)
    }
}

public struct StudyGuideCheckbox: View {
    public let isChecked: Bool
    public var accentColor: Color = FirstWordColors.completedGreen
    public let action: () -> Void

    public init(
        isChecked: Bool,
        accentColor: Color = FirstWordColors.completedGreen,
        action: @escaping () -> Void
    ) {
        self.isChecked = isChecked
        self.accentColor = accentColor
        self.action = action
    }

    public var body: some View {
        Button {
            let haptic = UIImpactFeedbackGenerator(style: .light)
            haptic.impactOccurred()
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isChecked ? accentColor : FirstWordColors.surface)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isChecked ? accentColor : FirstWordColors.outline,
                        lineWidth: 1.8
                    )
                if isChecked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 28, height: 28)
            .animation(.spring(response: 0.25, dampingFraction: 0.72), value: isChecked)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isChecked ? "Completed portion" : "Mark portion completed")
    }
}

public struct SectionBadge: View {
    public let section: ReadingSection

    public init(section: ReadingSection) {
        self.section = section
    }

    public var body: some View {
        let isNT = section == .nt
        Text(section.badge)
            .font(FirstWordFont.sans(10.5, weight: .bold))
            .tracking(0.8)
            .foregroundStyle(isNT ? FirstWordColors.ntFg : FirstWordColors.otFg)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isNT ? FirstWordColors.ntBg : FirstWordColors.otBg, in: Capsule())
    }
}

public struct ReadingStatusPill: View {
    public let status: ReadingStatus

    public init(status: ReadingStatus) {
        self.status = status
    }

    public var body: some View {
        let fg: Color
        let bg: Color
        switch status {
        case .completed:
            fg = FirstWordColors.completedGreen
            bg = FirstWordColors.completedGreen.opacity(0.14)
        case .inProgress:
            fg = FirstWordColors.inProgressGold
            bg = FirstWordColors.inProgressGold.opacity(0.15)
        case .notStarted:
            fg = FirstWordColors.textSecondary
            bg = FirstWordColors.outline.opacity(0.35)
        }
        return Text(status.label.uppercased())
            .font(FirstWordFont.sans(10, weight: .bold))
            .tracking(0.7)
            .foregroundStyle(fg)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(bg, in: Capsule())
    }
}

public struct EditorialCard<Content: View>: View {
    public var background: Color = FirstWordColors.surface
    public var borderColor: Color = FirstWordColors.outline
    @ViewBuilder public let content: Content

    public init(
        background: Color = FirstWordColors.surface,
        borderColor: Color = FirstWordColors.outline,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.borderColor = borderColor
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 1)
        )
    }
}
