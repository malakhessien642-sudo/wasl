import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'main.dart';
import 'models.dart';
import 'quick.dart';
import 'prices.dart';
import 'jobs.dart';
import 'guide.dart';
import 'donate.dart';
import 'favs.dart';
import 'voice.dart';
import 'ask.dart';
import 'translate.dart';
import 'screens_a.dart';
import 'theme.dart';
import 'util.dart';

// ---------------- chats (not built yet) ----------------

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});
  @override
  Widget build(BuildContext context) => const Center(
      child: Empty(Icons.chat_bubble_outline,
          'المحادثات المباشرة قريبا.\nدلوقتي التواصل بيكون من خلال الردود على المشكلات.'));
}

// ---------------- more ----------------

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, String t, Widget Function() page) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())),
            child: Row(children: [
              Icon(i, color: C.blue2),
              const SizedBox(width: 14),
              Expanded(child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
              const Icon(Icons.chevron_left, color: C.sub),
            ]),
          ),
        );
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Center(child: Text('المزيد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
      const SizedBox(height: 16),
      item(Icons.help_outline, 'اسأل المجتمع', () => const AskScreen()),
      FutureBuilder<bool>(
        future: app.b.isAdmin(),
        builder: (c, s) => (s.data ?? false)
            ? item(Icons.admin_panel_settings_outlined, 'مراجعة المحتوى (مشرفة)', () => const AdminReviewScreen())
            : const SizedBox.shrink(),
      ),
      item(Icons.bookmark_border, 'المحفوظات', () => const FavoritesScreen()),
      item(Icons.menu_book_outlined, 'دليل WASL: مشاكل وحلول', () => const GuideScreen()),
      item(Icons.flash_on, 'حل سريع', () => const QuickScreen()),
      item(Icons.sell_outlined, 'الأسعار', () => const PricesScreen()),
      item(Icons.text_fields, 'حجم الخط', () => const TextSizeScreen()),
      item(Icons.translate, 'مترجم', () => const TranslateScreen()),
      item(Icons.volunteer_activism_outlined, 'موارد وتبرعات', () => const DonateScreen()),
      item(Icons.work_outline, 'وظائف', () => const JobsScreen()),
      item(Icons.lightbulb_outline, 'الحلول المقترحة', () => const SolutionsScreen()),
      item(Icons.timeline, 'متابعة مشكلاتي', () => const TrackScreen()),
      item(Icons.map_outlined, 'المشكلات في منطقتك', () => const MapScreen()),
      item(Icons.bar_chart, 'أثرنا في المجتمع', () => const StatsScreen()),
      item(Icons.notifications_none, 'الإشعارات', () => const NotifsScreen()),
      item(Icons.person_outline, 'الملف الشخصي', () => const ProfileScreen()),
    ]);
  }
}

// ---------------- suggested solutions ----------------

class SolutionsScreen extends StatefulWidget {
  final String initialQuery;
  const SolutionsScreen({super.key, this.initialQuery = ''});
  @override
  State<SolutionsScreen> createState() => _SolutionsState();
}

class _SolutionsState extends State<SolutionsScreen> {
  late final ctl = TextEditingController(text: widget.initialQuery);
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'الحلول المقترحة',
        AnimatedBuilder(
          animation: app,
          builder: (context, _) {
            final q = ctl.text.trim();
            final solved = app.problems.where((p) => p.status == 'solved').toList();
            final List<Problem> list = q.isEmpty
                ? solved
                : suggest(app.problems, q, max: 20).map((s) => s.p).toList();
            final similarOpen = q.isEmpty
                ? <Problem>[]
                : suggest(app.problems, q, solvedOnly: false, max: 20)
                    .map((s) => s.p)
                    .where((p) => p.status != 'solved')
                    .toList();
            return ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
              TextField(
                  controller: ctl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      hintText: 'ابحث عن حلول...', prefixIcon: Icon(Icons.search, color: C.sub))),
              const SizedBox(height: 6),
              const Text('الحلول هنا من منشورات أعضاء المجتمع، مش نصيحة رسمية.',
                  style: TextStyle(color: C.sub, fontSize: 12)),
              const SizedBox(height: 12),
              Panel(
                border: C.teal.withOpacity(.6),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => QuickScreen(initialQuery: q))),
                child: const Row(children: [
                  Chip2('حل موثوق', C.green),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text('حلول من مصادر رسمية: أرقام وروابط وخطوات',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                  Icon(Icons.arrow_forward, color: C.blue2, size: 18),
                ]),
              ),
              const SizedBox(height: 12),
              if (q.isNotEmpty) ...[
                for (final m in matchQuick(q, max: 2)) QuickCardView(m.card),
              ],
              if (q.isEmpty) ...[
                const Text('من فريق WASL: مشاكل وحلول شائعة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('دليل إرشادي عام، مش منشورات مستخدمين.', style: TextStyle(color: C.sub, fontSize: 12)),
                const SizedBox(height: 8),
                for (final e in guideEntries.take(4)) GuideCard(e),
                OutlineBtn('كل الدليل', onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const GuideScreen()))),
                const SizedBox(height: 12),
              ],
              if (list.isEmpty)
                Empty(Icons.lightbulb_outline,
                    q.isEmpty ? 'لسه مفيش مشكلات اتحلت. أول ما حد يقبل حل هيظهر هنا.' : 'مفيش حلول مطابقة للبحث ده لسه.'),
              for (final p in list) _SolvedCard(p),
              if (similarOpen.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('مشكلات مشابهة لسه مفتوحة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (final p in similarOpen) ProblemTile(p),
              ],
            ]);
          },
        ),
      );
}

