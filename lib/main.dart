import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'voice.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'backend.dart';
import 'firebase_backend.dart';
import 'firebase_options.dart';
import 'models.dart';
import 'screens_a.dart';
import 'theme.dart';

class AppState extends ChangeNotifier {
  final Backend b;
  AppUser? user;
  bool authReady = false;
  List<Problem> problems = [];
  bool problemsLoaded = false;
  String? problemsError;
  List<Notif> notifs = [];
  StreamSubscription? _p, _n;

  AppState(this.b) {
    b.authState().listen(_onAuth, onError: (_) {
      authReady = true;
      notifyListeners();
    });
  }

  void _onAuth(AppUser? u) {
    final changed = u?.uid != user?.uid;
    user = u;
    authReady = true;
    if (changed) {
      _p?.cancel();
      _n?.cancel();
      problems = [];
      notifs = [];
      problemsLoaded = false;
      problemsError = null;
      if (u != null) {
        _p = b.watchProblems().listen((l) {
          problems = l;
          problemsLoaded = true;
          problemsError = null;
          notifyListeners();
        }, onError: (e) {
          problemsError = 'مش قادر أحمّل المشكلات دلوقتي';
          problemsLoaded = true;
          notifyListeners();
        });
        _n = b.watchNotifs().listen((l) {
          notifs = l;
          notifyListeners();
        }, onError: (_) {});
      }
    }
    notifyListeners();
  }

  int get unread => notifs.where((n) => !n.read).length;
  Problem? problem(String id) {
    for (final p in problems) {
      if (p.id == id) return p;
    }
    return null;
  }
}

late AppState app;
late bool demoMode;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Backend b;
  if (firebaseConfigured && !const bool.fromEnvironment('DEMO')) {
    await Firebase.initializeApp(options: currentOptions);
    b = FirebaseBackend();
    demoMode = false;
  } else {
    b = LocalBackend();
    demoMode = true;
  }
  TextPrefs.i.load();
  app = AppState(b);
  runApp(const WaslApp());
}

class WaslApp extends StatelessWidget {
  const WaslApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'WASL',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => ListenableBuilder(
          listenable: TextPrefs.i,
          builder: (_, __) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(TextPrefs.i.scale)),
            child: child!,
          ),
        ),
        home: const Root(),
      );
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  bool started = false;
  @override
  Widget build(BuildContext context) {
    if (!started) return SplashScreen(onStart: () => setState(() => started = true));
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        if (!app.authReady) {
          return const Scaffold(body: Bg(child: Center(child: CircularProgressIndicator())));
        }
        return app.user == null ? const AuthScreen() : const Shell();
      },
    );
  }
}
