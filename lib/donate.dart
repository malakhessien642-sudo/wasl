import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';
import 'favs.dart';

/// Official donation channels. Each URL/number was read from the
/// organisation's own site on [donateVerified]. WASL processes no payments.
const donateVerified = '2026-12-03';

class Charity {
  final String name, what, site, donateUrl, source;
  final String? phone, note;
  const Charity(this.name, this.what, this.site, this.donateUrl, this.source, {this.phone, this.note});
}

const charities = <Charity>[
  Charity('مستشفى سرطان الأطفال 57357', 'علاج أطفال مرضى السرطان', 'https://www.57357.org/ar',
      'https://give.57357.org/index-ar.php', 'www.57357.org (صفحة اتصل بنا)',
      phone: '19057'),
  Charity('مؤسسة بهية', 'الكشف المبكر وعلاج سرطان الثدي', 'https://baheya.org/ar', 'https://baheya.org/ar',
      'baheya.org (رقم أعلى الصفحة)',
      phone: '16602', note: 'زرار "تبرع الآن" في أعلى موقع المؤسسة.'),
  Charity('مؤسسة أهل مصر', 'علاج مرضى الحروق (مستشفى أهل مصر لعلاج الحروق)', 'https://ahl-masr.ngo/',
      'https://ahl-masr.ngo/ar/donate', 'ahl-masr.ngo (صفحة التبرع)',
      phone: '16863'),
  Charity('بنك الطعام المصري', 'مكافحة الجوع وتوفير الغذاء', 'https://www.efb.eg/ar',
      'https://www.efb.eg/ar/donate-now', 'efb.eg',
      note: 'مفيش رقم مؤكد، استخدم الموقع.'),
  Charity('مؤسسة مصر الخير', 'حملات تكافل ومساعدات (بطاطين وملابس وغذاء)', 'https://mekeg.org/', 'https://mekeg.org/ar/donations/products',
      'mekeg.org', phone: '16140'),
  Charity('جمعية الأورمان (كفالة يتيم)', 'كفالة الأيتام ومساعدة الأسر المحتاجة', 'https://www.dar-alorman.com/',
      'https://www.dar-alorman.com/donate', 'dar-alorman.com (صفحة التبرع)',
      phone: '19455', note: 'فيه كفالة يتيم وتبرعات تانية في صفحة التبرع.'),
  Charity('مؤسسة مجدي يعقوب للقلب', 'علاج القلب مجانًا للمرضى', 'https://myf-egypt.org/',
      'https://www.myf-egypt.org/donation-methods/', 'myf-egypt.org (صفحة طرق التبرع)',
      note: 'مفيش رقم مؤكد، استخدم الموقع.'),
  Charity('جمعية رسالة', 'أعمال خيرية وتطوع', 'https://resala.org/', 'https://resala.org/', 'resala.org',
      phone: '19450'),
];

const donateWarning =
    'WASL مش بيستقبل تبرعات ومش تابع لأي جهة هنا. الأزرار بتفتح موقع الجهة نفسها، والتبرع بيتم هناك. '
    'احذر من روابط التبرع اللي بتوصلك على واتساب أو سوشيال ميديا: ادخل على الموقع الرسمي من هنا، وتأكد من اسم الموقع قبل ما تدفع.';

class DonateScreen extends StatelessWidget {
  const DonateScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('موارد وتبرعات')),
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
              const Chip2('روابط رسمية للتبرع', C.amber),
              const SizedBox(height: 6),
              const Text(donateWarning, style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
              const SizedBox(height: 12),
              for (final c in charities) CharityCard(c),
              const Text('مفيش جهات مدارس أو دور أيتام تانية هنا لأني لسه ما أكدتهاش من مصدر رسمي. هنضيف أي جهة بعد التحقق منها.',
                  style: TextStyle(color: C.sub, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class CharityCard extends StatelessWidget {
  final Charity c;
  const CharityCard(this.c, {super.key});

  Future<void> _open(BuildContext ctx, Uri u) async {
    final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    if (!ok && ctx.mounted) toast(ctx, 'مقدرتش أفتح اللينك');
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              ShareBtn('${c.name}: ${c.what}\nصفحة التبرع الرسمية: ${c.donateUrl}'),
              FavStar('c:${c.name}'),
            ]),
            const SizedBox(height: 4),
            Text(c.what, style: const TextStyle(color: C.sub, fontSize: 13)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: () => _open(context, Uri.parse(c.donateUrl)),
                  icon: const Icon(Icons.favorite, size: 16),
                  label: const Text('صفحة التبرع')),
              OutlinedButton.icon(
                  onPressed: () => _open(context, Uri.parse(c.site)),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('الموقع الرسمي')),
              if (c.phone != null)
                OutlinedButton.icon(
                    onPressed: () => _open(context, Uri.parse('tel:${c.phone}')),
                    icon: const Icon(Icons.phone, size: 16),
                    label: Text(c.phone!)),
            ]),
            if (c.note != null) ...[
              const SizedBox(height: 6),
              Text(c.note!, style: const TextStyle(color: C.sub, fontSize: 12)),
            ],
            const SizedBox(height: 6),
            Text('المصدر: ${c.source} · آخر تحقق: 03-12-2026 · تأكد من الرقم من الموقع الرسمي',
                style: const TextStyle(color: C.blue2, fontSize: 11, height: 1.5)),
          ]),
        ),
      );
}
