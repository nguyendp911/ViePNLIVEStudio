import SwiftUI

extension Palette {
    static let gold = Color(red: 1.00, green: 0.78, blue: 0.42)
    static let electric = Color(red: 0.55, green: 0.57, blue: 1.00)
    static let blush = Color(red: 1.00, green: 0.49, blue: 0.56)
    static let softBorder = Color.white.opacity(0.075)
}

struct WallSurface<Content: View>: View {
    let content: Content
    let padding: CGFloat

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Palette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Palette.softBorder, lineWidth: 1)
                    )
            )
    }
}

struct WallSectionHeader: View {
    let title: String
    var description: String? = nil
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                if let description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(Palette.muted)
                }
            }
            Spacer(minLength: 6)
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.mint)
                    .frame(width: 37, height: 37)
                    .background(Palette.mint.opacity(0.11), in: Circle())
            }
        }
    }
}

struct WallMetric: View {
    let title: String
    let value: Int64
    let symbol: String
    let color: Color

    var body: some View {
        WallSurface(padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: symbol)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(color)
                        .frame(width: 28, height: 28)
                        .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 9))
                    Text(title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Palette.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Text(Money.format(value))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Capsule()
                    .fill(color.opacity(0.65))
                    .frame(width: 35, height: 3)
            }
        }
    }
}

struct WallPrimaryButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .frame(maxWidth: .infinity, minHeight: 49)
            .foregroundStyle(Palette.background)
            .background(
                LinearGradient(colors: [Palette.mint, Color(red: 0.35, green: 0.79, blue: 0.99)],
                               startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }
}

struct WallBackdrop: View {
    var body: some View {
        ZStack {
            Palette.background
            RadialGradient(colors: [Palette.electric.opacity(0.12), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 360)
            RadialGradient(colors: [Palette.mint.opacity(0.075), .clear],
                           center: .bottomLeading, startRadius: 0, endRadius: 390)
        }
        .ignoresSafeArea()
    }
}
