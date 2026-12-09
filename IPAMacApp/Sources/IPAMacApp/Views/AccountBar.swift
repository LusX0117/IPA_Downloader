import SwiftUI

@MainActor
struct AccountBar: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 10) {
            if state.isCheckingAuth {
                ProgressView().controlSize(.small)
                Text("正在检查 Apple 账号登录状态…").foregroundStyle(.secondary)
            } else if let account = state.account {
                Image(systemName: "person.crop.circle.fill").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.displayName).font(.subheadline.weight(.semibold))
                    Text(account.email ?? "").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let storefront = account.storefront {
                    Text("商店：\(storefront)").font(.caption).foregroundStyle(.secondary)
                }
                Button("退出") { Task { await state.logout() } }
            } else {
                Image(systemName: "person.crop.circle.badge.exclamationmark").font(.title2)
                Text("未登录 Apple 账号").foregroundStyle(.secondary)
                Spacer()
                Button("登录") { state.showLogin = true }.buttonStyle(.borderedProminent)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial)
    }
}
