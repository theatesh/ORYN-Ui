import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const apps = [
  ['F-Droid', 'Açık kaynak uygulama mağazası', 'https://f-droid.org/F-Droid.apk'],
  ['VLC', 'Video oynatıcı', 'https://www.videolan.org/vlc/download-android.html'],
  ['Termux', 'Terminal', 'https://github.com/termux/termux-app/releases'],
];

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          brightness: Brightness.dark, colorSchemeSeed: Colors.deepOrange),
      home: const Home(),
    ));

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ORYN')),
      body: ListView(
        children: [
          for (final app in apps)
            ListTile(
              leading: CircleAvatar(child: Text(app[0][0])),
              title: Text(app[0]),
              subtitle: Text(app[1]),
              trailing: FilledButton(
                onPressed: () => launchUrl(Uri.parse(app[2]),
                    mode: LaunchMode.externalApplication),
                child: const Text('İndir'),
              ),
            ),
        ],
      ),
    );
  }
}
