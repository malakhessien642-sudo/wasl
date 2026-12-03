import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'theme.dart';
import 'quick.dart';
import 'guide.dart';
import 'donate.dart';

/// Local favorites (stored on the phone only, nothing uploaded).
class Favs extends ChangeNotifier {
  static final Favs i = Favs._();
  Favs._();
  final Set<String> _s = {};
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final p = await SharedPreferences.getInstance();
    _s.addAll(p.getStringList('favs') ?? []);
    notifyListeners();
  }

  bool has(String k) => _s.contains(k);
  Set<String> get all => _s;

  Future<void> toggle(String k) async {
    _s.contains(k) ? _s.remove(k) : _s.add(k);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList('favs', _s.toList());
  }
}

class FavStar extends StatefulWidget {
  final String k;
  const FavStar(this.k, {super.key});
  @override
  State<FavStar> createState() => _FS();
}

class _FS extends State<FavStar> {
  @override
  void initState() {
    super.initState();
    Favs.i.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Favs.i,
        builder: (_, __) {
          final on = Favs.i.has(widget.k);
          return IconButton(
            tooltip: on ? 'شيل من المحفوظات' : 'احفظ',
            onPressed: () => Favs.i.toggle(widget.k),
            icon: Icon(on ? Icons.bookmark : Icons.bookmark_border, color: on ? C.amber : C.sub),
          );
        },
      );
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Favs.i.load();
    return Scaffold(
      appBar: AppBar(title: const Text('المحفوظات')),
      body: Bg(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Favs.i,
            builder: (_, __) {
              final qs = quickCards.where((c) => Favs.i.has('q:${c.id}')).toList();
              final gs = guideEntries.where((g) => Favs.i.has('g:${g.problem}')).toList();
              final cs = charities.where((c) => Favs.i.has('c:${c.name}')).toList();
              if (qs.isEmpty && gs.isEmpty && cs.isEmpty) {
                return const Center(
                    child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('لسه مفيش محفوظات. اضغط على علامة الحفظ في أي حل سريع أو مشكلة في الدليل أو جهة تبرع.',
                            textAlign: TextAlign.center, style: TextStyle(color: C.sub, height: 1.6))));
              }
              return ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
                for (final q in qs) QuickCardView(q),
                for (final g in gs) GuideCard(g),
                for (final c in cs) CharityCard(c),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

const waslLink = 'https://malakhessien642-sudo.github.io/wasl/';

class ShareBtn extends StatelessWidget {
  final String text;
  const ShareBtn(this.text, {super.key});
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'شارك',
        icon: const Icon(Icons.share_outlined, color: C.sub, size: 22),
        onPressed: () async {
          try {
            await Share.share('$text\n\nمن تطبيق WASL (إرشادي، تأكد من الجهة الرسمية): $waslLink');
          } catch (_) {
            if (context.mounted) toast(context, 'المشاركة مش متاحة هنا');
          }
        },
      );
}