class _SolvedCard extends StatefulWidget {
  final Problem p;
  const _SolvedCard(this.p);
  @override
  State<_SolvedCard> createState() => _SolvedCardState();
}

class _SolvedCardState extends State<_SolvedCard> {
  late final Future<Solution?> f = app.b.acceptedSolution(widget.p);
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        border: C.teal.withOpacity(.6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Chip2('حل من المجتمع', C.green),
            const Spacer(),
            Text(catOf(p.category).label, style: const TextStyle(color: C.sub, fontSize: 12)),
          ]),
          const SizedBox(height: 10),
          Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          FutureBuilder<Solution?>(
            future: f,
            builder: (c, s) => Text(
                s.data?.text ?? (s.connectionState == ConnectionState.done ? 'اتحلت. افتح التفاصيل.' : '...'),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: C.sub, height: 1.6)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            if (p.area.isNotEmpty) ...[
              const Icon(Icons.place_outlined, size: 16, color: C.sub),
              const SizedBox(width: 4),
              Text(p.area, style: const TextStyle(color: C.sub, fontSize: 12)),
              const SizedBox(width: 12),
            ],
            Text(ago(p.createdAt), style: const TextStyle(color: C.sub, fontSize: 12)),
          ]),
          const SizedBox(height: 10),
          OutlineBtn('عرض التفاصيل', onTap: () => openProblem(context, p.id)),
        ]),
      ),
    );
  }
}

// ---------------- tracking ----------------

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});
  @override
  State<TrackScreen> createState() => _TrackState();
}

class _TrackState extends State<TrackScreen> {
  bool done = false;
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'طلباتي ومشكلاتي',
        AnimatedBuilder(
          animation: app,
          builder: (context, _) {
            final mine = app.problems.where((p) => p.authorId == app.user?.uid).toList();
            final list = mine.where((p) => (p.status == 'solved') == done).toList();
            return Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                      backgroundColor: C.card,
                      selectedBackgroundColor: C.blue,
                      selectedForegroundColor: Colors.white,
                      foregroundColor: C.sub),
                  segments: const [
                    ButtonSegment(value: false, label: Text('جارية')),
                    ButtonSegment(value: true, label: Text('المكتملة')),
                  ],
                  selected: {done},
                  onSelectionChanged: (s) => setState(() => done = s.first),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Empty(Icons.timeline, done ? 'مفيش مشكلات مكتملة لسه' : 'مفيش مشكلات جارية. اضغطي إضافة وابعتي مشكلتك.')
                    : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                        for (final p in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Panel(
                              onTap: () => openProblem(context, p.id),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Expanded(child: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                                  Chip2(statusLabels[p.status] ?? '', statusColor(p.status)),
                                ]),
                                const SizedBox(height: 4),
                                Text(ago(p.createdAt), style: const TextStyle(color: C.sub, fontSize: 12)),
                                const SizedBox(height: 14),
                                _Timeline(p.status),
                              ]),
                            ),
                          ),
                      ]),
              ),
            ]);
          },
        ),
      );
}

