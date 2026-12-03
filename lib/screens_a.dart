import 'dart:async';
import 'package:flutter/material.dart';
import 'main.dart';
import 'models.dart';
import 'quick.dart';
import 'prices.dart';
import 'jobs.dart';
import 'guide.dart';
import 'donate.dart';
import 'voice.dart';
import 'chat.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import 'screens_b.dart';
import 'theme.dart';
import 'util.dart';

// ---------------- shared widgets ----------------

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [C.teal, C.blue])),
        child: Text(name.isEmpty ? '؟' : name.characters.first,
            style: TextStyle(fontSize: size * .45, fontWeight: FontWeight.w700)),
      );
}

class ProblemTile extends StatelessWidget {
  final Problem p;
  final bool showStatus;
  const ProblemTile(this.p, {super.key, this.showStatus = true});
  @override
  Widget build(BuildContext context) {
    final cat = catOf(p.category);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: () => openProblem(context, p.id),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: C.blue.withOpacity(.15),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(catIcons[cat.icon], color: C.blue2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 4),
              Text(
                  [cat.label, if (p.area.isNotEmpty) p.area, ago(p.createdAt)].join(' · '),
                  style: const TextStyle(color: C.sub, fontSize: 12)),
            ]),
          ),
          if (showStatus) ...[
            const SizedBox(width: 8),
            Chip2(statusLabels[p.status] ?? '', statusColor(p.status)),
          ],
        ]),
      ),
    );
  }
}

void openProblem(BuildContext c, String id) => Navigator.push(
    c, MaterialPageRoute(builder: (_) => ProblemDetailScreen(pid: id)));

Widget screenScaffold(BuildContext c, String title, Widget body,
        {List<Widget>? actions, Widget? bottom}) =>
    Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Bg(child: SafeArea(child: body)),
      bottomNavigationBar: bottom,
    );

// ---------------- splash ----------------

class SplashScreen extends StatelessWidget {
  final VoidCallback onStart;
  const SplashScreen({super.key, required this.onStart});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(children: [
                const Spacer(flex: 3),
                const Logo(size: 130),
                const SizedBox(height: 14),
                const Text('WASL',
                    style: TextStyle(
                        fontSize: 44, fontWeight: FontWeight.w700, letterSpacing: 3)),
                const SizedBox(height: 6),
                const Text('كل مشكلة وراها وصلة',
                    style: TextStyle(fontSize: 18, color: C.blue2)),
                const SizedBox(height: 22),
                const Text(
                    'منصة بتربطك بالحلول اللي بتحتاجها، من الناس واللي جربوها قبلك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: C.sub, height: 1.6)),
                if (demoMode) ...[
                  const SizedBox(height: 18),
                  const Chip2('وضع تجريبي: بيانات مثال بدون سيرفر', C.amber),
                ],
                const Spacer(flex: 3),
                PrimaryBtn('ابدأ الآن', onTap: onStart),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: onStart,
                  child: const Text.rich(TextSpan(children: [
                    TextSpan(text: 'لديك حساب؟ ', style: TextStyle(color: C.sub)),
                    TextSpan(text: 'تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.w700)),
                  ])),
                ),
                const SizedBox(height: 22),
              ]),
            ),
          ),
        ),
      );
}

