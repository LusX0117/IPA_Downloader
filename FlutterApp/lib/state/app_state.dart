import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account_info.dart';
import '../models/app_settings.dart';
import '../models/download_task.dart';
import '../models/ipa_file.dart';
import '../models/store_app.dart';
import '../models/version_option.dart';
import '../services/app_catalog.dart';
import '../services/formatting.dart';
import '../services/ipa_reader.dart';
import '../services/ipatool_client.dart';
import '../services/ipatool_locator.dart';
import '../services/platform_helper.dart';
import '../services/secure_store.dart';
import '../services/system_proxy.dart';

class AppState extends ChangeNotifier {
  static const _settingsKey = 'ipa.settings';
  static const _maxLogLines = 200;
  static const _maxVersionCount = 20;
  static const _maxConcurrentMetadataRequests = 4;

  final IpatoolLocator _locator;
  final SecureStore _secureStore;
  final SystemProxy _systemProxy;
  final AppCatalog _catalog;
  final IpaReader _ipaReader;
  final PlatformHelper _platform;

  AppState({
    IpatoolLocator? locator,
    SecureStore? secureStore,
    SystemProxy? systemProxy,
    AppCatalog? catalog,
    IpaReader? ipaReader,
    PlatformHelper? platform,
  })  : _locator = locator ?? const IpatoolLocator(),
        _secureStore = secureStore ?? const SecureStore(),
        _systemProxy = systemProxy ?? const SystemProxy(),
        _catalog = catalog ?? const AppCatalog(),
        _ipaReader = ipaReader ?? const IpaReader(),
        _platform = platform ?? const PlatformHelper(),
        settings = AppSettings(outputDirectory: '') {
    _sizeCache = <int, int>{};
  }

  AccountInfo? account;
  bool isCheckingAuth = true;
  bool showLogin = false;
  bool twoFactorRequired = false;

  String? _pendingEmail;
  String? _pendingPassword;
  String? _pendingPassphrase;
  bool _pendingRemember = false;

  String searchText = '';
  List<StoreApp> results = [];
  Set<int> selectedIds = <int>{};
  StoreApp? versionApp;
  List<VersionOption> versions = [];
  bool isLoadingVersions = false;

  List<DownloadTask> downloadTasks = [];
  String? activeTaskId;
  IpaFile? completedFile;

  bool isBusy = false;
  String busyTitle = '';
  List<String> logs = [];
  List<IpaFile> localFiles = [];
  AppSettings settings;
  String? errorMessage;
  String? enginePath;

  IpatoolClient? _client;
  ProcessHandle? _activeProcess;
  final Set<String> _cancelledTaskIds = <String>{};
  bool _queueRunning = false;
  Timer? _progressTimer;
  late Map<int, int> _sizeCache;

  String get missingEngineMessage =>
      '未找到下载引擎 ${IpatoolLocator.executableName}。请重新构建应用，或设置环境变量 IPATOOL_PATH 指向可执行文件。';

  DownloadTask? get activeTask {
    if (activeTaskId == null) return null;
    for (final task in downloadTasks) {
      if (task.id == activeTaskId) return task;
    }
    return null;
  }

