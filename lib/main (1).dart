import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'download.dart';

class App {
  final String name, desc, category, developer, url, site;
  const App(this.name, this.desc, this.category, this.developer, this.url, this.site);
}

var apps = <App>[
  const App('F-Droid', 'Açık kaynak uygulama mağazası', 'Mağazalar', 'F-Droid', 'https://f-droid.org/F-Droid.apk', 'f-droid.org'),
  const App('VLC', 'Video oynatıcı', 'Medya', 'VideoLAN', 'https://www.videolan.org/vlc/download-android.html', 'videolan.org'),
  const App('Termux', 'Terminal', 'Araçlar', 'Termux', 'https://github.com/termux/termux-app/releases', 'termux.dev'),
  const App('Firefox', 'Tarayıcı', 'İnternet', 'Mozilla', 'https://www.mozilla.org/firefox/browsers/mobile/android/', 'mozilla.org'),
  const App('Telegram', 'Mesajlaşma', 'Mesajlaşma', 'Telegram', 'https://telegram.org/android', 'telegram.org'),
  const App('Signal', 'Güvenli mesajlaşma', 'Mesajlaşma', 'Signal Foundation', 'https://signal.org/android/apk/', 'signal.org'),
  const App('LocalSend', 'Wi-Fi ile dosya gönderme', 'Araçlar', 'LocalSend', 'https://localsend.org/download', 'localsend.org'),
  const App('Organic Maps', 'İnternetsiz harita', 'Haritalar', 'Organic Maps', 'https://organicmaps.app', 'organicmaps.app'),
  const App('Lichess', 'Satranç', 'Oyunlar', 'lichess.org', 'https://lichess.org/mobile', 'lichess.org'),
  const App('Aegis', 'Doğrulama kodları', 'Güvenlik', 'Beem Development', 'https://getaegis.app', 'getaegis.app'),
];

const colors = [Color(0xFFFF9E7A), Colors.blue, Colors.green, Colors.purple, Colors.pink, Colors.teal];

final mode = ValueNotifier(ThemeMode.system);
final colorIndex = ValueNotifier(0);
final favorites = ValueNotifier(<String>{});
late SharedPreferences prefs;

const catalogUrl = 'https://raw.githubusercontent.com/theatesh/ORYN-Ui/main/apps.json';
final catalog = ValueNotifier(0);

void applyCatalog(String text) {
  apps = [
    for (final r in jsonDecode(text) as List)
      App(r[0], r[1], r[2], r[3], r[4], r[5]),
  ];
  catalog.value++;
}

Future<void> loadCatalog() async {
  try {
    final res = await http.get(Uri.parse(catalogUrl));
    if (res.statusCode != 200) return;
    final text = utf8.decode(res.bodyBytes);
    applyCatalog(text);
    await prefs.setString('catalog', text);
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  mode.value = ThemeMode.values[prefs.getInt('mode') ?? 0];
  colorIndex.value = prefs.getInt('color') ?? 0;
  favorites.value = (prefs.getStringList('favorites') ?? []).toSet();
  try {
    final saved = prefs.getString('catalog');
    if (saved != null) applyCatalog(saved);
  } catch (_) {}
  loadCatalog();
  runApp(const Oryn());
}

void toggleFavorite(String name) {
  final next = {...favorites.value};
  if (!next.remove(name)) next.add(name);
  favorites.value = next;
  prefs.setStringList('favorites', next.toList());
}

ThemeData theme(Brightness brightness) {
  final bg = brightness == Brightness.dark ? Colors.black : Colors.white;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: colors[colorIndex.value], brightness: brightness)
        .copyWith(surface: bg),
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(backgroundColor: bg, scrolledUnderElevation: 0),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: bg),
  );
}

class Oryn extends StatelessWidget {
  const Oryn({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([mode, colorIndex]),
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        themeMode: mode.value,
        themeAnimationDuration: const Duration(milliseconds: 400),
        home: const Home(),
      ),
    );
  }
}

class Logo extends StatelessWidget {
  final App app;
  final double size;
  const Logo(this.app, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Image.network(
        'https://www.google.com/s2/favicons?domain=${app.site}&sz=128',
        errorBuilder: (context, error, stack) =>
            Center(child: Text(app.name[0], style: const TextStyle(color: Colors.black))),
      ),
    );
  }
}