// ---------------- auth ----------------

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool signup = false;
  bool busy = false;
  bool hide = true;
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();

  Future<void> submit() async {
    final e = email.text.trim();
    final p = pass.text;
    if (signup && name.text.trim().length < 2) return toast(context, 'اكتب اسمك (حرفين على الأقل)');
    if (!e.contains('@')) return toast(context, 'اكتب بريد إلكتروني صحيح');
    if (p.length < 6) return toast(context, 'كلمة المرور ٦ حروف على الأقل');
    setState(() => busy = true);
    try {
      if (signup) {
        await app.b.signUp(name.text.trim(), e, p);
      } else {
        await app.b.signIn(e, p);
      }
    } catch (err) {
      if (mounted) toast(context, authErrorAr(err));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> google() async {
    setState(() => busy = true);
    try {
      await app.b.signInGoogle();
    } catch (err) {
      final s = err.toString();
      if (mounted && !s.contains('cancel') && !s.contains('closed-by-user')) {
        toast(context, s.contains('operation-not-allowed')
            ? 'الدخول بـ Google لسه متفعلش'
            : authErrorAr(err));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> forgot() async {
    final e = email.text.trim();
    if (!e.contains('@')) return toast(context, 'اكتب بريدك الأول وبعدين اضغط نسيت كلمة المرور');
    try {
      await app.b.resetPassword(e);
      if (mounted) toast(context, 'بعتنا لينك تغيير كلمة المرور على بريدك');
    } catch (err) {
      if (mounted) toast(context, authErrorAr(err));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(children: [
                    const Logo(size: 76),
                    const SizedBox(height: 8),
                    const Text('WASL',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 2)),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(signup ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 16),
                    if (signup) ...[
                      TextField(
                          controller: name,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              hintText: 'الاسم',
                              prefixIcon: Icon(Icons.person_outline, color: C.sub))),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                            hintText: 'البريد الإلكتروني',
                            prefixIcon: Icon(Icons.mail_outline, color: C.sub))),
                    const SizedBox(height: 12),
                    TextField(
                        controller: pass,
                        obscureText: hide,
                        textDirection: TextDirection.ltr,
                        onSubmitted: (_) => submit(),
                        decoration: InputDecoration(
                            hintText: 'كلمة المرور',
                            prefixIcon: const Icon(Icons.lock_outline, color: C.sub),
                            suffixIcon: IconButton(
                                icon: Icon(hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    color: C.sub),
                                onPressed: () => setState(() => hide = !hide)))),
                    const SizedBox(height: 18),
                    PrimaryBtn(signup ? 'إنشاء الحساب' : 'تسجيل الدخول',
                        onTap: submit, busy: busy),
                    const SizedBox(height: 10),
                    const Row(children: [
                      Expanded(child: Divider(color: C.line)),
                      Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('أو', style: TextStyle(color: C.sub))),
                      Expanded(child: Divider(color: C.line)),
                    ]),
                    const SizedBox(height: 14),
                    OutlineBtn('الدخول بحساب Google',
                        leading: const Icon(Icons.g_mobiledata, size: 30),
                        onTap: busy ? null : google),
                    const SizedBox(height: 14),
                    OutlineBtn(signup ? 'عندي حساب بالفعل' : 'إنشاء حساب جديد',
                        onTap: () => setState(() => signup = !signup)),
                    if (!signup)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: TextButton(
                            onPressed: forgot,
                            child: const Text('نسيت كلمة المرور؟', style: TextStyle(color: C.blue2))),
                      ),
                    if (demoMode) ...[
                      const SizedBox(height: 16),
                      const Chip2('وضع تجريبي: أي بريد وكلمة مرور بتدخل', C.amber),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

// ---------------- shell ----------------

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onAdd: () => setState(() => tab = 1)),
      AddScreen(onDone: () {
        setState(() => tab = 0);
        Navigator.push(context, MaterialPageRoute(builder: (_) => const TrackScreen()));
      }),
      const ChatsScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: Bg(child: SafeArea(child: IndexedStack(index: tab, children: pages))),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: C.card,
          indicatorColor: C.blue.withOpacity(.25),
          labelTextStyle: WidgetStateProperty.all(
              const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: C.text)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'إضافة'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'المحادثات'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'المزيد'),
          ],
        ),
      ),
    );
  }
}

// ---------------- home ----------------

