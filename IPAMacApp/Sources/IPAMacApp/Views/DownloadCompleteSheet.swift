import SwiftUI

@MainActor
struct DownloadCompleteSheet: View {
    let file: IPAFile
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 54))
                .foregroundStyle(.green)

            Text("下载完成").font(.title2.weight(.semibold))

            VStack(spacing: 4) {
                Text(file.name)
                    .font(.subheadline.weight(.medium))
                    .textSelection(.enabled)
                Text("版本 \(file.versionText) · 最低 iOS \(file.minIOSText) · \(file.sizeText)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            Divider()

            HStack(spacing: 12) {
                Button {
                    state.shareViaAirDrop(file)
                } label: {
                    Label("AirDrop", systemImage: "airplayvideo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    state.shareViaSystemPicker(file)
                } label: {
                    Label("分享", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            HStack(spacing: 12) {
                Button { state.revealInFinder(file) } label: {
                    Label("在 Finder 显示", systemImage: "folder")
                }
                Button("完成") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 440)
    }
}
