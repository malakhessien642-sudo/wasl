import 'package:flutter/material.dart';
import 'main.dart' show app;
import 'chat.dart';
import 'theme.dart';
import 'util.dart';

/// A question (kind 'q') or an answer (kind 'a', parentId = question id).
/// Everything starts 'pending' and is only shown to others once an admin approves it.
class AskPost {
  final String id, kind, text, authorId, authorName, status;
  final String? parentId;
  final DateTime createdAt;
  AskPost(this.id, this.kind, this.text, this.authorId, this.authorName, this.status, this.parentId, this.createdAt);
}

/// Basic safety filter. Not perfect: moderation by the admin is the real protection.
String? askRejectReason(String t) {
  final s = t.trim();
  if (s.length < 3) return 'الكلام قصير جدًا';
  if (s.length > 600) return 'الكلام طويل (الحد 600 حرف)';
  final digits = s.replaceAll(RegExp(r'[\s\-\.]'), '');
  if (RegExp(r'[0-9٠-٩]{8,}').hasMatch(digits)) return 'ممنوع تكتبي أرقام تليفون أو بيانات شخصية';
  if (RegExp(r'(https?:|www\.|\.com|\.net|\.org|t\.me|wa\.me)', caseSensitive: false).hasMatch(s)) {
    return 'ممنوع الروابط في الأسئلة والردود';
  }
  const bad = ['شرموط', 'متناك', 'عرص', 'خول', 'ابن الكلب', 'ولاد الكلب', 'كسم', 'نيك', 'fuck', 'shit'];
  for (final w in bad) {
    if (s.toLowerCase().contains(w)) return 'الكلام فيه ألفاظ مش مناسبة';
  }
  return null;
}

DateTime? _lastPost;
String? askCooldown() {
  final l = _lastPost;
  if (l != null && DateTime.now().difference(l).inSeconds < 60) return 'استني دقيقة بين كل مشاركة والتانية';
  return null;
}

class AskScreen extends StatelessWidget {
  const AskScreen({super.key});

  Future<void> _new(BuildContext context) async {
    final ctl = TextEditingController();
    final txt = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: C.card2,
        title: const Text('اسألي المجتمع'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ctl, maxLines: 4, decoration: const InputDecoration(hintText: 'اكتبي سؤالك...')),
          const SizedBox(height: 8),
          const Text('ممنوع أرقام تليفون أو روابط أو بيانات شخصية. السؤال بيظهر للناس بعد مراجعة المشرفة.',
              style: TextStyle(color: C.sub, fontSize: 11, height: 1.5)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('ابعتي للمراجعة')),
        ],
      ),
    );
    if (txt == null || !context.mounted) return;
    await submitAsk(context, () => app.b.addAsk(txt.trim()), txt);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اسأل المجتمع')),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _new(context), icon: const Icon(Icons.add), label: const Text('اسأل')),
        body: Bg(
          child: SafeArea(
            child: StreamBuilder<List<AskPost>>(
              stream: app.b.watchAsks(),
              builder: (context, snap) {
                final l = snap.data ?? [];
                return ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 90), children: [
                  const Text('الردود من أعضاء المجتمع، مش نصيحة رسمية. كل سؤال ورد بيتراجع قبل ما يظهر.',
                      style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
                  const SizedBox(height: 12),
                  if (!snap.hasData) const Center(child: CircularProgressIndicator()),
                  if (snap.hasData && l.isEmpty) const Empty(Icons.help_outline, 'لسه مفيش أسئلة. اسألي أول سؤال!'),
                  for (final q in l)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AskDetail(q))),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (q.status != 'approved') const Padding(padding: EdgeInsets.only(bottom: 6), child: Chip2('قيد المراجعة (ظاهر ليكي بس)', C.amber)),
                          Text(q.text, style: const TextStyle(height: 1.6, fontSize: 15)),
                          const SizedBox(height: 6),
                          Text('${q.authorName} · ${ago(q.createdAt)}', style: const TextStyle(color: C.sub, fontSize: 12)),
                        ]),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ),
      );
}