class HomeScreen extends StatefulWidget {
  final VoidCallback onAdd;
  const HomeScreen({super.key, required this.onAdd});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String q = '';
  String? cat;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: app,
        builder: (context, _) {
          var list = app.problems.where((p) => cat == null || p.category == cat).toList();
          if (q.trim().isNotEmpty) {
            final qt = tokens(q);
            list = list.where((p) => p.keywords.any(qt.contains) || normalize(p.title).contains(normalize(q.trim()))).toList();
          }
          final tiles = ['gov', 'info', 'community', 'resources'];
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              Row(children: [
                GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                    child: Avatar(app.user?.name ?? '')),
                const Spacer(),
                Stack(clipBehavior: Clip.none, children: [
                  IconButton(
                      icon: const Icon(Icons.notifications_none, size: 28),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotifsScreen()))),
                  if (app.unread > 0)
                    Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle),
                            child: Text('${app.unread}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)))),
                ]),
              ]),
              const SizedBox(height: 6),
              Text('مرحبا، ${app.user?.name ?? ''}',
                  style: const TextStyle(color: C.sub, fontSize: 15)),
              const Text('كيف يمكننا مساعدتك اليوم؟',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              VoiceSearchField(
                onChanged: (v) => setState(() => q = v),
                hint: 'ابحث عن مشكلة أو خدمة أو معلومة...',
              ),
              const SizedBox(height: 14),
              const EmergencyStrip(),
              const SizedBox(height: 14),
              Row(children: [
                for (final k in tiles) ...[
                  Expanded(child: _tile(k)),
                  if (k != tiles.last) const SizedBox(width: 8),
                ]
              ]),
              const SizedBox(height: 14),
              Panel(
                border: C.amber.withOpacity(.6),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickScreen())),
                child: const Row(children: [
                  Icon(Icons.flash_on, color: C.amber, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('حل سريع', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('أرقام طوارئ وخدمات وخرائط ومعلومات لمشاكل شائعة (تأكد من الرقم من الموقع الرسمي)',
                        style: TextStyle(color: C.sub, fontSize: 12, height: 1.5)),
                  ])),
                  Icon(Icons.chevron_left, color: C.sub),
                ]),
              ),
              const SizedBox(height: 10),
              Panel(
                border: C.teal.withOpacity(.6),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GuideScreen())),
                child: const Row(children: [
                  Icon(Icons.menu_book_outlined, color: C.teal, size: 26),
                  SizedBox(width: 12),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('دليل WASL: مشاكل وحلول', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('مشاكل شائعة (اجتماعي، بيئي، تعليم، شغل، خدمات) وخطوات عملية من فريق WASL',
                        style: TextStyle(color: C.sub, fontSize: 12, height: 1.5)),
                  ])),
                  Icon(Icons.chevron_left, color: C.sub),
                ]),
              ),
              const SizedBox(height: 10),
              Panel(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PricesScreen())),
                child: const Row(children: [
                  Icon(Icons.sell_outlined, color: C.blue2, size: 26),
                  SizedBox(width: 12),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('الأسعار', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('دوّر على سعر أي منتج في متاجر مصر', style: TextStyle(color: C.sub, fontSize: 12)),
                  ])),
                  Icon(Icons.chevron_left, color: C.sub),
                ]),
              ),
              const SizedBox(height: 18),
              const Align(
                  alignment: Alignment.centerRight,
                  child: Text('المشكلات الأكثر شيوعا', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              const SizedBox(height: 10),
              for (final e in const [
                ['إجراءات استخراج الوثائق الرسمية', 'وثائق بطاقة', Icons.account_balance],
                ['مشكلة في فاتورة الخدمات', 'فاتورة كهرباء', Icons.receipt_long],
                ['عطل في الأجهزة المنزلية', 'صيانة أجهزة', Icons.build_outlined],
                ['بحث عن فرص عمل', 'شغل', Icons.work_outline],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => e[1] == 'شغل'
                                ? const JobsScreen()
                                : QuickScreen(initialQuery: e[1] as String))),
                    child: Row(children: [
                      Icon(e[2] as IconData, color: C.teal),
                      const SizedBox(width: 12),
                      Expanded(child: Text(e[0] as String, style: const TextStyle(fontWeight: FontWeight.w600))),
                      const Icon(Icons.chevron_left, color: C.sub),
                    ]),
                  ),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: Text(cat == null ? 'أحدث المشكلات' : 'أحدث المشكلات: ${catOf(cat!).label}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                TextButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => SolutionsScreen(initialQuery: q))),
                    child: const Text('الحلول المقترحة', style: TextStyle(color: C.blue2))),
              ]),
              if (app.problemsError != null)
                Empty(Icons.cloud_off, app.problemsError!)
              else if (!app.problemsLoaded)
                const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
              else if (list.isEmpty)
                Column(children: [
                  Empty(Icons.forum_outlined,
                      app.problems.isEmpty ? 'لسه مفيش مشكلات. كوني أول واحدة تضيف مشكلة!' : 'مفيش نتائج للبحث ده'),
                  OutlineBtn('إضافة مشكلة', onTap: widget.onAdd),
                ])
              else
                for (final p in list.take(30)) ProblemTile(p),
            ],
          );
        },
      );

  Widget _tile(String k) {
    final c = catOf(k);
    final sel = cat == k;
    return GestureDetector(
      onTap: () => k == 'resources'
          ? Navigator.push(context, MaterialPageRoute(builder: (_) => const DonateScreen()))
          : setState(() => cat = sel ? null : k),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: sel ? C.blue.withOpacity(.25) : C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? C.blue2 : C.line),
        ),
        child: Column(children: [
          Icon(catIcons[c.icon], color: sel ? C.blue2 : C.text, size: 26),
          const SizedBox(height: 6),
          Text(c.label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, height: 1.3)),
        ]),
      ),
    );
  }
}

