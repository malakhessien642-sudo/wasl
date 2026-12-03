import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';

class PriceSrc {
  final String name;
  final String tpl; // {q} = encoded term, {s} = dash-joined slug
  final String note;
  const PriceSrc(this.name, this.tpl, this.note);
}

class PriceCat {
  final String title;
  final IconData icon;
  final String hint;
  final List<String> examples;
  final List<PriceSrc> srcs;
  const PriceCat(this.title, this.icon, this.hint, this.examples, this.srcs);
}

const _amazon = PriceSrc('Amazon.eg', 'https://www.amazon.eg/s?k={q}', 'بحث في أمازون مصر');
const _noon = PriceSrc('Noon', 'https://www.noon.com/egypt-ar/search/?q={q}', 'بحث في نون');
const _jumia = PriceSrc('Jumia (عن طريق جوجل)', 'https://www.google.com/search?q=site%3Ajumia.com.eg+{q}',
    'نتائج جوميا من بحث جوجل');
const _dub = PriceSrc('Dubizzle (أوليكس)', 'https://www.dubizzle.com.eg/en/ads/q-{s}/', 'إعلانات جديد ومستعمل');
const _shop = PriceSrc('Google Shopping', 'https://www.google.com/search?q={q}&tbm=shop', 'مقارنة من مواقع كتير');
const _talabat = PriceSrc('Talabat (عن طريق جوجل)',
    'https://www.google.com/search?q=site%3Atalabat.com%2Fegypt+{q}', 'منيوهات وأسعار مطاعم');

const priceCats = <PriceCat>[
  PriceCat('أكل ومطاعم', Icons.restaurant, 'مثال: بيتزا، شاورما، كشري', ['بيتزا', 'شاورما', 'كشري'],
      [_talabat, _shop]),
  PriceCat('موبايلات', Icons.smartphone, 'مثال: iPhone 13، Samsung A54', ['iPhone 13', 'Samsung A54', 'Redmi Note 12'],
      [_amazon, _noon, _jumia, _dub, _shop]),
  PriceCat('إكسسوارات موبايل', Icons.headphones, 'مثال: شاحن، جراب، سماعة', ['شاحن سريع', 'جراب', 'سماعة بلوتوث'],
      [_amazon, _noon, _jumia, _shop]),
  PriceCat('سيارات', Icons.directions_car, 'مثال: تويوتا كورولا، هيونداي النترا', ['تويوتا كورولا', 'هيونداي النترا', 'كيا سبورتاج'],
      [_dub, _shop]),
  PriceCat('إكسسوارات سيارات', Icons.car_repair, 'مثال: كفرات، بطارية، زيت موتور', ['كفرات', 'بطارية سيارة', 'زيت موتور'],
      [_amazon, _noon, _jumia, _dub, _shop]),
  PriceCat('إلكترونيات وأجهزة', Icons.tv, 'مثال: تلاجة، غسالة، لاب توب', ['تلاجة', 'غسالة', 'لاب توب'],
      [_amazon, _noon, _jumia, _dub, _shop]),
  PriceCat('أي حاجة', Icons.search, 'اكتب أي منتج', [], [_amazon, _noon, _jumia, _dub, _shop]),
];

const pricesDisclaimer =
    'WASL مش بيعرض أسعار ولا بيقارن بينها. الزرار بيفتح موقع المتجر على بحث عن اللي كتبته، والأسعار اللي هتشوفها '
    'بتاعة المتجر نفسه وبتتغير. اتأكد من السعر والتوفر والبائع قبل ما تشتري أو تدفع.';

class PricesScreen extends StatefulWidget {
  const PricesScreen({super.key});
  @override
  State<PricesScreen> createState() => _PricesState();
}

class _PricesState extends State<PricesScreen> {
  final ctl = TextEditingController();
  int cat = 1;

  Future<void> _open(PriceSrc s) async {
    final t = ctl.text.trim();
    if (t.isEmpty) return toast(context, 'اكتب اسم المنتج الأول');
    final url = s.tpl
        .replaceAll('{q}', Uri.encodeQueryComponent(t))
        .replaceAll('{s}', Uri.encodeComponent(t.replaceAll(RegExp(r'\s+'), '-')));
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) toast(context, 'مقدرتش أفتح اللينك');
  }

  @override
  Widget build(BuildContext context) {
    final c = priceCats[cat];
    return Scaffold(
      appBar: AppBar(title: const Text('الأسعار')),
      body: Bg(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
            const Chip2('بحث في متاجر خارجية', C.amber),
            const SizedBox(height: 6),
            const Text(pricesDisclaimer, style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: priceCats.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ChoiceChip(
                  label: Text(priceCats[i].title),
                  selected: cat == i,
                  onSelected: (_) => setState(() => cat = i),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
                controller: ctl,
                decoration: InputDecoration(hintText: c.hint, prefixIcon: Icon(c.icon, color: C.sub))),
            if (c.examples.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final e in c.examples)
                  ActionChip(label: Text(e), onPressed: () => setState(() => ctl.text = e)),
              ]),
            ],
            const SizedBox(height: 14),
            for (final s in c.srcs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  onTap: () => _open(s),
                  child: Row(children: [
                    const Icon(Icons.open_in_new, color: C.blue2),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(s.note, style: const TextStyle(color: C.sub, fontSize: 12)),
                    ])),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