class _Timeline extends StatelessWidget {
  final String status;
  const _Timeline(this.status);
  @override
  Widget build(BuildContext context) {
    final idx = status == 'solved' ? 2 : (status == 'reviewing' ? 1 : 0);
    const steps = ['تم البلاغ', 'جاري المراجعة', 'تم الحل'];
    return Row(children: [
      for (var i = 0; i < 3; i++) ...[
        Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: Container(height: 2, color: i == 0 ? Colors.transparent : (i <= idx ? C.green : C.line))),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= idx ? C.green : C.card2,
                    border: Border.all(color: i <= idx ? C.green : C.line)),
                child: i <= idx ? const Icon(Icons.check, size: 14, color: C.bg) : null,
              ),
              Expanded(child: Container(height: 2, color: i == 2 ? Colors.transparent : (i < idx ? C.green : C.line))),
            ]),
            const SizedBox(height: 6),
            Text(steps[i], style: TextStyle(fontSize: 11, color: i <= idx ? C.text : C.sub)),
          ]),
        ),
      ]
    ]);
  }
}

// ---------------- areas "map" ----------------

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapState();
}

class _MapState extends State<MapScreen> {
  String? sel;
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'المشكلات في منطقتك',
        AnimatedBuilder(
          animation: app,
          builder: (context, _) {
            final by = <String, List<Problem>>{};
            for (final p in app.problems) {
              if (p.area.isNotEmpty) (by[p.area] ??= []).add(p);
            }
            final areas = by.keys.toList()..sort((a, b) => by[b]!.length.compareTo(by[a]!.length));
            final maxN = areas.isEmpty ? 1 : by[areas.first]!.length;
            return Column(children: [
              Expanded(
                flex: 5,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: C.line),
                      color: const Color(0xFF0A1838)),
                  clipBehavior: Clip.antiAlias,
                  child: LayoutBuilder(builder: (ctx, bc) {
                    final w = bc.maxWidth, h = bc.maxHeight;
                    final bubbles = <Widget>[];
                    for (var i = 0; i < areas.length && i < 14; i++) {
                      final a = areas[i];
                      final n = by[a]!.length;
                      final r = 24 + 22 * (n / maxN);
                      final ang = i * 2.399963;
                      final rad = i == 0 ? 0.0 : 0.2 * math.min(w, h) * math.sqrt(i.toDouble()) * 1.2;
                      final cx = w / 2 + rad * math.cos(ang) * 1.3;
                      final cy = h / 2 + rad * math.sin(ang);
                      final x = cx.clamp(r, w - r).toDouble();
                      final y = cy.clamp(r, h - r).toDouble();
                      final on = sel == a;
                      bubbles.add(Positioned(
                        left: x - r,
                        top: y - r,
                        child: GestureDetector(
                          onTap: () => setState(() => sel = on ? null : a),
                          child: Container(
                            width: r * 2,
                            height: r * 2,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (on ? C.blue : C.teal).withOpacity(.25),
                                border: Border.all(color: on ? C.blue2 : C.teal, width: on ? 2.5 : 1.5)),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text('$n', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              Text(a, style: const TextStyle(fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ]),
                          ),
                        ),
                      ));
                    }
                    return Stack(children: [
                      Positioned.fill(child: CustomPaint(painter: _GridPainter())),
                      if (areas.isEmpty)
                        const Center(child: Empty(Icons.map_outlined, 'لسه مفيش مشكلات فيها محافظة. لما حد يضيف، هتظهر هنا.')),
                      ...bubbles,
                    ]);
                  }),
                ),
              ),
              const Padding(
                  padding: EdgeInsets.fromLTRB(18, 8, 18, 4),
                  child: Text('الدوائر بتمثل المحافظات (مش خريطة جغرافية)، ومفيش مواقع دقيقة محفوظة للخصوصية.',
                      style: TextStyle(color: C.sub, fontSize: 11))),
              Expanded(
                flex: 4,
                child: sel == null
                    ? const Empty(Icons.touch_app_outlined, 'اضغط على دايرة لعرض مشكلات المحافظة')
                    : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
                        Text('${sel!} · ${by[sel!]?.length ?? 0} مشكلة',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 8),
                        for (final p in by[sel!] ?? <Problem>[]) ProblemTile(p),
                      ]),
              ),
            ]);
          },
        ),
      );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = C.line.withOpacity(.35)
      ..strokeWidth = 1;
    for (var x = 0.0; x < s.width; x += 36) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (var y = 0.0; y < s.height; y += 36) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
    final road = Paint()
      ..color = C.blue.withOpacity(.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final path = Path()
      ..moveTo(0, s.height * .7)
      ..quadraticBezierTo(s.width * .4, s.height * .3, s.width, s.height * .45);
    c.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

// ---------------- stats ----------------

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsState();
}

