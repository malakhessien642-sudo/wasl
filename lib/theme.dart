import 'dart:math' as math;
import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF03171A);
  static const bg2 = Color(0xFF062A2F);
  static const card = Color(0xFF0A3A41);
  static const card2 = Color(0xFF0F4D56);
  static const line = Color(0xFF1B7C86);
  static const blue = Color(0xFF06B6D4);
  static const blue2 = Color(0xFF22D3EE);
  static const teal = Color(0xFF2DD4BF);
  static const green = Color(0xFF34D399);
  static const amber = Color(0xFFF5C26B);
  static const red = Color(0xFFFF6B6B);
  static const text = Color(0xFFE8FBFD);
  static const sub = Color(0xFF9CD3DA);
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.blue,
      secondary: C.teal,
      surface: C.card,
    ),
    textTheme: base.textTheme.apply(
        fontFamily: 'Tajawal', bodyColor: C.text, displayColor: C.text),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Tajawal'),
    appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: C.text)),
    snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating, backgroundColor: C.card2),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      hintStyle: const TextStyle(color: C.sub, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: C.blue2, width: 1.4)),
    ),
  );
}

class Bg extends StatelessWidget {
  final Widget child;
  const Bg({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [C.bg2, C.bg, Color(0xFF040A1E)]),
        ),
        child: child,
      );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? border;
  final Color? fill;
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(14),
      this.onTap,
      this.border,
      this.fill});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill ?? C.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border ?? C.line.withOpacity(.7)),
            ),
            child: child,
          ),
        ),
      );
}

class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final IconData? icon;
  const PrimaryBtn(this.label, {super.key, this.onTap, this.busy = false, this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(27),
            gradient: const LinearGradient(colors: [C.blue, C.blue2]),
            boxShadow: [
              BoxShadow(
                  color: C.blue.withOpacity(.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6))
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(27),
              onTap: busy ? null : onTap,
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        if (icon != null) ...[
                          Icon(icon, size: 20),
                          const SizedBox(width: 8)
                        ],
                        Text(label,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ]),
              ),
            ),
          ),
        ),
      );
}

class OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Widget? leading;
  const OutlineBtn(this.label, {super.key, this.onTap, this.leading});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 50,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
              foregroundColor: C.text,
              side: const BorderSide(color: C.line),
              backgroundColor: C.card,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Text(label,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}

class Chip2 extends StatelessWidget {
  final String text;
  final Color color;
  const Chip2(this.text, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color.withOpacity(.18),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(.5))),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}

Color statusColor(String s) =>
    s == 'solved' ? C.green : (s == 'reviewing' ? C.amber : C.sub);

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 90});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * .78), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shader = const LinearGradient(colors: [C.teal, C.blue2, C.blue])
        .createShader(Rect.fromLTWH(0, 0, w, h));
    final p = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .14
      ..strokeCap = StrokeCap.round;
    // two linked loops (infinity-like knot)
    final path = Path();
    final cx = w / 2, cy = h * .55;
    for (var i = 0; i <= 200; i++) {
      final t = i / 200 * 2 * math.pi;
      final d = 1 + math.sin(t) * math.sin(t);
      final x = cx + (w * .38) * math.cos(t) / d * 1.25;
      final y = cy + (h * .46) * math.sin(t) * math.cos(t) / d * 1.9;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, p);
    canvas.drawCircle(Offset(w * .5, h * .12), w * .07, Paint()..color = C.teal);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const Empty(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 46, color: C.line),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.sub, height: 1.5)),
        ]),
      );
}
