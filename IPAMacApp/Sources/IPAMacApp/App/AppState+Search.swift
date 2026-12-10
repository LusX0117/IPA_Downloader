import Foundation

extension AppState {
    func search() async {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return }
        guard let client else {
            errorMessage = Self.missingEngineMessage
            return
        }

        isBusy = true
        busyTitle = "正在搜索 App Store…"
        defer { isBusy = false }

        var found: [StoreApp] = []
        let components = term.split(separator: ",")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let parsedIDs = components.compactMap { StoreApp.extractAppID(from: $0) }

        if !parsedIDs.isEmpty, parsedIDs.count == components.count {
            // 输入全部是 App ID 或链接时不必走搜索接口。
            found = parsedIDs.map {
                StoreApp(appID: $0, name: "App ID \($0)", bundleID: "", version: StoreApp.placeholderVersion)
            }
            appendLog("识别到 \(found.count) 个 App ID，跳过搜索。")
        } else {
            let result = try? await client.search(term, home: activeHome, passphrase: activePassphrase)
            if let response = result.flatMap({ client.decode(SearchResponse.self, from: $0) }) {
                found = response.apps
                appendLog("搜索「\(term)」，找到 \(found.count) 个结果。")
            } else {
                let detail = client.errorMessage(from: result)
                appendLog("搜索失败：\(detail)")
                errorMessage = "搜索失败：\(detail)"
            }
        }

        found += AppCatalog.search(term)
        var seen = Set<Int>()
        results = found.filter { seen.insert($0.appID).inserted }
        selectedIDs.removeAll()
    }

    func loadVersions(for app: StoreApp) async {
        guard let client else {
            errorMessage = Self.missingEngineMessage
            return
        }

        versionApps = app
        isLoadingVersions = true
        versions = []
        defer { isLoadingVersions = false }

        let result = try? await client.listVersions(appID: app.appID, home: activeHome, passphrase: activePassphrase)
        guard let list = result.flatMap({ client.decode(VersionListResponse.self, from: $0) }) else {
            errorMessage = "获取版本列表失败：\(client.errorMessage(from: result))"
            return
        }

        let identifiers = Array(list.externalVersionIdentifiers.prefix(Self.maxVersionCount))
        versions = await Self.loadVersionMetadata(
            identifiers: identifiers,
            appID: app.appID,
            client: client,
            home: activeHome,
            passphrase: activePassphrase
        )
        .sorted { $0.releaseDate > $1.releaseDate }
        appendLog("已加载 \(versions.count) 个版本（\(app.name)）。")
    }

    /// 并发读取版本元数据，限制并发数避免触发 Apple 侧限流。
    private static func loadVersionMetadata(identifiers: [String],
                                           appID: Int,
                                           client: IpatoolClient,
                                           home: URL?,
                                           passphrase: String?) async -> [VersionOption] {
        await withTaskGroup(of: VersionOption.self) { group in
            var iterator = identifiers.makeIterator()
            var inFlight = 0

            func enqueueNext() {
                guard let identifier = iterator.next() else { return }
                group.addTask {
                    let result = try? await client.versionMetadata(appID: appID, externalVersionID: identifier, home: home, passphrase: passphrase)
                    let decoded = result.flatMap { client.decode(VersionOption.self, from: $0) }
                    return decoded.flatMap { $0.externalVersionID.isEmpty ? nil : $0 }
                        ?? VersionOption.placeholder(externalVersionID: identifier)
                }
                inFlight += 1
            }

            for _ in 0..<min(maxConcurrentMetadataRequests, identifiers.count) { enqueueNext() }

            var collected: [VersionOption] = []
            while inFlight > 0 {
                collected.append(await group.next()!)
                inFlight -= 1
                enqueueNext()
            }
            return collected
        }
    }

    private static let maxVersionCount = 20
    private static let maxConcurrentMetadataRequests = 4
}