Future<void> submitAsk(BuildContext context, Future<void> Function() send, String text) async {
  final bad = askRejectReason(text) ?? askCooldown();
  if (bad != null) {
    toast(context, bad);
    return;
  }
  try {
    await send();
    _lastPost = DateTime.now();
    if (context.mounted) toast(context, 'اتبعت للمراجعة وهيظهر للناس لما يتوافق عليه');
  } catch (e) {
    if (context.mounted) toast(context, authErrorAr(e));
  }
}

class AskDetail extends StatelessWidget {
  final AskPost q;
  const AskDetail(this.q, {super.key});

  @override
  Widget build(BuildContext context) {
    final ctl = TextEditingController();
    return Scaffold(
      appBar: AppBar(title: const Text('السؤال')),
      body: Bg(
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: StreamBuilder<List<AskPost>>(
                stream: app.b.watchAnswers(q.id),
                builder: (context, snap) {
                  final l = snap.data ?? [];
                  return ListView(padding: const EdgeInsets.all(18), children: [
                    Panel(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(q.text, style: const TextStyle(height: 1.6, fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(child: Text('${q.authorName} · ${ago(q.createdAt)}', style: const TextStyle(color: C.sub, fontSize: 12))),
                        TextButton.icon(
                            onPressed: () async {
                              try {
                                await app.b.report('ask:${q.id}', 'محتوى غير مناسب');
                                if (context.mounted) toast(context, 'شكرًا، اتبلغ عن السؤال');
                              } catch (e) {
                                if (context.mounted) toast(context, authErrorAr(e));
                              }
                            },
                            icon: const Icon(Icons.flag_outlined, size: 16, color: C.sub),
                            label: const Text('إبلاغ', style: TextStyle(color: C.sub))),
                      ]),
                    ])),
                    const SizedBox(height: 12),
                    const Text('الردود', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    if (l.isEmpty) const Empty(Icons.chat_bubble_outline, 'لسه مفيش ردود.'),
                    for (final a in l)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Panel(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (a.status != 'approved') const Padding(padding: EdgeInsets.only(bottom: 6), child: Chip2('قيد المراجعة (ظاهر ليكي بس)', C.amber)),
                          Text(a.text, style: const TextStyle(height: 1.6)),
                          const SizedBox(height: 4),
                          Row(children: [
                            Expanded(child: Text('${a.authorName} · ${ago(a.createdAt)}', style: const TextStyle(color: C.sub, fontSize: 12))),
                            MessageButton(a.authorId, a.authorName),
                          ]),
                        ])),
                      ),
                  ]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(children: [
                Expanded(child: TextField(controller: ctl, decoration: const InputDecoration(hintText: 'اكتبي ردك...'))),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: () async {
                      final t = ctl.text.trim();
                      await submitAsk(context, () => app.b.addAnswer(q.id, t), t);
                      ctl.clear();
                    },
                    icon: const Icon(Icons.send)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Admin only (role set by hand in the Firebase console). Approve or hide pending posts.
class AdminReviewScreen extends StatelessWidget {
  const AdminReviewScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مراجعة المحتوى')),
        body: Bg(
          child: SafeArea(
            child: StreamBuilder<List<AskPost>>(
              stream: app.b.watchPendingAsks(),
              builder: (context, snap) {
                final l = snap.data ?? [];
                if (snap.hasError) return const Center(child: Text('مفيش صلاحية مشرفة'));
                if (l.isEmpty) return const Empty(Icons.verified_outlined, 'مفيش حاجة مستنية مراجعة.');
                return ListView(padding: const EdgeInsets.all(18), children: [
                  for (final p in l)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Chip2(p.kind == 'q' ? 'سؤال' : 'رد', C.blue2),
                          const SizedBox(height: 6),
                          Text(p.text, style: const TextStyle(height: 1.6)),
                          Text('${p.authorName} · ${ago(p.createdAt)}', style: const TextStyle(color: C.sub, fontSize: 12)),
                          Row(children: [
                            TextButton(onPressed: () => app.b.setAskStatus(p, 'approved'), child: const Text('وافق', style: TextStyle(color: C.green))),
                            TextButton(onPressed: () => app.b.setAskStatus(p, 'hidden'), child: const Text('اخفي', style: TextStyle(color: C.red))),
                          ]),
                        ]),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ),
      );
}