// ---------------- add problem ----------------

class AddScreen extends StatefulWidget {
  final VoidCallback onDone;
  const AddScreen({super.key, required this.onDone});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final title = TextEditingController();
  final details = TextEditingController();
  String category = 'gov';
  String? area;
  bool busy = false;
  XFile? photo; // stays on this phone, never uploaded
  String? mapsLink; // approximate (about 1 km), never uploaded

  Future<void> pickPhoto(ImageSource s) async {
    try {
      final x = await ImagePicker().pickImage(source: s, maxWidth: 1600, imageQuality: 80);
      if (x != null) setState(() => photo = x);
    } catch (_) {
      if (mounted) toast(context, 'مقدرتش أفتح الكاميرا أو المعرض');
    }
  }

  Future<void> getLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) toast(context, 'محتاجين إذن الموقع');
        return;
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low));
      final lat = p.latitude.toStringAsFixed(2), lon = p.longitude.toStringAsFixed(2);
      setState(() => mapsLink = 'https://www.google.com/maps?q=$lat,$lon');
    } catch (_) {
      if (mounted) toast(context, 'مقدرتش أحدد الموقع');
    }
  }

  Future<void> shareToAuthority() async {
    final t = title.text.trim();
    if (t.length < 3) return toast(context, 'اكتب عنوان للمشكلة الأول');
    final text = 'بلاغ: $t\n${details.text.trim()}\n${area != null ? 'المحافظة: $area\n' : ''}${mapsLink != null ? 'الموقع التقريبي: $mapsLink\n' : ''}';
    try {
      if (photo != null) {
        await Share.shareXFiles([photo!], text: text);
      } else {
        await Share.share(text);
      }
    } catch (_) {
      if (mounted) toast(context, 'المشاركة مش متاحة هنا');
    }
  }

  Future<void> send() async {
    final t = title.text.trim();
    if (t.length < 3) return toast(context, 'اكتب عنوان للمشكلة (٣ حروف على الأقل)');
    if (t.length > 120) return toast(context, 'العنوان طويل (١٢٠ حرف بحد أقصى)');
    if (details.text.length > 2000) return toast(context, 'التفاصيل طويلة (٢٠٠٠ حرف بحد أقصى)');
    setState(() => busy = true);
    try {
      await app.b.addProblem(
          title: t, details: details.text.trim(), category: category, area: area ?? '');
      title.clear();
      details.clear();
      if (mounted) {
        toast(context, 'اتبعتت مشكلتك، وهتلاقيها في متابعة مشكلاتي');
        widget.onDone();
      }
    } catch (e) {
      if (mounted) toast(context, authErrorAr(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: app,
        builder: (context, _) {
          final sug = suggest(app.problems, '${title.text} ${details.text}',
              category: category, max: 3);
          final qm = matchQuick('${title.text} ${details.text}', max: 2);
          return ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
            const Center(
                child: Text('إضافة مشكلة',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
            const SizedBox(height: 18),
            const Text('ما هي مشكلتك؟', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
                controller: title,
                maxLength: 120,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'عنوان قصير للمشكلة', counterText: '')),
            const SizedBox(height: 10),
            TextField(
                controller: details,
                maxLines: 5,
                maxLength: 2000,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                    hintText: 'اكتب تفاصيل المشكلة هنا... (من غير بيانات شخصية حساسة)',
                    counterText: '')),
            const SizedBox(height: 14),
            const Text('اختر التصنيف', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: category,
              dropdownColor: C.card2,
              items: [
                for (final c in cats)
                  DropdownMenuItem(
                      value: c.key,
                      child: Row(children: [
                        Icon(catIcons[c.icon], size: 20, color: C.blue2),
                        const SizedBox(width: 10),
                        Text(c.label),
                      ]))
              ],
              onChanged: (v) => setState(() => category = v ?? 'gov'),
            ),
            const SizedBox(height: 14),
            const Text('الموقع (اختياري)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              value: area,
              hint: const Text('اختر المحافظة', style: TextStyle(color: C.sub)),
              dropdownColor: C.card2,
              items: [
                const DropdownMenuItem(value: null, child: Text('من غير تحديد')),
                for (final g in governorates) DropdownMenuItem(value: g, child: Text(g)),
              ],
              onChanged: (v) => setState(() => area = v),
            ),
            const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('بنحفظ اسم المحافظة بس، من غير موقع دقيق، للخصوصية.',
                    style: TextStyle(color: C.sub, fontSize: 12))),
            const SizedBox(height: 14),
            const Text('تقرير للجهة المختصة (اختياري)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('الصورة والموقع بيفضلوا على تليفونك ومش بيترفعوا على WASL. بتبعتيهم بنفسك للجهة (واتساب أو إيميل أو تطبيق الجهة).',
                style: TextStyle(color: C.sub, fontSize: 12, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => pickPhoto(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined, size: 18), label: const Text('صورة بالكاميرا')),
              OutlinedButton.icon(onPressed: () => pickPhoto(ImageSource.gallery), icon: const Icon(Icons.image_outlined, size: 18), label: const Text('من المعرض')),
              OutlinedButton.icon(onPressed: getLocation, icon: const Icon(Icons.my_location, size: 18), label: Text(mapsLink == null ? 'موقعي التقريبي' : 'اتحدد الموقع ✓')),
              FilledButton.icon(onPressed: shareToAuthority, icon: const Icon(Icons.send_outlined, size: 18), label: const Text('ابعتي للجهة')),
            ]),
            if (photo != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('الصورة جاهزة للإرسال: ${photo!.name}', style: const TextStyle(color: C.teal, fontSize: 12))),
            const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('البلاغ الرسمي بيتقدم للجهة المختصة بنفسك، WASL مش بيبلغ نيابة عنك.', style: TextStyle(color: C.amber, fontSize: 12))),
            if (qm.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text('حل سريع ممكن يفيدك دلوقتي', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('إرشادات استرشادية من مصادر رسمية، مش كل المشاكل مغطاة.',
                  style: TextStyle(color: C.sub, fontSize: 12)),
              const SizedBox(height: 8),
              for (final m in qm) QuickCardView(m.card),
            ],
            if (sug.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text('ممكن يفيدك: مشكلات اتحلت قبل كده',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('من منشورات المجتمع، مش نصيحة رسمية.',
                  style: TextStyle(color: C.sub, fontSize: 12)),
              const SizedBox(height: 8),
              for (final s in sug) ProblemTile(s.p),
            ],
            const SizedBox(height: 18),
            PrimaryBtn('إرسال المشكلة', onTap: send, busy: busy),
          ]);
        },
      );
}