class _StatsState extends State<StatsScreen> {
  late Future<Map<String, int>> f = app.b.stats();
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'أثرنا في المجتمع',
        FutureBuilder<Map<String, int>>(
          future: f,
          builder: (c, s) {
            if (s.hasError) return const Empty(Icons.cloud_off, 'مش قادر أجيب الإحصائيات دلوقتي');
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final m = s.data!;
            Widget card(IconData i, String label, int v, Color col) => Panel(
                  child: Column(children: [
                    Icon(i, color: col, size: 28),
                    const SizedBox(height: 6),
                    Text('$v', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
                    Text(label, style: const TextStyle(color: C.sub, fontSize: 13)),
                  ]),
                );
            final total = app.problems.length;
            final per = <String, int>{};
            for (final p in app.problems) {
              per[p.category] = (per[p.category] ?? 0) + 1;
            }
            final keys = per.keys.toList()..sort((a, b) => per[b]!.compareTo(per[a]!));
            return ListView(padding: const EdgeInsets.all(18), children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  card(Icons.check_circle_outline, 'مشكلة تم حلها', m['solved'] ?? 0, C.green),
                  card(Icons.forum_outlined, 'مشكلة اتضافت', m['problems'] ?? 0, C.blue2),
                  card(Icons.lightbulb_outline, 'حل ورد', m['solutions'] ?? 0, C.amber),
                  card(Icons.verified_outlined, 'جهة رسمية موثقة', quickCards.map((c) => Uri.parse(c.source).host).toSet().length, C.teal),
                ],
              ),
              const SizedBox(height: 20),
              const Text('أكثر المجالات نشاطا', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (keys.isEmpty) const Empty(Icons.bar_chart, 'لسه مفيش بيانات'),
              for (final k in keys.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(catOf(k).label)),
                      Text('${(per[k]! * 100 / total).round()}%', style: const TextStyle(color: C.sub)),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                          value: per[k]! / total, minHeight: 8, backgroundColor: C.card2, color: C.blue2),
                    ),
                  ]),
                ),
              if (app.problems.length >= 200)
                const Text('النسب محسوبة على آخر ٢٠٠ مشكلة.', style: TextStyle(color: C.sub, fontSize: 11)),
            ]);
          },
        ),
      );
}

// ---------------- profile ----------------

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'الملف الشخصي',
        AnimatedBuilder(
          animation: app,
          builder: (context, _) {
            final u = app.user;
            Widget row(IconData i, String t, VoidCallback f) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    onTap: f,
                    child: Row(children: [
                      Icon(i, color: C.blue2),
                      const SizedBox(width: 14),
                      Expanded(child: Text(t, style: const TextStyle(fontSize: 15))),
                      const Icon(Icons.chevron_left, color: C.sub),
                    ]),
                  ),
                );
            final mine = app.problems.where((p) => p.authorId == u?.uid).length;
            return ListView(padding: const EdgeInsets.all(18), children: [
              Panel(
                  child: Row(children: [
                Avatar(u?.name ?? '', size: 60),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u?.name ?? '', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  Text(u?.email ?? '', style: const TextStyle(color: C.sub, fontSize: 12), textDirection: TextDirection.ltr),
                  Text('$mine مشكلة اتضافت', style: const TextStyle(color: C.sub, fontSize: 12)),
                ])),
              ])),
              const SizedBox(height: 14),
              row(Icons.person_outline, 'معلوماتي الشخصية', () => _editName(context)),
              row(Icons.lock_reset, 'إعدادات الحساب (تغيير كلمة المرور)', () async {
                try {
                  await app.b.resetPassword(u?.email ?? '');
                  if (context.mounted) toast(context, 'بعتنا لينك على بريدك');
                } catch (e) {
                  if (context.mounted) toast(context, authErrorAr(e));
                }
              }),
              row(Icons.notifications_none, 'الإشعارات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotifsScreen()))),
              row(Icons.help_outline, 'المساعدة والدعم', () => _info(context, 'المساعدة والدعم',
                  'لو لقيت منشور مسيء أو فيه بيانات شخصية، افتحه واضغط "إبلاغ عن المنشور".\nمتكتبش أرقام بطاقات أو كلمات مرور أو بيانات حساسة في المنشورات.')),
              row(Icons.info_outline, 'عن WASL', () => _info(context, 'عن WASL',
                  'وصلة منصة مجتمعية: الناس بتشارك مشكلاتها وبتساعد بعض بحلول من تجربتها.\nالحلول من أعضاء المجتمع، مش نصيحة رسمية، ومش بديل عن الجهات المسؤولة.\nمشروع تجريبي.')),
              const SizedBox(height: 10),
              OutlineBtn('تسجيل الخروج', onTap: () async {
                Navigator.of(context).popUntil((r) => r.isFirst);
                await app.b.signOut();
              }),
            ]);
          },
        ),
      );

  Future<void> _editName(BuildContext context) async {
    final ctl = TextEditingController(text: app.user?.name ?? '');
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              backgroundColor: C.card2,
              title: const Text('الاسم'),
              content: TextField(controller: ctl, maxLength: 40),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
              ],
            ));
    if (ok == true && ctl.text.trim().length >= 2) {
      try {
        await app.b.updateName(ctl.text.trim());
      } catch (e) {
        if (context.mounted) toast(context, authErrorAr(e));
      }
    }
  }

  void _info(BuildContext context, String t, String body) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
            backgroundColor: C.card2,
            title: Text(t),
            content: Text(body, style: const TextStyle(height: 1.7)),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
          ));
}

