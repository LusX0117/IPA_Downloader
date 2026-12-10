import SwiftUI

@MainActor
struct LogPanel: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "terminal")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.brandStart)
                Text("运行日志")
                    .font(.caption.weight(.semibold))
                if !state.logs.isEmpty {
                    StatusTag(text: "\(state.logs.count)", color: .secondary)
                }
                Spacer()
                Button {
                    state.copyLogs()
                } label: {
                    Label("复制", systemImage: "doc.on.doc")
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(AppTheme.brandStart)
                .disabled(state.logs.isEmpty)
                Button {
                    state.logs.removeAll()
                } label: {
                    Label("清空", systemImage: "trash")
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
                .disabled(state.logs.isEmpty)
            }

            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(state.logs.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                    .fill(AppTheme.canvas.opacity(0.6))
            )
        }
        .padding(13)
        .frame(height: 150)
        .appCard(radius: AppTheme.radiusSmall)
        .padding(.horizontal, AppTheme.padLarge)
        .padding(.bottom, 14)
        .background(AppTheme.canvas)
    }
}
