import SwiftUI

// MARK: - 设计令牌
/// 一套克制的原生设计语言：靛蓝品牌渐变、柔和卡片、清晰层级。
/// 与 Flutter 端共用同一套视觉规则，但使用 macOS 原生材质与字体。
enum AppTheme {
    // 品牌渐变：靛蓝 → 蓝紫，深浅色模式下都保持辨识度
    static let brandStart = Color(red: 0.36, green: 0.42, blue: 0.96)
    static let brandEnd = Color(red: 0.56, green: 0.36, blue: 0.92)

    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [brandStart, brandEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // 画布与表面
    static let canvas = Color(nsColor: .windowBackgroundColor)
    static let surface = Color(nsColor: .controlBackgroundColor)
    static let raised = Color(nsColor: .controlBackgroundColor)
    static let border = Color(nsColor: .separatorColor).opacity(0.5)
    static let hairline = Color(nsColor: .separatorColor).opacity(0.3)

    // 语义色
    static let success = Color.green
    static let warning = Color.orange
    static let danger = Color.red
    static let info = Color.blue

    // 圆角
    static let radius: CGFloat = 16
    static let radiusSmall: CGFloat = 10
    static let radiusTiny: CGFloat = 7

    // 间距
    static let pad: CGFloat = 16
    static let padLarge: CGFloat = 22

    // 应用图标占位渐变（按 appID 取模，保证同一应用颜色稳定）
    static let tileGradients: [[Color]] = [
        [Color(red: 0.33, green: 0.55, blue: 0.98), Color(red: 0.29, green: 0.38, blue: 0.90)],
        [Color(red: 0.93, green: 0.42, blue: 0.52), Color(red: 0.82, green: 0.28, blue: 0.60)],
        [Color(red: 0.30, green: 0.75, blue: 0.65), Color(red: 0.16, green: 0.58, blue: 0.62)],
        [Color(red: 0.98, green: 0.66, blue: 0.30), Color(red: 0.94, green: 0.45, blue: 0.32)],
        [Color(red: 0.55, green: 0.45, blue: 0.95), Color(red: 0.36, green: 0.30, blue: 0.82)],
        [Color(red: 0.36, green: 0.72, blue: 0.92), Color(red: 0.24, green: 0.48, blue: 0.84)],
    ]

    static func tileGradient(for seed: Int) -> LinearGradient {
        let colors = tileGradients[abs(seed) % tileGradients.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - 卡片修饰
extension View {
    /// 统一卡片：柔和背景 + 细描边 + 极轻阴影，营造层次但不厚重。
    func appCard(radius: CGFloat = AppTheme.radius, elevated: Bool = false) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(AppTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                .shadow(
                    color: Color.black.opacity(elevated ? 0.10 : 0.04),
                    radius: elevated ? 14 : 5,
                    y: elevated ? 5 : 1
                )
        )
    }
}

// MARK: - 品牌标识
@MainActor
struct BrandMark: View {
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(AppTheme.brandGradient)
            Image(systemName: "arrow.down.to.line")
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: AppTheme.brandStart.opacity(0.28), radius: 9, y: 4)
    }
}

// MARK: - 应用图标占位
/// 搜索结果没有真实图标，用首字母 + 稳定渐变色生成占位，提升列表辨识度。
@MainActor
struct AppIconTile: View {
    let name: String
    let seed: Int
    var size: CGFloat = 44

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "?" : String(trimmed.prefix(1)).uppercased()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(AppTheme.tileGradient(for: seed))
            Text(initial)
                .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
    }
}

// MARK: - 页面标题
@MainActor
struct PageHeading: View {
    let title: String
    let subtitle: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.brandStart)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(AppTheme.brandStart.opacity(0.10))
                    )
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - 分区标题（卡片内）
@MainActor
struct SectionHeader: View {
    let title: String
    var systemImage: String? = nil
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 7) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.brandStart)
            }
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer(minLength: 6)
            if let trailing {
                Text(trailing)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
    }
}

// MARK: - 状态标签
@MainActor
struct StatusTag: View {
    let text: String
    var systemImage: String? = nil
    var color: Color? = nil

    private var tint: Color { color ?? AppTheme.brandStart }

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
                .lineLimit(1)
        }
        .font(.system(size: 10.5, weight: .semibold))
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(tint.opacity(0.11))
                .overlay(
                    Capsule()
                        .stroke(tint.opacity(0.16), lineWidth: 1)
                )
        )
    }
}

// MARK: - 空状态
@MainActor
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.brandStart.opacity(0.08))
                Image(systemName: systemImage)
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(AppTheme.brandGradient)
            }
            .frame(width: 76, height: 76)
            VStack(spacing: 5) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 360)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

// MARK: - 弹窗统一头部
@MainActor
struct ModalHeader: View {
    let systemImage: String
    let title: String
    let subtitle: String
    var tint: Color? = nil

    private var resolvedTint: Color { tint ?? AppTheme.brandStart }

    var body: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(resolvedTint.opacity(0.12))
                Image(systemName: systemImage)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(resolvedTint)
            }
            .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
