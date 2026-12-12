import 'dart:convert';
import 'dart:io';

/// Sürüm karşılaştırma ("v1.0.12" < "1.0.15"). Derleme numarası da karşılaştırılır:
/// "1.0.0+5", "1.0.0-build5" ve "v1.0.0-b5" biçimleri → [1,0,0,5]. a<b → negatif.
int compareVersions(String a, String b) {
  List<int> parts(String v) {
    var s = v.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    var build = 0;
    final m = RegExp(r'(?:\+|-build|-b)(\d+)$').firstMatch(s);
    if (m != null) {
      build = int.parse(m.group(1)!);
      s = s.substring(0, m.start);
    }
    s = s.split('+').first.split('-').first;
    final nums = [for (final p in s.split('.')) int.tryParse(p) ?? 0];
    while (nums.length < 3) {
      nums.add(0);
    }
    return [...nums.take(3), build];
  }

  final x = parts(a);
  final y = parts(b);
  final n = x.length > y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final p = i < x.length ? x[i] : 0;
    final q = i < y.length ? y[i] : 0;
    if (p != q) return p.compareTo(q);
  }
  return 0;
}

class ReleaseAsset {
  final String name;
  final String url;
  final int size;
  const ReleaseAsset(this.name, this.url, this.size);
}

class ReleaseInfo {
  final String version;
  final String pageUrl;
  final String notes;
  final List<ReleaseAsset> assets;
  const ReleaseInfo(this.version, this.pageUrl, this.notes, this.assets);

  /// Platforma uygun indirme dosyası (Android: arm64 APK, Windows: kurulum .exe).
  ReleaseAsset? assetFor(String platform) {
    bool m(ReleaseAsset a, String s) => a.name.toLowerCase().contains(s);
    if (platform == 'android') {
      for (final a in assets) {
        if (m(a, 'arm64') && m(a, '.apk')) return a;
      }
      for (final a in assets) {
        if (m(a, '.apk')) return a;
      }
    } else if (platform == 'windows') {
      for (final a in assets) {
        if (m(a, 'kurulum') && m(a, '.exe')) return a;
      }
      for (final a in assets) {
        if (m(a, '.exe') || m(a, '.msix')) return a;
      }
    }
    return null;
  }
}

ReleaseInfo parseGithubRelease(Map<String, dynamic> j) {
  final assets = <ReleaseAsset>[
    for (final a in (j['assets'] as List? ?? const []))
      ReleaseAsset(
        (a['name'] ?? '') as String,
        (a['browser_download_url'] ?? '') as String,
        (a['size'] ?? 0) as int,
      ),
  ];
  return ReleaseInfo(
    ((j['tag_name'] ?? '') as String).replaceFirst(RegExp('^[vV]'), ''),
    (j['html_url'] ?? '') as String,
    (j['body'] ?? '') as String,
    assets,
  );
}

/// GitHub Releases üzerinden en son sürümü sorgular. Ağ yoksa `null` döner.
///
/// [repo] "kullanici/depo" biçimindedir. Özel (private) depoların sürümleri kimlik
/// doğrulaması olmadan okunamaz; güncelleme için herkese açık bir sürüm deposu kullanın.
Future<ReleaseInfo?> fetchLatestRelease(String repo, {Duration timeout = const Duration(seconds: 8)}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.getUrl(Uri.parse('https://api.github.com/repos/$repo/releases/latest')).timeout(timeout);
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    req.headers.set(HttpHeaders.userAgentHeader, 'XenonUnitConverter');
    final res = await req.close().timeout(timeout);
    if (res.statusCode != 200) {
      await res.drain<void>();
      return null;
    }
    final body = await res.transform(utf8.decoder).join().timeout(timeout);
    return parseGithubRelease(jsonDecode(body) as Map<String, dynamic>);
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}
