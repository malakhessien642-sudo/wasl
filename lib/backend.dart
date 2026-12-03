import 'dart:async';
import 'models.dart';
import 'ask.dart';
import 'chat.dart';
import 'util.dart';

abstract class Backend {
  bool get isDemo;
  AppUser? get currentUser;
  Stream<AppUser?> authState();
  Future<void> signUp(String name, String email, String pass);
  Future<void> signIn(String email, String pass);
  Future<void> signInGoogle();
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> updateName(String name);

  Stream<List<Problem>> watchProblems();
  Future<void> addProblem(
      {required String title,
      required String details,
      required String category,
      required String area});
  Future<void> setStatus(Problem p, String status);
  Future<void> deleteProblem(Problem p);

  Stream<List<Solution>> watchSolutions(String pid);
  Future<void> addSolution(Problem p, String text);
  Future<void> accept(Problem p, Solution s);
  Future<void> deleteSolution(Problem p, Solution s);
  Future<Solution?> acceptedSolution(Problem p);

  Stream<int> watchVotes(String pid, String sid);
  Stream<bool> watchMyVote(String pid, String sid);
  Future<void> toggleVote(String pid, String sid, bool on);
  Stream<int> watchDowns(String pid, String sid);
  Stream<bool> watchMyDown(String pid, String sid);
  Future<void> toggleDown(String pid, String sid, bool on);

  Stream<List<Notif>> watchNotifs();
  Future<void> markRead(Notif n);
  Future<void> report(String pid, String reason);

  // Ask the community (everything starts pending until an admin approves it)
  Stream<List<AskPost>> watchAsks();
  Future<void> addAsk(String text);
  Stream<List<AskPost>> watchAnswers(String askId);
  Future<void> addAnswer(String askId, String text);
  Stream<List<AskPost>> watchPendingAsks();
  Future<void> setAskStatus(AskPost p, String status);
  Future<bool> isAdmin();

  // Private 1:1 chat
  Stream<List<ChatInfo>> watchChats();
  Future<String> openChat(String otherUid, String otherName);
  Stream<List<ChatMsg>> watchMessages(String cid);
  Future<void> sendMessage(String cid, String text);
  Future<void> setBlocked(String otherUid, bool on);
  Future<Map<String, int>> stats();
}

/// In-memory backend used when Firebase is not configured. Sample data only.
class LocalBackend implements Backend {
  @override
  bool get isDemo => true;

  final _auth = StreamController<AppUser?>.broadcast();
  final _tick = StreamController<int>.broadcast();
  AppUser? _user;
  final List<Problem> _problems = [];
  final Map<String, List<Solution>> _sols = {};
  final Map<String, Set<String>> _votes = {};
  final Map<String, Set<String>> _downs = {};
  final List<Notif> _notifs = [];
  var _n = 100;

  LocalBackend() {
    final now = DateTime.now();
    Problem mk(String id, String t, String d, String c, String a, String an,
        String st, int mins, {String? acc}) {
      return Problem(
          id: id,
          title: t,
          details: d,
          category: c,
          area: a,
          authorId: 'demo-$an',
          authorName: an,
          status: st,
          createdAt: now.subtract(Duration(minutes: mins)),
          keywords: tokens('$t $d'),
          acceptedSolutionId: acc);
    }

    _problems.addAll([
      mk('d1', 'مشكلة في فاتورة الخدمات', 'الفاتورة جت أعلى من الاستهلاك الفعلي', 'gov',
          'القاهرة', 'أحمد', 'solved', 300, acc: 's1'),
      mk('d2', 'عطل في الأجهزة المنزلية', 'الغسالة بتفصل وسط الغسيل', 'home',
          'الجيزة', 'منى', 'reviewing', 120),
      mk('d3', 'بحث عن فرص عمل', 'خريج جديد وعايز أبدأ مجال البرمجة', 'jobs',
          'الإسكندرية', 'كريم', 'open', 60),
    ]);
    _sols['d1'] = [
      Solution(
          id: 's1',
          text:
              'قدّم شكوى في مركز خدمة العملاء وخد رقم الشكوى، واطلب قراءة عداد جديدة. (بيانات تجريبية)',
          authorId: 'demo-منى',
          authorName: 'منى',
          createdAt: now.subtract(const Duration(minutes: 250)))
    ];
    _votes['d1/s1'] = {'x', 'y'};
    _notifs.add(Notif(
        id: 'n0',
        type: 'system',
        text: 'أهلا بيك في وصلة! ده وضع تجريبي ببيانات مثال.',
        problemId: '',
        read: false,
        createdAt: now));
  }

