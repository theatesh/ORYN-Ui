import 'package:flutter/material.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const Home(),
    ));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool tapped = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ORYN',
                style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Text(tapped ? 'Çalışıyor!' : 'İlk deneme'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => setState(() => tapped = true),
              child: const Text('Başla'),
            ),
          ],
        ),
      ),
    );
  }
}