// ---------------- problem detail ----------------

class ProblemDetailScreen extends StatefulWidget {
  final String pid;
  const ProblemDetailScreen({super.key, required this.pid});
  @override
  State<ProblemDetailScreen> createState() => _ProblemDetailState();
}

class _ProblemDetailState extends State<ProblemDetailScreen> {
  final text = TextEditingController();
  bool busy = false;
  late final Stream<List<Solution>> sols = app.b.watchSolutions(widget.pid);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: app,
        builder: (context, _) {
          final p = app.problem(widget.pid);
          if (p == null) {
            return screenScaffold(context, 'المشكلة', const Empty(Icons.search_off, 'المشكلة دي مش موجودة أو اتمسحت'));
          }
          final mine = p.authorId == app.user?.uid;
          final sug = suggest(app.problems, '${p.title} ${p.details}',
              category: p.category, excludeId: p.id, max: 2);
          return screenScaffold(
            context,
            'تفاصيل المشكلة',
            Column(children: [
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 12), children: [
                  Text(p.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, height: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    Chip2(statusLabels[p.status] ?? '', statusColor(p.status)),
                    Chip2(catOf(p.category).label, C.blue2),
                    if (p.area.isNotEmpty) Chip2(p.area, C.teal),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Avatar(p.authorName, size: 28),
                    const SizedBox(width: 8),
                    Text('${p.authorName} · ${ago(p.createdAt)}',
                        style: const TextStyle(color: C.sub, fontSize: 13)),
                  ]),
                  if (p.details.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Panel(child: Text(p.details, style: const TextStyle(height: 1.7))),
                  ],
                  if (mine) ...[
                    const SizedBox(height: 14),
                    Row(children: [
                      const Text('حالة المشكلة:', style: TextStyle(color: C.sub)),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: p.status,
                        dropdownColor: C.card2,
                        underline: const SizedBox(),
                        items: [
                          for (final e in statusLabels.entries)
                            DropdownMenuItem(value: e.key, child: Text(e.value))
                        ],
                        onChanged: (v) async {
                          if (v != null && v != p.status) {
                            try {
                              await app.b.setStatus(p, v);
                            } catch (e) {
                              if (context.mounted) toast(context, authErrorAr(e));
                            }
                          }
                        },
                      ),
                      const Spacer(),
                      IconButton(
                          tooltip: 'حذف',
                          icon: const Icon(Icons.delete_outline, color: C.red),
                          onPressed: () => _delete(p)),
                    ]),
                  ] else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                          onPressed: () => _report(p),
                          icon: const Icon(Icons.flag_outlined, size: 18, color: C.sub),
                          label: const Text('إبلاغ عن المنشور', style: TextStyle(color: C.sub))),
                    ),
                  ..._quickFor(p),
                  const SizedBox(height: 14),
                  const Text('الحلول والردود',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('الردود من أعضاء المجتمع، مش نصيحة رسمية. اتأكد من الجهة المسؤولة.',
                      style: TextStyle(color: C.sub, fontSize: 12)),
                  const SizedBox(height: 10),
                  StreamBuilder<List<Solution>>(
                    stream: sols,
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
                      }
                      final l = snap.data!;
                      if (l.isEmpty) return const Empty(Icons.lightbulb_outline, 'لسه مفيش حلول. كوني أول واحدة تساعد!');
                      return _RankedSolutions(p: p, list: l);
                    },
                  ),
                  if (sug.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('مشكلات مشابهة اتحلت',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    for (final s in sug) ProblemTile(s.p),
                  ],
                ]),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: const BoxDecoration(color: C.card, border: Border(top: BorderSide(color: C.line))),
                child: Row(children: [
                  Expanded(
                      child: TextField(
                          controller: text,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 1500,
                          decoration: const InputDecoration(
                              hintText: 'اكتب حل أو رد مفيد...', counterText: ''))),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: C.blue),
                      onPressed: busy ? null : () => _send(p),
                      icon: busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send)),
                ]),
              ),
            ]),
          );
        },
      );

  List<Widget> _quickFor(Problem p) {
    final m = matchQuick('${p.title} ${p.details}', max: 2);
    if (m.isEmpty) return [];
    return [
      const SizedBox(height: 14),
      const Text('حل سريع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Text('إرشادات استرشادية من مصادر رسمية.', style: TextStyle(color: C.sub, fontSize: 12)),
      const SizedBox(height: 8),
      for (final x in m) QuickCardView(x.card),
    ];
  }

  Future<void> _send(Problem p) async {
    final t = text.text.trim();
    if (t.length < 3) return toast(context, 'اكتب رد أطول شوية');
    setState(() => busy = true);
    try {
      await app.b.addSolution(p, t);
      text.clear();
    } catch (e) {
      if (mounted) toast(context, authErrorAr(e));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _delete(Problem p) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              backgroundColor: C.card2,
              title: const Text('مسح المشكلة؟'),
              content: const Text('هتتمسح المشكلة نهائيا.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('مسح', style: TextStyle(color: C.red))),
              ],
            ));
    if (ok == true) {
      try {
        await app.b.deleteProblem(p);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) toast(context, authErrorAr(e));
      }
    }
  }

  Future<void> _report(Problem p) async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              backgroundColor: C.card2,
              title: const Text('إبلاغ عن المنشور'),
              content: TextField(controller: ctl, maxLength: 300, decoration: const InputDecoration(hintText: 'السبب (سبام، إساءة، بيانات شخصية...)')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('إرسال')),
              ],
            ));
    if (ok == true && ctl.text.trim().isNotEmpty) {
      try {
        await app.b.report(p.id, ctl.text.trim());
        if (mounted) toast(context, 'شكرا، وصلنا بلاغك');
      } catch (e) {
        if (mounted) toast(context, authErrorAr(e));
      }
    }
  }
}