  String get engineDescription {
    if (enginePath == null) return '未找到 ${IpatoolLocator.executableName}';
    return 'ipatool-cpp 1.3.7 · ${Platform.isWindows ? 'Windows x64' : 'Apple Silicon'}';
  }

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsKey);
      final loaded = raw == null ? null : AppSettings.deserialize(raw);
      settings = loaded ?? await _defaultSettings();
      if (settings.outputDirectory.isEmpty) {
        settings = settings.copyWith(
          outputDirectory: (await _defaultSettings()).outputDirectory,
        );
      }

      enginePath = await _locator.prepare();
      if (enginePath != null) {
        _client = IpatoolClient(executable: enginePath!);
      } else {
        errorMessage = missingEngineMessage;
      }

      await checkAuth();
      refreshLocalFiles(notify: false);
    } catch (error) {
      errorMessage = '初始化失败：$error';
      isCheckingAuth = false;
    }
    notifyListeners();
  }

  Future<AppSettings> _defaultSettings() async {
    Directory? directory;
    try {
      directory = await getDownloadsDirectory();
    } catch (_) {
      directory = null;
    }
    directory ??= await getApplicationSupportDirectory();
    return AppSettings(
      outputDirectory: '${directory.path}${Platform.pathSeparator}IPA Studio',
    );
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, settings.serialize());
  }

  void appendLog(String message) {
    logs.add('[${formatTime(DateTime.now())}] $message');
    if (logs.length > _maxLogLines) {
      logs.removeRange(0, logs.length - _maxLogLines);
    }
    notifyListeners();
  }

  Future<void> copyLogs() async {
    if (logs.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: logs.join('\n')));
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void setBusy(bool value, [String title = '']) {
    isBusy = value;
    busyTitle = title;
    notifyListeners();
  }

  // MARK: - 账号

  Future<void> checkAuth() async {
    isCheckingAuth = true;
    notifyListeners();
    final client = _client;
    if (client == null) {
      account = null;
      isCheckingAuth = false;
      errorMessage = missingEngineMessage;
      notifyListeners();
      return;
    }
    try {
      final result = await client.authInfo();
      final info = client.decodeMap(result, AccountInfo.fromJson);
      account = info != null && info.success ? info : null;
    } catch (error) {
      account = null;
      appendLog('检查登录状态失败：$error');
    }
    isCheckingAuth = false;
    notifyListeners();
  }

  /// 第一轮登录不传验证码；ipatool 报告需要双重认证时再弹窗询问。
  Future<void> login({
    required String email,
    required String password,
    required String passphrase,
    required bool remember,
  }) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      errorMessage = '请填写邮箱和密码。';
      notifyListeners();
      return;
    }
    _pendingEmail = normalizedEmail;
    _pendingPassword = password;
    _pendingPassphrase = passphrase;
    _pendingRemember = remember;
    await _performLogin(code: '');
  }

  Future<void> submitTwoFactor(String code) async {
    if (code.trim().isEmpty) {
      errorMessage = '请输入双重认证验证码。';
      notifyListeners();
      return;
    }
    await _performLogin(code: code.trim());
  }

  void cancelTwoFactor() {
    twoFactorRequired = false;
    errorMessage = null;
    _clearPendingCredentials();
    notifyListeners();
  }

  void _clearPendingCredentials() {
    _pendingEmail = null;
    _pendingPassword = null;
    _pendingPassphrase = null;
    _pendingRemember = false;
  }

  Future<void> _performLogin({required String code}) async {
    final client = _client;
    final email = _pendingEmail;
    final password = _pendingPassword;
    final passphrase = _pendingPassphrase ?? '';

    if (client == null) {
      errorMessage = missingEngineMessage;
      notifyListeners();
      return;
    }
    if (email == null || password == null) {
      errorMessage = '登录信息已失效，请重新登录。';
      twoFactorRequired = false;
      notifyListeners();
      return;
    }

    setBusy(true, code.isEmpty ? '正在登录 Apple 账号…' : '正在验证双重认证…');
    try {
      final result = await client.login(
        email: email,
        password: password,
        code: code,
        passphrase: passphrase,
      );
      if (result.exitCode == 0) {
        if (_pendingRemember && passphrase.isNotEmpty) {
          await _secureStore.save(passphrase);
        }
        appendLog('Apple 账号登录成功：$email');
        showLogin = false;
        twoFactorRequired = false;
        _clearPendingCredentials();
        await checkAuth();
      } else if (code.isEmpty && IpatoolClient.needsTwoFactor(result)) {
        twoFactorRequired = true;
        showLogin = false;
        errorMessage = null;
        appendLog('账号需要双重认证，请输入验证码。');
      } else {
        final detail = client.errorMessage(result);
        errorMessage = '登录失败：$detail';
        appendLog('登录失败：$detail');
      }
    } catch (error) {
      errorMessage = '登录失败：$error';
      appendLog('登录失败：$error');
    }
    setBusy(false);
  }

  Future<void> logout() async {
    final client = _client;
    if (client == null) {
      errorMessage = missingEngineMessage;
      notifyListeners();
      return;
    }
    try {
      final result = await client.logout();
      if (result.exitCode == 0) {
        await _secureStore.delete();
        appendLog('已退出 Apple 账号。');
        await checkAuth();
      } else {
        errorMessage = '退出失败：${client.errorMessage(result)}';
        notifyListeners();
      }
    } catch (error) {
      errorMessage = '退出失败：$error';
      notifyListeners();
    }
  }

  // MARK: - 搜索与版本

  Future<void> search() async {
    final term = searchText.trim();
    if (term.isEmpty) return;
    final client = _client;
    if (client == null) {
      errorMessage = missingEngineMessage;
      notifyListeners();
      return;
    }

    setBusy(true, '正在搜索 App Store…');
    final found = <StoreApp>[];
    try {
      final components = term
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final ids = components
          .map(StoreApp.extractAppId)
          .where((id) => id != null)
          .cast<int>()
          .toList();

      if (ids.isNotEmpty && ids.length == components.length) {
        for (final id in ids) {
          found.add(
            StoreApp(
              appId: id,
              name: 'App ID $id',
              bundleId: '',
              version: StoreApp.placeholderVersion,
            ),
          );
        }
        appendLog('识别到 ${found.length} 个 App ID，跳过搜索。');
      } else {
        final result = await client.search(term);
        final response = client.decodeMap(result, SearchResponse.fromJson);
        if (response != null) {
          found.addAll(response.apps);
          appendLog('搜索「$term」，找到 ${found.length} 个结果。');
        } else {
          final detail = client.errorMessage(result);
          appendLog('搜索失败：$detail');
          errorMessage = '搜索失败：$detail';
        }
      }
    } catch (error) {
      errorMessage = '搜索失败：$error';
      appendLog('搜索失败：$error');
    }

    found.addAll(await _catalog.search(term));
    final seen = <int>{};
    results = found.where((app) => seen.add(app.appId)).toList();
    selectedIds.clear();
    setBusy(false);
  }

  void toggleSelection(int appId, bool selected) {
    if (selected) {
      selectedIds.add(appId);
    } else {
      selectedIds.remove(appId);
    }
    notifyListeners();
  }

  void clearSelection() {
    selectedIds.clear();
    notifyListeners();
  }

  Future<void> loadVersions(StoreApp app) async {
    final client = _client;
    if (client == null) {
      errorMessage = missingEngineMessage;
      notifyListeners();
      return;
    }

    versionApp = app;
    isLoadingVersions = true;
    versions = [];
    notifyListeners();

    try {
      final result = await client.listVersions(app.appId);
      final list = client.decodeMap(result, VersionListResponse.fromJson);
      if (list == null) {
        errorMessage = '获取版本列表失败：${client.errorMessage(result)}';
      } else {
        final ids = list.externalVersionIdentifiers
            .take(_maxVersionCount)
            .toList();
        versions = await _loadVersionMetadata(
          appId: app.appId,
          identifiers: ids,
          client: client,
        );
        versions.sort((a, b) => b.releaseDate.compareTo(a.releaseDate));
        appendLog('已加载 ${versions.length} 个版本（${app.name}）。');
      }
    } catch (error) {
      errorMessage = '获取版本列表失败：$error';
    }

    isLoadingVersions = false;
    notifyListeners();
  }

  Future<List<VersionOption>> _loadVersionMetadata({
    required int appId,
    required List<String> identifiers,
    required IpatoolClient client,
  }) async {
    final collected = <VersionOption>[];
    for (var i = 0;
        i < identifiers.length;
        i += _maxConcurrentMetadataRequests) {
      final chunk = identifiers.skip(i).take(_maxConcurrentMetadataRequests);
      final batch = await Future.wait(chunk.map((identifier) async {
        try {
          final result = await client.versionMetadata(
            appId: appId,
            externalVersionId: identifier,
          );
          final version = client.decodeMap(result, VersionOption.fromJson);
          if (version != null && version.externalVersionId.isNotEmpty) {
            return version;
          }
        } catch (_) {
          // 单个版本读取失败时使用占位项。
        }
        return VersionOption.placeholder(identifier);
      }));
      collected.addAll(batch);
    }
    return collected;
  }

  // MARK: - 下载队列

  void startDownload({
    required StoreApp app,
    VersionOption? version,
  }) {
    downloadTasks.add(DownloadTask(app: app, version: version));
    appendLog('已加入下载任务：${app.name}');
    _processQueue();
  }

  void startDownloadSelected() {
    final apps = results.where((app) => selectedIds.contains(app.appId));
    if (apps.isEmpty) return;
    for (final app in apps) {
      downloadTasks.add(DownloadTask(app: app));
    }
    selectedIds.clear();
    appendLog('已加入 ${apps.length} 个下载任务。');
    _processQueue();
  }

  void cancelDownload([String? id]) {
    final target = id ?? activeTaskId;
    if (target == null) return;
    DownloadTask? task;
    for (final item in downloadTasks) {
      if (item.id == target) {
        task = item;
        break;
      }
    }
    if (task == null || !task.isActive) return;

    _cancelledTaskIds.add(target);
    if (activeTaskId == target) _activeProcess?.kill();
    task.status = DownloadStatus.cancelled;
    task.message = '已取消';
    task.finishedAt = DateTime.now();
    appendLog('已取消下载：${task.app.name}');
  }

  void _processQueue() {
    if (_queueRunning) return;
    _queueRunning = true;
    _runQueue();
  }

  Future<void> _runQueue() async {
    try {
      while (true) {
        DownloadTask? next;
        for (final task in downloadTasks) {
          if (task.status == DownloadStatus.queued) {
            next = task;
            break;
          }
        }
        if (next == null) break;
        await _runTask(next);
      }
    } finally {
      _queueRunning = false;
      notifyListeners();
    }
  }

  void _failTask(DownloadTask task, String message) {
    task.status = DownloadStatus.failed;
    task.message = message;
    task.finishedAt = DateTime.now();
    errorMessage = '下载失败：$message';
    appendLog('下载失败：$message');
  }

  Future<void> _runTask(DownloadTask task) async {
    final client = _client;
    if (client == null) {
      _failTask(task, missingEngineMessage);
      return;
    }

    activeTaskId = task.id;
    task.status = DownloadStatus.downloading;
    task.message = '准备中…';
    notifyListeners();

    try {
      final expected = await _expectedSize(task.app.appId);
      if (expected != null) task.totalBytes = expected;

      final directory = Directory(settings.outputDirectory);
      if (!directory.existsSync()) {
        await directory.create(recursive: true);
      }

      final safeName = sanitizeFileName(task.app.name);
      final versionLabel = sanitizeFileName(task.versionLabel);
      final temporaryName = '${safeName}_${versionLabel}.download.ipa';
      _removeTempFiles(directory, temporaryName);
      final temporaryPath =
          '${directory.path}${Platform.pathSeparator}$temporaryName';

      var lastBytes = 0;
      var lastTime = DateTime.now();
      _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        final size = _largestTempSize(directory, temporaryName);
        final now = DateTime.now();
        final elapsed = now.difference(lastTime).inMicroseconds / 1000000;
        if (elapsed >= 0.5) {
          final delta = size - lastBytes;
          task.bytesWritten = size;
          if (delta > 0) task.speed = delta / elapsed;
          lastBytes = size;
          lastTime = now;
          notifyListeners();
        }
      });

      appendLog('开始下载：${task.app.name}（ID ${task.app.appId}）');
      task.message = '正在连接 App Store…';
      notifyListeners();

      final result = await client.download(
        appId: task.app.appId,
        version: task.version,
        outputPath: temporaryPath,
        onStart: (process) => _activeProcess = process,
      );

      if (_cancelledTaskIds.remove(task.id) ||
          task.status == DownloadStatus.cancelled) {
        _removeTempFiles(directory, temporaryName);
        task.status = DownloadStatus.cancelled;
        task.message = '已取消';
        task.finishedAt = DateTime.now();
        appendLog('下载已取消：${task.app.name}');
        return;
      }

      final outputFile = File(temporaryPath);
      if (result.exitCode != 0 || !outputFile.existsSync()) {
        _removeTempFiles(directory, temporaryName);
        _failTask(task, client.errorMessage(result));
        return;
      }

      final finalPath = _finalizeDownload(
        directory: directory,
        temporaryPath: temporaryPath,
        task: task,
        safeName: safeName,
        versionLabel: versionLabel,
      );
      if (finalPath == null) return;

      final file = IpaFile(finalPath);
      task.status = DownloadStatus.completed;
      task.bytesWritten = file.byteSize;
      task.message = '已完成';
      task.outputPath = finalPath;
      task.finishedAt = DateTime.now();
      appendLog('已保存：${file.name}');
      refreshLocalFiles(notify: false);
      completedFile = file;
      notifyListeners();
    } catch (error) {
      _failTask(task, '$error');
    } finally {
      _progressTimer?.cancel();
      _progressTimer = null;
      _activeProcess = null;
      if (activeTaskId == task.id) activeTaskId = null;
      notifyListeners();
    }
  }

  Future<int?> _expectedSize(int appId) async {
    final cached = _sizeCache[appId];
    if (cached != null) return cached;
    try {
      final country = (account?.storefront ?? 'US').toLowerCase();
      final uri = Uri.parse(
        'https://itunes.apple.com/lookup?id=$appId&country=$country',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final results = decoded['results'];
      if (results is List && results.isNotEmpty) {
        final first = results.first as Map<String, dynamic>;
        final raw = first['fileSizeBytes'];
        final size = raw is int
            ? raw
            : raw is String
                ? int.tryParse(raw)
                : null;
        if (size != null) _sizeCache[appId] = size;
        return size;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  int _largestTempSize(Directory directory, String prefix) {
    var max = 0;
    try {
      for (final entity in directory.listSync()) {
        if (!entity.path.split(Platform.pathSeparator).last.startsWith(prefix)) {
          continue;
        }
        final size = entity.statSync().size;
        if (size > max) max = size;
      }
    } catch (_) {
      // 目录可能被外部程序清理。
    }
    return max;
  }

  void _removeTempFiles(Directory directory, String prefix) {
    try {
      for (final entity in directory.listSync()) {
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name.startsWith(prefix)) entity.delete(recursive: true);
      }
    } catch (_) {
      // 忽略清理失败。
    }
  }

  String? _finalizeDownload({
    required Directory directory,
    required String temporaryPath,
    required DownloadTask task,
    required String safeName,
    required String versionLabel,
  }) {
    final metadata = _ipaReader.read(temporaryPath);
    final minOs = metadata?.minOs ??
        task.version?.minimumOsVersion ??
        'NA';
    final platform = metadata?.platform ?? 'iOS';

    final parts = <String>[safeName];
    if (settings.includeAppId) parts.add('id${task.app.appId}');
    parts.add(versionLabel);
    if (settings.includeMinIos) {
      parts.add(platform);
      parts.add('$minOs+');
    }
    if (settings.includeAccount && account?.email != null) {
      parts.add(sanitizeFileName(account!.email!));
    }

    final fileName = '${parts.join('_').replaceAll(' ', '_')}.ipa';
    final finalPath =
        '${directory.path}${Platform.pathSeparator}$fileName';
    try {
      final output = File(finalPath);
      if (output.existsSync()) output.deleteSync();
      File(temporaryPath).renameSync(finalPath);
      return finalPath;
    } catch (error) {
      errorMessage = '保存 IPA 失败：$error';
      appendLog('保存 IPA 失败：$error');
      return null;
    }
  }

  void clearCompletedFile() {
    completedFile = null;
    notifyListeners();
  }

  // MARK: - 本地文件与设置

  void refreshLocalFiles({bool notify = true}) {
    final directory = Directory(settings.outputDirectory);
    if (!directory.existsSync()) {
      localFiles = [];
    } else {
      localFiles = directory
          .listSync()
          .whereType<File>()
          .where(
            (file) => file.path.toLowerCase().endsWith('.ipa'),
          )
          .map((file) => IpaFile(file.path))
          .toList()
        ..sort((a, b) => b.name.compareTo(a.name));
    }
    if (notify) notifyListeners();
  }

  /// Windows 无 AirDrop/系统分享面板，界面据此切换为本地文件操作。
  bool get supportsShareSheet => _platform.supportsShareSheet;

  Future<void> openDownloadsFolder() async {
    await _platform.openDirectory(settings.outputDirectory);
  }

  Future<void> revealInFileManager(IpaFile file) async {
    await _platform.revealFile(file.path);
  }

  Future<void> openFile(IpaFile file) async {
    try {
      await _platform.openFile(file.path);
      appendLog('已打开文件：${file.name}');
    } catch (error) {
      errorMessage = '打开文件失败：$error';
      notifyListeners();
    }
  }

  Future<void> copyPath(IpaFile file) async {
    try {
      await _platform.copyPath(file.path);
      appendLog('已复制路径：${file.path}');
    } catch (error) {
      errorMessage = '复制路径失败：$error';
      notifyListeners();
    }
  }

  Future<void> shareFile(IpaFile file) async {
    try {
      await _platform.shareFile(file.path);
      appendLog('已打开系统分享面板：${file.name}');
    } catch (error) {
      errorMessage = '分享失败：$error';
      notifyListeners();
    }
  }

  Future<void> deleteLocalFile(IpaFile file) async {
    try {
      File(file.path).deleteSync();
      appendLog('已删除 IPA：${file.name}');
      refreshLocalFiles(notify: false);
    } catch (error) {
      errorMessage = '删除失败：$error';
      appendLog('删除失败：${file.name} · $error');
    }
    notifyListeners();
  }

  Future<void> setOutputDirectory(String path) async {
    settings = settings.copyWith(outputDirectory: path);
    await _saveSettings();
    refreshLocalFiles(notify: false);
    notifyListeners();
  }

  Future<void> updateSettings({
    bool? includeAppId,
    bool? includeMinIos,
    bool? includeAccount,
  }) async {
    settings = settings.copyWith(
      includeAppId: includeAppId,
      includeMinIos: includeMinIos,
      includeAccount: includeAccount,
    );
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (settings.themeMode == mode) return;
    settings = settings.copyWith(themeMode: mode);
    await _saveSettings();
    notifyListeners();
  }

  Future<String?> currentProxy() => _systemProxy.url();
}
