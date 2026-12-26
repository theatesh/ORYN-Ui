import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// ad, açıklama, indirme linki, ikon için site
const apps = [
  ['F-Droid', 'Açık kaynak uygulama mağazası', 'https://f-droid.org/F-Droid.apk', 'f-droid.org'],
  ['VLC', 'Video oynatıcı', 'https://www.videolan.org/vlc/download-android.html', 'videolan.org'],
  ['Termux', 'Terminal', 'https://github.com/termux/termux-app/releases', 'termux.dev'],
  ['Firefox', 'Tarayıcı', 'https://www.mozilla.org/firefox/browsers/mobile/android/', 'mozilla.org'],
  ['Telegram', 'Mesajlaşma', 'https://telegram.org/android', 'telegram.org'],
  ['Signal', 'Güvenli mesajlaşma', 'https://signal.org/android/apk/', 'signal.org'],
  ['LocalSend', 'Wi-Fi ile dosya gönderme', 'https://localsend.org/download', 'localsend.org'],
  ['Organic Maps', 'İnternetsiz harita', 'https://organicmaps.app', 'organicmaps.app'],
  ['Lichess', 'Satranç', 'https://lichess.org/mobile', 'lichess.org'],
  ['Aegis', 'Doğrulama kodları', 'https://getaegis.app', 'getaegis.app'],
];

const colors = [
  Colors.deepOrange,
  Colors.blue,
  Colors.green,
  Colors.purple,
  Colors.pink,
  Colors.teal,
];

final mode = ValueNotifier(ThemeMode.system);
final colorIndex = ValueNotifier(0);
final compact = ValueNotifier(false);
final settings = Listenable.merge([mode, colorIndex, compact]);
late SharedPreferences prefs;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  mode.value = ThemeMode.values[prefs.getInt('mode') ?? 0];
  colorIndex.value = prefs.getInt('color') ?? 0;
  compact.value = prefs.getBool('compact') ?? false;
  runApp(const Oryn());
}

ThemeData theme(Brightness brightness) {
  final bg = brightness == Brightness.dark ? Colors.black : Colors.white;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors[colorIndex.value],
      brightness: brightness,
    ).copyWith(surface: bg),
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(backgroundColor: bg, scrolledUnderElevation: 0),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: bg),
  );
}

class Oryn extends StatelessWidget {
  const Oryn({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        themeMode: mode.value,
        home: Home(isCompact: compact.value),
      ),
    );
  }
}

class Home extends StatefulWidget {
  final bool isCompact;
  const Home({super.key, required this.isCompact});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String query = '';

  String simple(String s) =>
      s.replaceAll('İ', 'i').toLowerCase().replaceAll('ı', 'i');

  void openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(
        listenable: settings,
        builder: (context, child) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tema'),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Otomatik')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Beyaz')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Siyah')),
                  ],
                  selected: {mode.value},
                  onSelectionChanged: (value) {
                    mode.value = value.first;
                    prefs.setInt('mode', value.first.index);
                  },
                ),
                const SizedBox(height: 20),
                const Text('Renk'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  children: [
                    for (var i = 0; i < colors.length; i++)
                      GestureDetector(
                        onTap: () {
                          colorIndex.value = i;
                          prefs.setInt('color', i);
                        },
                        child: CircleAvatar(
                          backgroundColor: colors[i],
                          child: colorIndex.value == i
                              ? const Icon(Icons.check, color: Colors.white)
                              : null,
                        ),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sık liste'),
                  value: compact.value,
                  onChanged: (value) {
                    compact.value = value;
                    prefs.setBool('compact', value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = apps
        .where((app) => simple('${app[0]} ${app[1]}').contains(simple(query)))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ORYN'),
        actions: [
          IconButton(icon: const Icon(Icons.settings), onPressed: openSettings),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => query = value),
              decoration: InputDecoration(
                hintText: 'Uygulama ara',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Bulunamadı'))
                : ListView(
                    children: [
                      for (final app in list)
                        ListTile(
                          dense: widget.isCompact,
                          leading: Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Image.network(
                              'https://www.google.com/s2/favicons?domain=${app[3]}&sz=128',
                              errorBuilder: (context, error, stack) => Center(
                                child: Text(app[0][0],
                                    style: const TextStyle(color: Colors.black)),
                              ),
                            ),
                          ),
                          title: Text(app[0]),
                          subtitle: widget.isCompact ? null : Text(app[1]),
                          trailing: FilledButton(
                            onPressed: () => launchUrl(Uri.parse(app[2]),
                                mode: LaunchMode.externalApplication),
                            child: const Text('İndir'),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
