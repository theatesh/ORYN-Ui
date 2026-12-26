import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const repos = {
  'Termux': 'termux/termux-app',
  'LocalSend': 'localsend/localsend',
  'Aegis': 'beemdevelopment/Aegis',
  'Organic Maps': 'organicmaps/organicmaps',
};

void openWeb(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

void startDownload(BuildContext context, String name, String url) {
  if (Platform.isAndroid && (url.endsWith('.apk') || repos.containsKey(name))) {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => DownloadDialog(name, url));
  } else {
    openWeb(url);
  }
}

class DownloadDialog extends StatefulWidget {
  final String name, url;
  const DownloadDialog(this.name, this.url, {super.key});
  @override
  State<DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<DownloadDialog> {
  final client = http.Client();
  double? progress;
  String status = 'Hazırlanıyor';
  String? path;

  @override
  void initState() {
    super.initState();
    run();
  }

  @override
  void dispose() {
    client.close();
    super.dispose();
  }

  void show(String text, double? value) {
    if (mounted) {
      setState(() {
        status = text;
        progress = value;
      });
    }
  }

  Future<void> run() async {
    try {
      var link = widget.url;
      String? hash;
      final repo = repos[widget.name];
      if (repo != null) {
        final r = await client.get(
            Uri.parse('https://api.github.com/repos/$repo/releases/latest'));
        final all = (jsonDecode(r.body)['assets'] as List)
            .where((a) => (a['name'] as String).endsWith('.apk'))
            .toList();
        final asset = all.firstWhere(
            (a) => (a['name'] as String).contains('arm64'),
            orElse: () => all.firstWhere(
                (a) => (a['name'] as String).contains('universal'),
                orElse: () => all.first));
        link = asset['browser_download_url'];
        hash = asset['digest'];
      }
      final res = await client.send(http.Request('GET', Uri.parse(link)));
      if (res.statusCode != 200) throw Exception();
      final total = res.contentLength;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${widget.name.replaceAll(' ', '_')}.apk');
      final sink = file.openWrite();
      var got = 0;
      try {
        await for (final chunk in res.stream) {
          sink.add(chunk);
          got += chunk.length;
          if (total != null) {
            show('%${got * 100 ~/ total}', got / total);
          }
        }
      } finally {
        await sink.close();
      }
      if (hash != null) {
        show('Kontrol ediliyor', null);
        final digest = await sha256.bind(file.openRead()).first;
        if ('sha256:$digest' != hash) {
          await file.delete();
          show('SHA-256 uyuşmadı, dosya silindi', 0);
          return;
        }
      }
      path = file.path;
      show(hash == null ? 'İndirildi (SHA-256 doğrulanmadı)' : 'İndirildi, SHA-256 doğru', 1);
    } catch (_) {
      show('İndirilemedi', 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(status),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: progress),
        ],
      ),
      actions: [
        TextButton(onPressed: () => openWeb(widget.url), child: const Text('Siteden aç')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Kapat')),
        if (path != null)
          FilledButton(onPressed: () => OpenFilex.open(path!), child: const Text('Kur')),
      ],
    );
  }
}