Widget slideIn(int i, Widget child) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 250 + i * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 30 * (1 - t)), child: c),
      ),
      child: child,
    );

Widget tile(BuildContext context, App app) => ListTile(
      leading: Hero(tag: app.name, child: Logo(app)),
      title: Text(app.name),
      subtitle: Text(app.desc),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Detail(app))),
    );

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  String query = '';
  String category = 'Tümü';

  String simple(String s) => s.replaceAll('İ', 'i').toLowerCase().replaceAll('ı', 'i');

  Widget homeTab() {
    final categories = ['Tümü', ...{for (final a in apps) a.category}];
    final list = apps
        .where((a) =>
            (category == 'Tümü' || a.category == category) &&
            simple('${a.name} ${a.desc}').contains(simple(query)))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextFormField(
            initialValue: query,
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: 'Uygulama ara',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final c in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: category == c,
                    onSelected: (_) => setState(() => category = c),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('Sonuç bulunamadı'))
              : ListView(children: [for (final (i, a) in list.indexed) KeyedSubtree(key: ValueKey(a.name), child: slideIn(i, tile(context, a)))]),
        ),
      ],
    );
  }

  Widget favoritesTab() => ValueListenableBuilder(
        valueListenable: favorites,
        builder: (context, favs, child) {
          final list = apps.where((a) => favs.contains(a.name)).toList();
          return list.isEmpty
              ? const Center(child: Text('Henüz favori yok'))
              : ListView(children: [for (final (i, a) in list.indexed) KeyedSubtree(key: ValueKey(a.name), child: slideIn(i, tile(context, a)))]);
        },
      );

  Widget settingsTab() => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Tema'),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Otomatik')),
              ButtonSegment(value: ThemeMode.light, label: Text('Beyaz')),
              ButtonSegment(value: ThemeMode.dark, label: Text('AMOLED')),
            ],
            selected: {mode.value},
            onSelectionChanged: (v) {
              setState(() => mode.value = v.first);
              prefs.setInt('mode', v.first.index);
            },
          ),
          const SizedBox(height: 24),
          const Text('Renk'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              for (var i = 0; i < colors.length; i++)
                GestureDetector(
                  onTap: () {
                    setState(() => colorIndex.value = i);
                    prefs.setInt('color', i);
                  },
                  child: CircleAvatar(
                    backgroundColor: colors[i],
                    child: colorIndex.value == i ? const Icon(Icons.check, color: Colors.white) : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('ORYN 2.0'),
            subtitle: Text('Reklamsız, açık kaynaklı mağaza'),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ORYN')),
      body: ValueListenableBuilder(
        valueListenable: catalog,
        builder: (context, value, child) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(key: ValueKey(tab), child: [homeTab, favoritesTab, settingsTab][tab]()),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Favoriler'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Ayarlar'),
        ],
      ),
    );
  }
}

class Detail extends StatelessWidget {
  final App app;
  const Detail(this.app, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          ValueListenableBuilder(
            valueListenable: favorites,
            builder: (context, favs, child) => IconButton(
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Icon(
                  favs.contains(app.name) ? Icons.favorite : Icons.favorite_border,
                  key: ValueKey(favs.contains(app.name)),
                ),
              ),
              onPressed: () => toggleFavorite(app.name),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: Hero(tag: app.name, child: Logo(app, size: 96))),
          const SizedBox(height: 16),
          Text(app.name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
          Text(app.desc, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => startDownload(context, app.name, app.url),
            icon: const Icon(Icons.download),
            label: const Text('İndir'),
          ),
          const SizedBox(height: 16),
          ListTile(title: const Text('Geliştirici'), subtitle: Text(app.developer)),
          ListTile(title: const Text('Kategori'), subtitle: Text(app.category)),
          ListTile(
            title: const Text('Resmî site'),
            subtitle: Text(app.site),
            onTap: () => openWeb('https://${app.site}'),
          ),
          ListTile(
            title: const Text('İndirme bağlantısını kopyala'),
            trailing: const Icon(Icons.copy),
            onTap: () {
              Clipboard.setData(ClipboardData(text: app.url));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kopyalandı')));
            },
          ),
        ],
      ),
    );
  }
}
