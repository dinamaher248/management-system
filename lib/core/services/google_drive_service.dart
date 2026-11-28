import 'dart:convert';
import 'dart:io';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class GoogleDriveService {
  static const _clientId =
      'YOUR_CLIENT_ID';
  static const _clientSecret = 'YOUR_CLIENT_SECRET';
  static const _scopes = [
    drive.DriveApi.driveFileScope,
    'https://www.googleapis.com/auth/userinfo.email',
  ];

  AuthClient? _cachedClient;
  String? _connectedEmail;

  String? get connectedEmail => _connectedEmail;
  bool get isConnected => _cachedClient != null;

  Future<File> _tokenFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/.drive_token.json');
  }

  Future<void> _saveToken(AccessCredentials creds) async {
    final f = await _tokenFile();
    final data = {
      'accessToken': creds.accessToken.data,
      'accessTokenExpiry': creds.accessToken.expiry.toIso8601String(),
      'refreshToken': creds.refreshToken,
      'scopes': creds.scopes,
      'idToken': creds.idToken,
    };
    await f.writeAsString(jsonEncode(data));
  }

  Future<AccessCredentials?> _loadToken() async {
    try {
      final f = await _tokenFile();
      if (!await f.exists()) return null;
      final data = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return AccessCredentials(
        AccessToken(
          'Bearer',
          data['accessToken'] as String,
          DateTime.parse(data['accessTokenExpiry'] as String),
        ),
        data['refreshToken'] as String?,
        (data['scopes'] as List).cast<String>(),
        idToken: data['idToken'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteToken() async {
    try {
      final f = await _tokenFile();
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<AuthClient> _getClient() async {
    if (_cachedClient != null) return _cachedClient!;

    final id = ClientId(_clientId, _clientSecret);

    final saved = await _loadToken();
    if (saved != null) {
      try {
        final httpClient = Client();
        final refreshed = await refreshCredentials(id, saved, httpClient);
        final client = autoRefreshingClient(id, refreshed, httpClient);
        _cachedClient = client;
        await _saveToken(refreshed);
        await _fetchEmail(client);
        return client;
      } catch (_) {
        await _deleteToken();
      }
    }

    final client = await clientViaUserConsent(id, _scopes, _openBrowser);
    _cachedClient = client;
    await _saveToken(client.credentials);
    await _fetchEmail(client);
    return client;
  }

  Future<bool> tryRestoreSession() async {
    if (_cachedClient != null) return true;
    final saved = await _loadToken();
    if (saved == null) return false;
    try {
      final id = ClientId(_clientId, _clientSecret);
      final httpClient = Client();
      final refreshed = await refreshCredentials(id, saved, httpClient);
      final client = autoRefreshingClient(id, refreshed, httpClient);
      _cachedClient = client;
      await _saveToken(refreshed);
      await _fetchEmail(client);
      return true;
    } catch (_) {
      await _deleteToken();
      return false;
    }
  }

  Future<void> _fetchEmail(AuthClient client) async {
    try {
      final resp = await client.get(
        Uri.parse('https://www.googleapis.com/oauth2/v1/userinfo?alt=json'),
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        _connectedEmail = data['email'] as String?;
      }
    } catch (_) {}
  }

  void _openBrowser(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<String> connect() async {
    _cachedClient = null;
    final client = await _getClient();
    _cachedClient = client;
    return _connectedEmail ?? 'متصل';
  }

  Future<void> disconnect() async {
    _cachedClient?.close();
    _cachedClient = null;
    _connectedEmail = null;
    await _deleteToken();
  }

  Future<String> uploadFile({
    required File file,
    String? folderId,
    String? folderName,
  }) async {
    final client = await _getClient();
    final api = drive.DriveApi(client);

    String? targetFolderId = folderId;
    if (targetFolderId == null && folderName != null) {
      targetFolderId = await _findOrCreateFolder(api, folderName);
    }

    final media = drive.Media(file.openRead(), await file.length());
    final driveFile = drive.File();
    driveFile.name = file.uri.pathSegments.last;
    driveFile.mimeType = 'application/octet-stream';
    if (targetFolderId != null) driveFile.parents = [targetFolderId];

    final created = await api.files.create(driveFile, uploadMedia: media);
    return created.id ?? '';
  }

  // ── إنشاء أو إيجاد مجلد على Drive ──────────────────────────
  Future<String?> _findOrCreateFolder(drive.DriveApi api, String name) async {
    final existing = await api.files.list(
      q: "name='$name' and mimeType='application/vnd.google-apps.folder' and trashed=false",
      spaces: 'drive',
    );
    if (existing.files != null && existing.files!.isNotEmpty) {
      return existing.files!.first.id;
    }
    final folder = drive.File();
    folder.name = name;
    folder.mimeType = 'application/vnd.google-apps.folder';
    final created = await api.files.create(folder);
    return created.id;
  }

  // ── البحث عن ملف بالاسم داخل مجلد معيّن ────────────────────
  Future<drive.File?> _findFileByName(
    drive.DriveApi api,
    String name,
    String? folderId,
  ) async {
    String query = "name='$name' and trashed=false";
    if (folderId != null) query += " and '$folderId' in parents";
    final result = await api.files.list(
      q: query,
      spaces: 'drive',
      $fields: 'files(id,name,createdTime)',
    );
    if (result.files != null && result.files!.isNotEmpty) {
      return result.files!.first;
    }
    return null;
  }

  /// رفع نسخة احتياطية بنفس الاسم الثابت دايماً — بيستبدل القديمة
  /// بدل ما يعمل نسخة جديدة كل مرة (يوفّر مساحة Drive)
  Future<String> uploadOrReplaceFile({
    required File file,
    required String fixedFileName,
    String? folderName,
  }) async {
    final client = await _getClient();
    final api = drive.DriveApi(client);

    String? targetFolderId;
    if (folderName != null) {
      targetFolderId = await _findOrCreateFolder(api, folderName);
    }

    final existing = await _findFileByName(api, fixedFileName, targetFolderId);

    final media = drive.Media(file.openRead(), await file.length());

    if (existing != null && existing.id != null) {
      // استبدال محتوى الملف الموجود (نفس الـ file id، نفس المساحة)
      final updateFile = drive.File();
      final updated = await api.files.update(
        updateFile,
        existing.id!,
        uploadMedia: media,
      );
      return updated.id ?? existing.id!;
    } else {
      final driveFile = drive.File();
      driveFile.name = fixedFileName;
      driveFile.mimeType = 'application/octet-stream';
      if (targetFolderId != null) driveFile.parents = [targetFolderId];
      final created = await api.files.create(driveFile, uploadMedia: media);
      return created.id ?? '';
    }
  }

  // ── قائمة النسخ على Drive ────────────────────────────────────
  Future<List<drive.File>> listDriveBackups({String? folderId}) async {
    final client = await _getClient();
    final api = drive.DriveApi(client);
    String query = "name contains 'backup' and trashed=false";
    if (folderId != null) query += " and '$folderId' in parents";
    final result = await api.files.list(
      q: query,
      orderBy: 'createdTime desc',
      pageSize: 20,
      $fields: 'files(id,name,size,createdTime)',
    );
    return result.files ?? [];
  }

  // ── تنزيل نسخة من Drive ──────────────────────────────────────
  Future<File> downloadFile({
    required String fileId,
    required String destinationPath,
  }) async {
    final client = await _getClient();
    final api = drive.DriveApi(client);
    final media =
        await api.files.get(
              fileId,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;
    final out = File(destinationPath);
    final sink = out.openWrite();
    await media.stream.pipe(sink);
    await sink.flush();
    await sink.close();
    return out;
  }

  String get clientId => _clientId;
}
