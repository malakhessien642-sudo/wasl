import 'package:flutter/material.dart';
import 'models.dart';

const cats = <Cat>[
  Cat('gov', 'خدمات حكومية', 0),
  Cat('info', 'معلومات وإرشادات', 1),
  Cat('community', 'خدمات مجتمعية', 2),
  Cat('resources', 'موارد وتبرعات', 3),
  Cat('home', 'أجهزة وصيانة منزلية', 4),
  Cat('jobs', 'فرص عمل', 5),
  Cat('health', 'صحة', 6),
  Cat('other', 'أخرى', 7),
];

const catIcons = <IconData>[
  Icons.account_balance_outlined,
  Icons.info_outline,
  Icons.groups_outlined,
  Icons.volunteer_activism_outlined,
  Icons.build_outlined,
  Icons.work_outline,
  Icons.favorite_border,
  Icons.more_horiz,
];

Cat catOf(String key) =>
    cats.firstWhere((c) => c.key == key, orElse: () => cats.last);

const governorates = <String>[
  'القاهرة', 'الجيزة', 'الإسكندرية', 'القليوبية', 'الشرقية', 'الدقهلية',
  'الغربية', 'المنوفية', 'البحيرة', 'كفر الشيخ', 'دمياط', 'بورسعيد',
  'الإسماعيلية', 'السويس', 'شمال سيناء', 'جنوب سيناء', 'الفيوم', 'بني سويف',
  'المنيا', 'أسيوط', 'سوهاج', 'قنا', 'الأقصر', 'أسوان', 'البحر الأحمر',
  'الوادي الجديد', 'مطروح',
];

const statusLabels = {
  'open': 'تم البلاغ',
  'reviewing': 'جاري المراجعة',
  'solved': 'تم الحل',
};

/// Normalizes Arabic text for keyword matching.
String normalize(String s) {
  var t = s.toLowerCase();
  t = t.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  t = t.replaceAll(RegExp('[أإآ]'), 'ا');
  t = t.replaceAll('ى', 'ي').replaceAll('ة', 'ه').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  // Arabic-Indic digits to western
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(ar[i], '$i');
  }
  return t;
}

const _stop = {
  'في', 'من', 'على', 'الى', 'عن', 'مع', 'هل', 'ما', 'ان', 'او', 'ده', 'دي',
  'ايه', 'انا', 'عندي', 'عايز', 'عايزه', 'لو', 'كل', 'هذا', 'هذه', 'التي',
  'الذي', 'بعد', 'قبل', 'بس', 'لا', 'مش', 'كان', 'يا', 'و', 'ب', 'ل', 'ك',
};

List<String> tokens(String s) {
  final t = normalize(s)
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.length >= 2 && !_stop.contains(w))
      .map((w) {
    // crude stemming: drop leading "ال" and common endings
    var x = w;
    if (x.startsWith('ال') && x.length > 4) x = x.substring(2);
    if (x.endsWith('ات') && x.length > 4) x = x.substring(0, x.length - 2);
    if (x.endsWith('ها') && x.length > 4) x = x.substring(0, x.length - 2);
    return x;
  }).toSet().toList();
  return t.length > 30 ? t.sublist(0, 30) : t;
}

class Scored {
  final Problem p;
  final double score;
  Scored(this.p, this.score);
}

/// Scores existing problems against a text query by keyword overlap.
List<Scored> suggest(List<Problem> all, String query,
    {String? category, String? excludeId, bool solvedOnly = true, int max = 5}) {
  final q = tokens(query);
  if (q.isEmpty) return [];
  final out = <Scored>[];
  for (final p in all) {
    if (p.id == excludeId) continue;
    if (solvedOnly && p.status != 'solved') continue;
    final pk = p.keywords.toSet();
    var hit = 0;
    for (final w in q) {
      if (pk.contains(w)) hit++;
    }
    if (hit == 0) continue;
    var s = hit / q.length;
    if (category != null && p.category == category) s += 0.25;
    if (p.acceptedSolutionId != null) s += 0.15;
    out.add(Scored(p, s));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out.length > max ? out.sublist(0, max) : out;
}

String ago(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
  if (diff.inDays < 30) return 'منذ ${diff.inDays} يوم';
  return 'منذ ${diff.inDays ~/ 30} شهر';
}

String authErrorAr(Object e) {
  final s = e.toString();
  if (s.contains('invalid-email')) return 'البريد الإلكتروني غير صحيح';
  if (s.contains('user-not-found') ||
      s.contains('wrong-password') ||
      s.contains('invalid-credential')) {
    return 'البريد أو كلمة المرور غلط';
  }
  if (s.contains('email-already-in-use')) return 'البريد ده متسجل قبل كده';
  if (s.contains('weak-password')) return 'كلمة المرور ضعيفة (٦ حروف على الأقل)';
  if (s.contains('network-request-failed')) return 'مفيش اتصال بالإنترنت';
  if (s.contains('too-many-requests')) return 'محاولات كتير، جرب بعد شوية';
  if (s.contains('permission-denied')) return 'مش مسموح بالعملية دي';
  return 'حصلت مشكلة، حاول تاني';
}