  void _bump() => _tick.add(_n++);
  Stream<T> _derive<T>(T Function() f) async* {
    yield f();
    await for (final _ in _tick.stream) {
      yield f();
    }
  }

  @override
  AppUser? get currentUser => _user;
  @override
  Stream<AppUser?> authState() async* {
    yield _user;
    yield* _auth.stream;
  }

  @override
  Future<void> signUp(String name, String email, String pass) async {
    if (pass.length < 6) throw 'weak-password';
    _user = AppUser('me', name, email);
    _auth.add(_user);
  }

  @override
  Future<void> signIn(String email, String pass) async {
    _user = AppUser('me', email.split('@').first, email);
    _auth.add(_user);
  }

  @override
  Future<void> signInGoogle() async {
    _user = AppUser('me', 'مستخدم جوجل', 'demo@gmail.com');
    _auth.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _auth.add(null);
  }

  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> updateName(String name) async {
    _user = AppUser('me', name, _user?.email ?? '');
    _auth.add(_user);
  }

  @override
  Stream<List<Problem>> watchProblems() => _derive(() {
        final l = [..._problems];
        l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return l;
      });

  @override
  Future<void> addProblem(
      {required String title,
      required String details,
      required String category,
      required String area}) async {
    _problems.add(Problem(
        id: 'l${_n++}',
        title: title,
        details: details,
        category: category,
        area: area,
        authorId: 'me',
        authorName: _user?.name ?? '',
        status: 'open',
        createdAt: DateTime.now(),
        keywords: tokens('$title $details')));
    _bump();
  }

  void _replace(Problem p, {String? status, String? acc}) {
    final i = _problems.indexWhere((x) => x.id == p.id);
    if (i < 0) return;
    _problems[i] = Problem(
        id: p.id,
        title: p.title,
        details: p.details,
        category: p.category,
        area: p.area,
        authorId: p.authorId,
        authorName: p.authorName,
        status: status ?? p.status,
        createdAt: p.createdAt,
        keywords: p.keywords,
        acceptedSolutionId: acc ?? p.acceptedSolutionId);
    _bump();
  }

  @override
  Future<void> setStatus(Problem p, String status) async =>
      _replace(p, status: status);
  @override
  Future<void> deleteProblem(Problem p) async {
    _problems.removeWhere((x) => x.id == p.id);
    _bump();
  }

  @override
  Stream<List<Solution>> watchSolutions(String pid) =>
      _derive(() => [...(_sols[pid] ?? <Solution>[])]);
  @override
  Future<void> addSolution(Problem p, String text) async {
    (_sols[p.id] ??= []).add(Solution(
        id: 's${_n++}',
        text: text,
        authorId: 'me',
        authorName: _user?.name ?? '',
        createdAt: DateTime.now()));
    _bump();
  }

  @override
  Future<void> accept(Problem p, Solution s) async =>
      _replace(p, status: 'solved', acc: s.id);
  @override
  Future<void> deleteSolution(Problem p, Solution s) async {
    _sols[p.id]?.removeWhere((x) => x.id == s.id);
    _bump();
  }

  @override
  Future<Solution?> acceptedSolution(Problem p) async {
    for (final s in _sols[p.id] ?? <Solution>[]) {
      if (s.id == p.acceptedSolutionId) return s;
    }
    return null;
  }