class _SolutionCard extends StatefulWidget {
  final Problem p;
  final Solution s;
  const _SolutionCard({super.key, required this.p, required this.s});
  @override
  State<_SolutionCard> createState() => _SolutionCardState();
}

class _SolutionCardState extends State<_SolutionCard> {
  late final Stream<int> votes = app.b.watchVotes(widget.p.id, widget.s.id);
  late final Stream<bool> myVote = app.b.watchMyVote(widget.p.id, widget.s.id);
  late final Stream<bool> myDown = app.b.watchMyDown(widget.p.id, widget.s.id);
  late final Stream<int> downs = app.b.watchDowns(widget.p.id, widget.s.id);
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final s = widget.s;
    final accepted = p.acceptedSolutionId == s.id;
    final myUid = app.user?.uid;
    final iAmAuthor = p.authorId == myUid;
    final mine = s.authorId == myUid;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        border: accepted ? C.green : null,
        fill: accepted ? C.green.withOpacity(.08) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Avatar(s.authorName, size: 26),
            const SizedBox(width: 8),
            Expanded(child: Text('${s.authorName} · ${ago(s.createdAt)}', style: const TextStyle(color: C.sub, fontSize: 12))),
            if (accepted) const Chip2('حل مقبول', C.green),
            MessageButton(s.authorId, s.authorName),
          ]),
          const SizedBox(height: 8),
          Text(s.text, style: const TextStyle(height: 1.7)),
          const SizedBox(height: 8),
          Row(children: [
            StreamBuilder<int>(
              stream: votes,
              builder: (c, vs) => StreamBuilder<bool>(
                stream: myVote,
                builder: (c, ms) {
                  final my = ms.data ?? false;
                  return TextButton.icon(
                    onPressed: mine
                        ? null
                        : () async {
                            try {
                              await app.b.toggleVote(p.id, s.id, !my);
                              if (!my) await app.b.toggleDown(p.id, s.id, false);
                            } catch (e) {
                              if (c.mounted) toast(c, authErrorAr(e));
                            }
                          },
                    icon: Icon(my ? Icons.thumb_up : Icons.thumb_up_outlined, size: 18, color: my ? C.blue2 : C.sub),
                    label: Text('مفيد (${vs.data ?? 0})', style: TextStyle(color: my ? C.blue2 : C.sub)),
                  );
                },
              ),
            ),
            StreamBuilder<int>(
              stream: downs,
              builder: (c, ds) => StreamBuilder<bool>(
                stream: myDown,
                builder: (c, ms) {
                  final my = ms.data ?? false;
                  return TextButton.icon(
                    onPressed: mine
                        ? null
                        : () async {
                            try {
                              await app.b.toggleDown(p.id, s.id, !my);
                              if (!my) await app.b.toggleVote(p.id, s.id, false);
                            } catch (e) {
                              if (c.mounted) toast(c, authErrorAr(e));
                            }
                          },
                    icon: Icon(my ? Icons.thumb_down : Icons.thumb_down_outlined, size: 18, color: my ? C.amber : C.sub),
                    label: Text('مش مفيد (${ds.data ?? 0})', style: TextStyle(color: my ? C.amber : C.sub)),
                  );
                },
              ),
            ),
            const Spacer(),
            if (iAmAuthor && !accepted)
              TextButton(
                  onPressed: () async {
                    try {
                      await app.b.accept(p, s);
                    } catch (e) {
                      if (context.mounted) toast(context, authErrorAr(e));
                    }
                  },
                  child: const Text('اقبل الحل', style: TextStyle(color: C.green))),
            if (mine)
              IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: C.sub),
                  onPressed: () => app.b.deleteSolution(p, s)),
          ]),
        ]),
      ),
    );
  }
}

