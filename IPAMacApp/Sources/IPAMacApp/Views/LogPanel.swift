import SwiftUI

@MainActor
struct LogPanel: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("运行日志").font(.caption.weight(.semibold))
                Spacer()
                Button("复制") { state.copyLogs() }.buttonStyle(.plain).font(.caption)
                Button("清空") { state.logs.removeAll() }.buttonStyle(.plain).font(.caption)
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
        }
        .padding(12)
        .frame(height: 150)
        .background(.thickMaterial)
    }
}
