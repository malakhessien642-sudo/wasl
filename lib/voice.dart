import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'theme.dart';

/// Search box with a mic button (Android speech recognition, Egyptian Arabic).
class VoiceSearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  const VoiceSearchField({super.key, required this.hint, required this.onChanged, this.controller});
  @override
  State<VoiceSearchField> createState() => _VSF();
}

class _VSF extends State<VoiceSearchField> {
  late final TextEditingController ctl = widget.controller ?? TextEditingController();
  final stt = SpeechToText();
  bool listening = false;

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _mic() async {
    if (listening) {
      await stt.stop();
      setState(() => listening = false);
      return;
    }
    final ok = await stt.initialize(onError: (_) {
      if (mounted) setState(() => listening = false);
    });
    if (!ok) {
      if (mounted) toast(context, 'مقدرتش أشغل الميكروفون. اتأكد من الإذن وخدمة الصوت في التليفون.');
      return;
    }
    setState(() => listening = true);
    await stt.listen(
      localeId: 'ar_EG',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (r) {
        ctl.text = r.recognizedWords;
        ctl.selection = TextSelection.collapsed(offset: ctl.text.length);
        widget.onChanged(ctl.text);
        if (r.finalResult && mounted) setState(() => listening = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: ctl,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(Icons.search, color: C.sub),
          suffixIcon: supported
              ? IconButton(
                  tooltip: 'بحث بالصوت',
                  onPressed: _mic,
                  icon: Icon(listening ? Icons.stop_circle : Icons.mic, color: listening ? C.red : C.blue2))
              : null,
        ),
      );
}

/// Text size setting, saved on the phone.
class TextPrefs extends ChangeNotifier {
  static final TextPrefs i = TextPrefs._();
  TextPrefs._();
  double scale = 1.0;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    scale = p.getDouble('textScale') ?? 1.0;
    notifyListeners();
  }

  Future<void> set(double v) async {
    scale = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('textScale', v);
  }
}

class TextSizeScreen extends StatelessWidget {
  const TextSizeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حجم الخط')),
        body: Bg(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: TextPrefs.i,
              builder: (_, __) => ListView(padding: const EdgeInsets.all(18), children: [
                const Text('اختاري حجم الخط المريح ليكي. بيتطبق على التطبيق كله.', style: TextStyle(color: C.sub, height: 1.6)),
                const SizedBox(height: 12),
                for (final o in const [(1.0, 'عادي'), (1.15, 'كبير'), (1.3, 'كبير جدًا')])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      border: TextPrefs.i.scale == o.$1 ? C.blue2 : null,
                      onTap: () => TextPrefs.i.set(o.$1),
                      child: Row(children: [
                        Expanded(child: Text(o.$2)),
                        if (TextPrefs.i.scale == o.$1) const Icon(Icons.check_circle, color: C.blue2),
                      ]),
                    ),
                  ),
                const Panel(child: Text('مثال: الإسعاف 123 · الشرطة 122', style: TextStyle(fontSize: 16))),
                const SizedBox(height: 14),
                const Text('التطبيق أصلًا بألوان داكنة مريحة للعين بالليل.', style: TextStyle(color: C.sub, fontSize: 12)),
              ]),
            ),
          ),
        ),
      );
}