/// Solutions sorted best-first: score = helpful - not helpful (accepted first).
class _RankedSolutions extends StatefulWidget {
  final Problem p;
  final List<Solution> list;
  const _RankedSolutions({required this.p, required this.list});
  @override
  State<_RankedSolutions> createState() => _RankedState();
}

class _RankedState extends State<_RankedSolutions> {
  final Map<String, int> _up = {}, _down = {};
  final Map<String, StreamSubscription> _subs = {};

  void _sync() {
    final ids = widget.list.map((s) => s.id).toSet();
    for (final id in ids) {
      if (_subs.containsKey(id)) continue;
      _subs[id] = app.b.watchVotes(widget.p.id, id).listen((n) {
        if (mounted) setState(() => _up[id] = n);
      });
      _subs['d$id'] = app.b.watchDowns(widget.p.id, id).listen((n) {
        if (mounted) setState(() => _down[id] = n);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _RankedSolutions old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    for (final s in _subs.values) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int score(Solution s) => (_up[s.id] ?? 0) - (_down[s.id] ?? 0);
    final l = [...widget.list];
    l.sort((a, b) {
      final acc = (widget.p.acceptedSolutionId == b.id ? 1 : 0) - (widget.p.acceptedSolutionId == a.id ? 1 : 0);
      if (acc != 0) return acc;
      final sc = score(b).compareTo(score(a));
      return sc != 0 ? sc : a.createdAt.compareTo(b.createdAt);
    });
    return Column(children: [
      if (l.length > 1)
        const Align(
            alignment: Alignment.centerRight,
            child: Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('مرتبة من الأفضل حسب تقييم الناس', style: TextStyle(color: C.sub, fontSize: 11)))),
      for (final s in l) _SolutionCard(key: ValueKey(s.id), p: widget.p, s: s),
    ]);
  }
}
