import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'theme.dart';

class Lang {
  final String ar, code, locale;
  final TranslateLanguage ml;
  const Lang(this.ar, this.code, this.locale, this.ml);
}

const langs = <Lang>[
  Lang('إنجليزي', 'en', 'en_US', TranslateLanguage.english),
  Lang('فرنسي', 'fr', 'fr_FR', TranslateLanguage.french),
  Lang('ألماني', 'de', 'de_DE', TranslateLanguage.german),
  Lang('صيني', 'zh', 'zh_CN', TranslateLanguage.chinese),
  Lang('إسباني', 'es', 'es_ES', TranslateLanguage.spanish),
  Lang('إيطالي', 'it', 'it_IT', TranslateLanguage.italian),
  Lang('روسي', 'ru', 'ru_RU', TranslateLanguage.russian),
  Lang('تركي', 'tr', 'tr_TR', TranslateLanguage.turkish),
  Lang('برتغالي', 'pt', 'pt_PT', TranslateLanguage.portuguese),
  Lang('ياباني', 'ja', 'ja_JP', TranslateLanguage.japanese),
  Lang('كوري', 'ko', 'ko_KR', TranslateLanguage.korean),
  Lang('هولندي', 'nl', 'nl_NL', TranslateLanguage.dutch),
];

class TranslateScreen extends StatefulWidget {
  const TranslateScreen({super.key});
  @override
  State<TranslateScreen> createState() => _TS();
}

class _TS extends State<TranslateScreen> {
  Lang from = langs[0];
  final ctl = TextEditingController();
  String out = '';
  String status = '';
  bool busy = false, listening = false, failed = false;
  final stt = SpeechToText();

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _go() async {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    setState(() { busy = true; failed = false; status = 'بجهز الترجمة... أول مرة لكل لغة بينزل ملف صغير (محتاج إنترنت، وبينزل على الواي فاي أو الداتا)'; out = ''; });
    OnDeviceTranslator? tr;
    try {
      final mm = OnDeviceTranslatorModelManager();
      for (final l in [from.ml, TranslateLanguage.arabic]) {
        if (!await mm.isModelDownloaded(l.bcpCode)) {
          // isWifiRequired defaults to true in the plugin, which stalls forever on mobile data.
          final ok = await mm
              .downloadModel(l.bcpCode, isWifiRequired: false)
              .timeout(const Duration(seconds: 90));
          if (!ok) throw 'download';
        }
      }
      tr = OnDeviceTranslator(sourceLanguage: from.ml, targetLanguage: TranslateLanguage.arabic);
      final r = await tr.translateText(t);
      setState(() { out = r; status = ''; });
    } on TimeoutException {
      setState(() { failed = true; status = 'تحميل اللغة أخد وقت طويل. اتأكد من الإنترنت واضغط "جرب تاني".'; });
    } catch (e) {
      setState(() { failed = true; status = 'الترجمة فشلت. اتأكد من الإنترنت لتحميل اللغة أول مرة (واي فاي أو داتا) واضغط "جرب تاني".'; });
    } finally {
      await tr?.close();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _listen() async {
    if (listening) {
      await stt.stop();
      setState(() => listening = false);
      return;
    }
    final ok = await stt.initialize(onError: (e) {
      if (mounted) setState(() { listening = false; status = 'الميكروفون مش شغال أو مفيش تعرف على الصوت للغة دي.'; });
    });
    if (!ok) {
      setState(() => status = 'مقدرتش أشغل التعرف على الصوت. اتأكد من إذن الميكروفون وخدمة الصوت في التليفون.');
      return;
    }
    setState(() { listening = true; status = 'بسمع... اتكلم دلوقتي'; });
    await stt.listen(
      localeId: from.locale,
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (r) {
        setState(() => ctl.text = r.recognizedWords);
        if (r.finalResult) {
          setState(() { listening = false; status = ''; });
          _go();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مترجم')),
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
              const Text('بيترجم لعربي من لغة تختارها. الترجمة بتتم على تليفونك ومجانًا.',
                  style: TextStyle(color: C.sub, fontSize: 13)),
              const SizedBox(height: 4),
              const Text('ترجمة تقريبية: ممكن تغلط، خصوصًا في العامية والجمل الطويلة. متعتمدش عليها في حاجة مهمة (قانونية أو طبية).',
                  style: TextStyle(color: C.amber, fontSize: 12, height: 1.5)),
              const SizedBox(height: 12),
              if (!supported)
                const Panel(child: Text('المترجم شغال في تطبيق الأندرويد (APK) بس، مش في نسخة الويب.'))
              else ...[
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final l in langs)
                    ChoiceChip(label: Text(l.ar), selected: from == l, onSelected: (_) => setState(() => from = l)),
                ]),
                const SizedBox(height: 12),
                TextField(
                  controller: ctl, minLines: 3, maxLines: 6,
                  decoration: InputDecoration(hintText: 'اكتب الجملة بـ${from.ar} هنا'),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: FilledButton.icon(onPressed: busy ? null : _go, icon: const Icon(Icons.translate), label: const Text('ترجم لعربي'))),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                      onPressed: busy ? null : _listen,
                      icon: Icon(listening ? Icons.stop : Icons.mic),
                      label: Text(listening ? 'وقف' : 'اتكلم')),
                ]),
                if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(status, style: const TextStyle(color: C.sub, fontSize: 12))),
                if (failed && !busy) Padding(padding: const EdgeInsets.only(top: 8), child: Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.icon(onPressed: _go, icon: const Icon(Icons.refresh), label: const Text('جرب تاني')))),
                if (busy) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
                if (out.isNotEmpty) Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Panel(child: SelectableText(out, style: const TextStyle(fontSize: 18, height: 1.7))),
                ),
                const SizedBox(height: 12),
                const Text('الصوت: التعرف على الكلام بيستخدم خدمة الصوت بتاعة التليفون (غالبًا محتاجة إنترنت) والدقة بتقل مع الدوشة واللهجات.',
                    style: TextStyle(color: C.sub, fontSize: 11, height: 1.5)),
              ],
            ]),
          ),
        ),
      );
}