  @override
  Stream<int> watchVotes(String pid, String sid) =>
      _derive(() => (_votes['$pid/$sid'] ?? {}).length);
  @override
  Stream<bool> watchMyVote(String pid, String sid) =>
      _derive(() => (_votes['$pid/$sid'] ?? {}).contains('me'));
  @override
  Future<void> toggleVote(String pid, String sid, bool on) async {
    final s = (_votes['$pid/$sid'] ??= {});
    on ? s.add('me') : s.remove('me');
    _bump();
  }

  @override
  Stream<int> watchDowns(String pid, String sid) =>
      _derive(() => (_downs['$pid/$sid'] ?? {}).length);
  @override
  Stream<bool> watchMyDown(String pid, String sid) =>
      _derive(() => (_downs['$pid/$sid'] ?? {}).contains('me'));
  @override
  Future<void> toggleDown(String pid, String sid, bool on) async {
    final s = (_downs['$pid/$sid'] ??= {});
    on ? s.add('me') : s.remove('me');
    _bump();
  }

  @override
  Stream<List<Notif>> watchNotifs() => _derive(() => [..._notifs]);
  @override
  Future<void> markRead(Notif n) async {
    final i = _notifs.indexWhere((x) => x.id == n.id);
    if (i >= 0) {
      _notifs[i] = Notif(
          id: n.id,
          type: n.type,
          text: n.text,
          problemId: n.problemId,
          read: true,
          createdAt: n.createdAt);
      _bump();
    }
  }

  @override
  Future<void> report(String pid, String reason) async {}

  final List<AskPost> _asks = [];
  @override
  Stream<List<AskPost>> watchAsks() =>
      _derive(() => _asks.where((a) => a.kind == 'q').toList().reversed.toList());
  @override
  Future<void> addAsk(String text) async {
    _asks.add(AskPost('a${_n++}', 'q', text, 'me', _user?.name ?? '', 'pending', null, DateTime.now()));
    _bump();
  }

  @override
  Stream<List<AskPost>> watchAnswers(String askId) =>
      _derive(() => _asks.where((a) => a.kind == 'a' && a.parentId == askId).toList());
  @override
  Future<void> addAnswer(String askId, String text) async {
    _asks.add(AskPost('a${_n++}', 'a', text, 'me', _user?.name ?? '', 'pending', askId, DateTime.now()));
    _bump();
  }

  @override
  Stream<List<AskPost>> watchPendingAsks() => _derive(() => <AskPost>[]);
  @override
  Future<void> setAskStatus(AskPost p, String status) async {}
  @override
  Future<bool> isAdmin() async => false;

  final Map<String, List<ChatMsg>> _msgs = {};
  final Map<String, ChatInfo> _chats = {};
  @override
  Stream<List<ChatInfo>> watchChats() => _derive(() => _chats.values.toList());
  @override
  Future<String> openChat(String otherUid, String otherName) async {
    final id = 'c_$otherUid';
    _chats.putIfAbsent(id, () => ChatInfo(id, otherUid, otherName, '', DateTime.now()));
    _bump();
    return id;
  }

  @override
  Stream<List<ChatMsg>> watchMessages(String cid) => _derive(() => [...(_msgs[cid] ?? [])]);
  @override
  Future<void> sendMessage(String cid, String text) async {
    (_msgs[cid] ??= []).add(ChatMsg('m${_n++}', 'me', text, DateTime.now()));
    final c = _chats[cid];
    if (c != null) _chats[cid] = ChatInfo(c.id, c.otherUid, c.otherName, text, DateTime.now());
    _bump();
  }

  @override
  Future<void> setBlocked(String otherUid, bool on) async {}
  @override
  Future<Map<String, int>> stats() async => {
        'problems': _problems.length,
        'solved': _problems.where((p) => p.status == 'solved').length,
        'solutions': _sols.values.fold(0, (a, b) => a + b.length),
        'votes': _votes.values.fold(0, (a, b) => a + b.length),
      };
}
