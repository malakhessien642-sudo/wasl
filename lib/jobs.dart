import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';

class JobSrc {
  final String name, tpl, note;
  const JobSrc(this.name, this.tpl, this.note);
}

const jobSearchSrcs = [
  JobSrc('LinkedIn Jobs (مصر)', 'https://www.linkedin.com/jobs/search/?keywords={q}&location=Egypt', 'وظائف في مصر'),
  JobSrc('Indeed مصر', 'https://eg.indeed.com/jobs?q={q}', 'بحث في Indeed Egypt'),
  JobSrc('Wuzzuf (عن طريق جوجل)', 'https://www.google.com/search?q=site%3Awuzzuf.net+{q}', 'نتايج وظف من بحث جوجل'),
  JobSrc('Forasna (عن طريق جوجل)', 'https://www.google.com/search?q=site%3Aforasna.com+{q}', 'نتايج فرصنا من بحث جوجل'),
  JobSrc('Bayt (عن طريق جوجل)', 'https://www.google.com/search?q=site%3Abayt.com+{q}+egypt', 'نتايج بيت من بحث جوجل'),
];

const jobOfficial = [
  ['بوابة الوظائف الحكومية', 'مسابقات وإعلانات الجهاز الإداري للدولة', 'https://jobs.caoa.gov.eg/'],
  ['وزارة العمل', 'إعلانات الوزارة وخدماتها', 'https://www.manpower.gov.eg/'],
];

const cvTips = [
  'سيرة ذاتية (CV) من صفحة واحدة، واضحة ومرتبة، من غير أخطاء إملائية.',
  'اكتب بياناتك الصح: اسمك ورقم موبايل شغال وإيميل محترم.',
  'رتب خبراتك من الأحدث للأقدم، وبسّط وصف كل خبرة في سطرين.',
  'عدّل السيرة الذاتية على حسب كل وظيفة وركّز على المهارات المطلوبة في الإعلان.',
  'متدفعش فلوس مقابل تقديم أو وظيفة. إعلان بيطلب فلوس مقدما غالبا نصب.',
];

const interviewTips = [
  'اقرا عن الشركة قبل المقابلة وافهم الوظيفة بتعمل إيه.',
  'جهّز إجابة قصيرة عن نفسك وليه مهتم بالوظيفة.',
  'وصّل بدري، والبسي أو البس لبس مناسب لمكان الشغل.',
  'جهّز أمثلة حقيقية من شغلك أو دراستك، وماتكذبش في بيانات.',
  'اسأل سؤال أو اتنين عن الشغل في الآخر.',
];

const jobsDisclaimer =
    'WASL مش بيعرض وظايف ومش بيوظف. الأزرار بتفتح مواقع التوظيف على بحث عن اللي كتبته، والإعلانات بتاعة المواقع نفسها. '
    'اتأكد من الشركة، ومتدفعش فلوس مقابل وظيفة. النصائح العامة تحت مش من جهة رسمية.';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override
  State<JobsScreen> createState() => _JobsState();
}

class _JobsState extends State<JobsScreen> {
  final ctl = TextEditingController();

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) toast(context, 'مقدرتش أفتح اللينك');
  }

  Widget _tile(String title, String sub, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          onTap: onTap,
          child: Row(children: [
            const Icon(Icons.open_in_new, color: C.blue2),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(sub, style: const TextStyle(color: C.sub, fontSize: 12)),
            ])),
          ]),
        ),
      );

  Widget _tips(String title, List<String> l) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final t in l)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('• ', style: TextStyle(color: C.teal)),
                Expanded(child: Text(t, style: const TextStyle(height: 1.5, fontSize: 13))),
              ]),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('وظائف')),
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
              const Chip2('بحث في مواقع توظيف', C.amber),
              const SizedBox(height: 6),
              const Text(jobsDisclaimer, style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
              const SizedBox(height: 14),
              TextField(
                  controller: ctl,
                  decoration: const InputDecoration(
                      hintText: 'اكتب الوظيفة: محاسب، مبرمج، مبيعات...',
                      prefixIcon: Icon(Icons.work_outline, color: C.sub))),
              Wrap(spacing: 8, children: [
                for (final e in const ['محاسب', 'مبيعات', 'مبرمج', 'خدمة عملاء'])
                  ActionChip(label: Text(e), onPressed: () => setState(() => ctl.text = e)),
              ]),
              const SizedBox(height: 14),
              for (final s in jobSearchSrcs)
                _tile(s.name, s.note, () {
                  final t = ctl.text.trim();
                  if (t.isEmpty) return toast(context, 'اكتب اسم الوظيفة الأول');
                  _open(s.tpl.replaceAll('{q}', Uri.encodeQueryComponent(t)));
                }),
              const SizedBox(height: 8),
              const Text('جهات رسمية', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 8),
              for (final o in jobOfficial) _tile(o[0], o[1], () => _open(o[2])),
              const SizedBox(height: 8),
              _tips('نصائح عامة للسيرة الذاتية', cvTips),
              const SizedBox(height: 10),
              _tips('نصائح عامة للمقابلة', interviewTips),
            ]),
          ),
        ),
      );
}