// ---------------- notifications ----------------

class NotifsScreen extends StatefulWidget {
  const NotifsScreen({super.key});
  @override
  State<NotifsScreen> createState() => _NotifsState();
}

class _NotifsState extends State<NotifsScreen> {
  int tab = 0; // 0 all, 1 system, 2 requests
  @override
  Widget build(BuildContext context) => screenScaffold(
        context,
        'الإشعارات',
        AnimatedBuilder(
          animation: app,
          builder: (context, _) {
            var l = app.notifs;
            if (tab == 1) l = l.where((n) => n.type == 'system').toList();
            if (tab == 2) l = l.where((n) => n.type != 'system').toList();
            return Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                      backgroundColor: C.card,
                      selectedBackgroundColor: C.blue,
                      selectedForegroundColor: Colors.white,
                      foregroundColor: C.sub),
                  segments: const [
                    ButtonSegment(value: 0, label: Text('الكل')),
                    ButtonSegment(value: 1, label: Text('النظام')),
                    ButtonSegment(value: 2, label: Text('الطلبات')),
                  ],
                  selected: {tab},
                  onSelectionChanged: (s) => setState(() => tab = s.first),
                ),
              ),
              Expanded(
                child: l.isEmpty
                    ? const Empty(Icons.notifications_none, 'مفيش إشعارات لسه. هتوصلك لما حد يرد على مشكلتك.')
                    : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                        for (final n in l)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Panel(
                              border: n.read ? null : C.blue2,
                              onTap: () async {
                                if (!n.read) {
                                  try {
                                    await app.b.markRead(n);
                                  } catch (_) {}
                                }
                                if (n.type == 'approved') {
                                  if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const AskScreen()));
                                } else if (n.problemId.isNotEmpty && context.mounted) {
                                  openProblem(context, n.problemId);
                                }
                              },
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (n.type == 'accepted' ? C.green : (n.type == 'solution' ? C.blue : C.amber)).withOpacity(.2)),
                                  child: Icon(
                                      n.type == 'accepted' ? Icons.check : (n.type == 'solution' ? Icons.chat_bubble_outline : Icons.info_outline),
                                      color: n.type == 'accepted' ? C.green : (n.type == 'solution' ? C.blue2 : C.amber),
                                      size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(n.text, style: const TextStyle(height: 1.5)),
                                  const SizedBox(height: 4),
                                  Text(ago(n.createdAt), style: const TextStyle(color: C.sub, fontSize: 11)),
                                ])),
                                if (!n.read)
                                  Container(width: 9, height: 9, margin: const EdgeInsets.only(top: 6), decoration: const BoxDecoration(color: C.blue2, shape: BoxShape.circle)),
                              ]),
                            ),
                          ),
                      ]),
              ),
            ]);
          },
        ),
      );
}
