import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateService {
  final BuildContext context;
  final String googleDriveFileId;

  UpdateService({required this.context, required this.googleDriveFileId});

  String get _googleDriveRawUrl =>
      "https://drive.google.com/uc?export=download&id=$googleDriveFileId";

  Future<void> checkForUpdate() async {
    try {
      print("[UpdateService] Sending request to $_googleDriveRawUrl");

      final response = await http.get(Uri.parse(_googleDriveRawUrl));
      print("[UpdateService] Response status: ${response.statusCode}");

      if (response.statusCode != 200) {
        print("[UpdateService] Request failed or file not found");
        return;
      }

      print("[UpdateService] Response body:\n${response.body}");

      // --- Parse plain text file ---
      Map<String, String> data = {};
      for (var line in response.body.split('\n')) {
        line = line.trim();
        if (line.isEmpty) continue;
        final parts = line.split(':');
        if (parts.length < 2) continue;
        data[parts[0].trim()] = parts.sublist(1).join(':').trim();
      }

      final latestVersion = data['latest_version']!;
      final apkUrl = data['apk_url']!;
      final changelog = data['changelog'] ?? '';
      final forceUpdate = (data['force_update']?.toLowerCase() ?? 'false') == 'true';

      final currentVersion = await _getCurrentVersion();
      print("[UpdateService] Current app version: $currentVersion");
      print("[UpdateService] Latest version: $latestVersion");

      if (_isUpdateAvailable(currentVersion, latestVersion)) {
        print("[UpdateService] Update available! Showing dialog...");
        _showUpdateDialog(apkUrl, changelog, forceUpdate);
      } else {
        print("[UpdateService] App is up to date.");
      }
    } catch (e) {
      print("[UpdateService] Update check failed: $e");
    }
  }

  Future<String> _getCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  bool _isUpdateAvailable(String current, String latest) {
    final c = current.split('.').map(int.parse).toList();
    final l = latest.split('.').map(int.parse).toList();
    for (int i = 0; i < l.length; i++) {
      if (c.length <= i) return true;
      if (l[i] > c[i]) return true;
      if (l[i] < c[i]) return false;
    }
    return false;
  }

  void _showUpdateDialog(String apkUrl, String changelog, bool forceUpdate) {
    showDialog(
      context: context,
      barrierDismissible: !forceUpdate,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        child: Container(
          padding: const EdgeInsets.all(20),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top icon
              Icon(Icons.system_update, size: 60, color: Colors.green),
              SizedBox(height: 16),

              // Title
              Text(
                'Update Available',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),

              // Version info
              Text(
                'A new version of the app is available!',
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),

              // Changelog (scrollable)
              if (changelog.isNotEmpty)
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Changelog:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(changelog),
                      ],
                    ),
                  ),
                ),

              SizedBox(height: 20),

              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!forceUpdate)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[700],
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text('Later'),
                    ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: () async {
                      final uri = Uri.parse(apkUrl);
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                    child: Text(
                      'Update',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

}
