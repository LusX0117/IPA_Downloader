import SwiftUI

/// 多账号管理面板：查看所有已保存账号、一键切换、删除、添加新账号。
@MainActor
struct AccountManagerView: View {
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDeleteID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ModalHeader(
                systemImage: "person.2.crop.square.stack",
                title: "Apple 账号",
                subtitle: "添加多个账号，一键切换不同区服下载应用",
                tint: AppTheme.brandStart
            )

            if state.accounts.isEmpty {
                emptyState
            } else {
                accountList
            }

            HStack {
                Text("账号凭据保存在独立目录，切换即可切换 App Store 区服。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer(minLength: 8)
                Button {
                    state.showLogin = true
                } label: {
                    Label("添加账号", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(AppTheme.brandStart)
            }

            HStack {
                Spacer()
                Button("完成") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(minWidth: 460, idealWidth: 520, minHeight: 260)
        .alert("删除账号", isPresented: Binding(
            get: { confirmDeleteID != nil },
            set: { if !$0 { confirmDeleteID = nil } }
        )) {
            Button("取消", role: .cancel) { confirmDeleteID = nil }
            Button("删除", role: .destructive) {
                if let id = confirmDeleteID {
                    Task { await state.deleteAccount(id: id) }
                }
                confirmDeleteID = nil
            }
        } message: {
            Text("删除后该账号的登录凭据将被移除，需要重新登录才能再次使用。")
        }
    }

    private var accountList: some View {
        VStack(spacing: 8) {
            ForEach(state.accounts) { profile in
                accountRow(profile)
            }
        }
    }

    private func accountRow(_ profile: AccountProfile) -> some View {
        let active = profile.id == state.activeAccountID
        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(active ? AnyShapeStyle(AppTheme.brandGradient) : AnyShapeStyle(AppTheme.surface))
                Text(String((profile.displayName).prefix(1)).uppercased())
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(active ? Color.white : Color.secondary)
            }
            .frame(width: 38, height: 38)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(active ? Color.clear : AppTheme.border, lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(profile.displayName)
                        .font(.subheadline.weight(.semibold))
                    if active {
                        StatusTag(text: "当前", systemImage: "checkmark.circle.fill", color: AppTheme.success)
                    }
                }
                Text(profile.email ?? profile.id)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            StatusTag(text: profile.regionLabel, systemImage: "globe", color: AppTheme.info)

            Button {
                Task { await state.switchAccount(id: profile.id) }
            } label: {
                Label("切换", systemImage: "arrow.left.arrow.right")
            }
            .controlSize(.small)
            .disabled(active)

            Button(role: .destructive) {
                confirmDeleteID = profile.id
            } label: {
                Image(systemName: "trash")
            }
            .controlSize(.small)
            .buttonStyle(.borderless)
            .help("删除账号")
        }
        .padding(12)
        .appCard(radius: AppTheme.radiusSmall)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 34))
                .foregroundStyle(.tertiary)
            Text("还没有添加账号")
                .font(.headline)
            Text("点击下方「添加账号」登录 Apple ID，登录后会自动识别账号所属区服。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .appCard(radius: AppTheme.radiusSmall)
    }
}
