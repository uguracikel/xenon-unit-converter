import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xenon_units_core/xenon_units_core.dart';

import '../app/app_controller.dart';
import '../app/l10n.dart';

/// Sürüm ve güncelleme altyapısı: GitHub Releases'teki en son sürümü denetler.
class UpdateService {
  static Future<void> check(BuildContext context, {bool silent = false}) async {
    final app = AppScope.read(context);
    final s = S(app.lang);
    final messenger = ScaffoldMessenger.of(context);
    final info = await fetchLatestRelease(kUpdateRepo);
    if (!context.mounted) return;
    if (info == null) {
      if (!silent) messenger.showSnackBar(SnackBar(content: Text(s.t('updateCheckFailed'))));
      return;
    }
    if (compareVersions(info.version, kAppFullVersion) <= 0) {
      if (!silent) messenger.showSnackBar(SnackBar(content: Text('${s.t('upToDate')} ($kAppVersion · ${s.t('build')} $kAppBuild)')));
      return;
    }
    final platform = Platform.isAndroid ? 'android' : (Platform.isWindows ? 'windows' : 'other');
    final asset = info.assetFor(platform);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${s.t('updateAvailable')}: ${info.version}'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Text(
              '${s.t('currentVersion')}: $kAppVersion (${s.t('build')} $kAppBuild)\n\n${info.notes.trim().isEmpty ? '' : info.notes.trim()}',
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('later'))),
          FilledButton.icon(
            icon: const Icon(Icons.download),
            label: Text(s.t('download')),
            onPressed: () {
              Navigator.pop(ctx);
              final url = asset?.url.isNotEmpty == true ? asset!.url : info.pageUrl;
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            },
          ),
        ],
      ),
    );
  }
}
