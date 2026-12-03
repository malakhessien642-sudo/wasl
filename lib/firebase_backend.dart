import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'backend.dart';
import 'models.dart';
import 'ask.dart';
import 'chat.dart';
import 'util.dart';

class FirebaseBackend implements Backend {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  @override
  bool get isDemo => false;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(u.uid, (u.displayName ?? '').isEmpty ? 'مستخدم' : u.displayName!, u.email ?? '');

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> authState() =>
      _auth.userChanges().map(_map);

  Future<void> _ensureUserDoc(String name) async {
    final u = _auth.currentUser!;
    final ref = _db.collection('users').doc(u.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({'name': name, 'createdAt': FieldValue.serverTimestamp()});
    }
  }

  @override
  Future<void> signUp(String name, String email, String pass) async {
    final c = await _auth.createUserWithEmailAndPassword(email: email, password: pass);
    await c.user!.updateDisplayName(name);
    await c.user!.reload();
    await _ensureUserDoc(name);
  }

  @override
  Future<void> signIn(String email, String pass) async {
    final c = await _auth.signInWithEmailAndPassword(email: email, password: pass);
    final n = (c.user?.displayName ?? '').isEmpty ? 'مستخدم' : c.user!.displayName!;
    try {
      await _ensureUserDoc(n);
    } catch (_) {}
  }

  @override
  Future<void> signInGoogle() async {
    final p = GoogleAuthProvider();
    final c = kIsWeb ? await _auth.signInWithPopup(p) : await _auth.signInWithProvider(p);
    final n = (c.user?.displayName ?? '').isEmpty ? 'مستخدم' : c.user!.displayName!;
    try {
      await _ensureUserDoc(n);
    } catch (_) {}
  }

  @override
  Future<void> signOut() => _auth.signOut();
  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> updateName(String name) async {
    await _auth.currentUser!.updateDisplayName(name);
    await _auth.currentUser!.reload();
    await _db.collection('users').doc(_auth.currentUser!.uid).update({'name': name});
  }

  DateTime _ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

  Problem _problem(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Problem(
      id: d.id,
      title: (m['title'] ?? '') as String,
      details: (m['details'] ?? '') as String,
      category: (m['category'] ?? 'other') as String,
      area: (m['area'] ?? '') as String,
      authorId: (m['authorId'] ?? '') as String,
      authorName: (m['authorName'] ?? '') as String,
      status: (m['status'] ?? 'open') as String,
      createdAt: _ts(m['createdAt']),
      keywords: List<String>.from(m['keywords'] ?? const []),
      acceptedSolutionId: m['acceptedSolutionId'] as String?,
    );
  }

  Solution _sol(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Solution(
      id: d.id,
      text: (m['text'] ?? '') as String,
      authorId: (m['authorId'] ?? '') as String,
      authorName: (m['authorName'] ?? '') as String,
      createdAt: _ts(m['createdAt']),
    );
  }

  @override
  Stream<List<Problem>> watchProblems() => _db
      .collection('problems')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(_problem).toList());

  @override
  Future<void> addProblem(
      {required String title,
      required String details,
      required String category,
      required String area}) async {
    final u = _auth.currentUser!;
    final data = <String, dynamic>{
      'title': title,
      'category': category,
      'authorId': u.uid,
      'authorName': currentUser!.name,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'keywords': tokens('$title $details'),
    };
    if (details.isNotEmpty) data['details'] = details;
    if (area.isNotEmpty) data['area'] = area;
    await _db.collection('problems').add(data);
  }

  @override
  Future<void> setStatus(Problem p, String status) => _db
      .collection('problems')
      .doc(p.id)
      .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> deleteProblem(Problem p) =>
      _db.collection('problems').doc(p.id).delete();

  @override
  Stream<List<Solution>> watchSolutions(String pid) => _db
      .collection('problems/$pid/solutions')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map(_sol).toList());

  Future<void> _notify(String toUid, Map<String, dynamic> data) async {
    try {
      await _db.collection('users/$toUid/notifications').add({
        ...data,
        'fromUid': _auth.currentUser!.uid,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  Future<void> addSolution(Problem p, String text) async {
    final u = _auth.currentUser!;
    await _db.collection('problems/${p.id}/solutions').add({
      'text': text,
      'authorId': u.uid,
      'authorName': currentUser!.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (p.authorId != u.uid) {
      await _notify(p.authorId, {
        'type': 'solution',
        'text': 'فيه حل جديد على مشكلتك "${_cut(p.title)}"',
        'problemId': p.id,
      });
    }
  }

  String _cut(String s) => s.length > 60 ? '${s.substring(0, 60)}…' : s;

  @override
  Future<void> accept(Problem p, Solution s) async {
    await _db.collection('problems').doc(p.id).update({
      'status': 'solved',
      'acceptedSolutionId': s.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (s.authorId != _auth.currentUser!.uid) {
      await _notify(s.authorId, {
        'type': 'accepted',
        'text': 'حلك على "${_cut(p.title)}" اتقبل. شكرا لمساعدتك!',
        'problemId': p.id,
        'solutionId': s.id,
      });
    }
  }

  @override
  Future<void> deleteSolution(Problem p, Solution s) =>
      _db.doc('problems/${p.id}/solutions/${s.id}').delete();

  @override
  Future<Solution?> acceptedSolution(Problem p) async {
    final id = p.acceptedSolutionId;
    if (id == null) return null;
    final d = await _db.doc('problems/${p.id}/solutions/$id').get();
    return d.exists ? _sol(d) : null;
  }

  @override
  Stream<int> watchVotes(String pid, String sid) => _db
      .collection('problems/$pid/solutions/$sid/votes')
      .snapshots()
      .map((s) => s.size);

  @override
  Stream<bool> watchMyVote(String pid, String sid) => _db
      .doc('problems/$pid/solutions/$sid/votes/${_auth.currentUser!.uid}')
      .snapshots()
      .map((d) => d.exists);

  @override
  Future<void> toggleVote(String pid, String sid, bool on) {
    final ref = _db
        .doc('problems/$pid/solutions/$sid/votes/${_auth.currentUser!.uid}');
    return on
        ? ref.set({'createdAt': FieldValue.serverTimestamp()})
        : ref.delete();
  }

  @override
  Stream<int> watchDowns(String pid, String sid) => _db
      .collection('problems/$pid/solutions/$sid/unhelpful')
      .snapshots()
      .map((s) => s.size);

  @override
  Stream<bool> watchMyDown(String pid, String sid) => _db
      .doc('problems/$pid/solutions/$sid/unhelpful/${_auth.currentUser!.uid}')
      .snapshots()
      .map((d) => d.exists);

  @override
  Future<void> toggleDown(String pid, String sid, bool on) {
    final ref = _db
        .doc('problems/$pid/solutions/$sid/unhelpful/${_auth.currentUser!.uid}');
    return on
        ? ref.set({'createdAt': FieldValue.serverTimestamp()})
        : ref.delete();
  }

  @override
  Stream<List<Notif>> watchNotifs() => _db
      .collection('users/${_auth.currentUser!.uid}/notifications')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map((d) {
            final m = d.data();
            return Notif(
              id: d.id,
              type: (m['type'] ?? 'system') as String,
              text: (m['text'] ?? '') as String,
              problemId: (m['problemId'] ?? '') as String,
              read: (m['read'] ?? false) as bool,
              createdAt: _ts(m['createdAt']),
            );
          }).toList());

  @override
  Future<void> markRead(Notif n) => _db
      .doc('users/${_auth.currentUser!.uid}/notifications/${n.id}')
      .update({'read': true});

  @override
  Future<void> report(String pid, String reason) =>
      _db.collection('reports').add({
        'problemId': pid,
        'reporter': _auth.currentUser!.uid,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });

  // ---------- ask the community ----------
  AskPost _ask(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return AskPost(
        d.id,
        (m['kind'] ?? 'q') as String,
        (m['text'] ?? '') as String,
        (m['authorId'] ?? '') as String,
        (m['authorName'] ?? '') as String,
        (m['status'] ?? 'pending') as String,
        m['parentId'] as String?,
        (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now());
  }

  /// Merge two query streams (approved ones + my own) without duplicates, oldest/newest sorting by [newestFirst].
  Stream<List<AskPost>> _merge(Query<Map<String, dynamic>> a, Query<Map<String, dynamic>> b, bool newestFirst) {
    late StreamController<List<AskPost>> c;
    List<AskPost> la = [], lb = [];
    final subs = <StreamSubscription>[];
    void emit() {
      final m = <String, AskPost>{for (final p in [...la, ...lb]) p.id: p};
      final l = m.values.toList()
        ..sort((x, y) => newestFirst ? y.createdAt.compareTo(x.createdAt) : x.createdAt.compareTo(y.createdAt));
      c.add(l);
    }

    c = StreamController<List<AskPost>>(
      onListen: () {
        subs.add(a.snapshots().listen((s) { la = s.docs.map(_ask).toList(); emit(); }, onError: c.addError));
        subs.add(b.snapshots().listen((s) { lb = s.docs.map(_ask).toList(); emit(); }, onError: c.addError));
      },
      onCancel: () { for (final s in subs) { s.cancel(); } },
    );
    return c.stream;
  }

  @override
  Stream<List<AskPost>> watchAsks() {
    final col = _db.collection('asks');
    final uid = _auth.currentUser!.uid;
    return _merge(
        col.where('kind', isEqualTo: 'q').where('status', isEqualTo: 'approved'),
        col.where('kind', isEqualTo: 'q').where('authorId', isEqualTo: uid),
        true);
  }

  @override
  Stream<List<AskPost>> watchAnswers(String askId) {
    final col = _db.collection('asks');
    final uid = _auth.currentUser!.uid;
    return _merge(
        col.where('parentId', isEqualTo: askId).where('status', isEqualTo: 'approved'),
        col.where('parentId', isEqualTo: askId).where('authorId', isEqualTo: uid),
        false);
  }

  Future<void> _addAskDoc(String kind, String text, String? parentId) {
    final u = _auth.currentUser!;
    return _db.collection('asks').add({
      'kind': kind,
      'text': text,
      'authorId': u.uid,
      'authorName': currentUser!.name,
      'status': 'pending',
      if (parentId != null) 'parentId': parentId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> addAsk(String text) => _addAskDoc('q', text, null);
  @override
  Future<void> addAnswer(String askId, String text) => _addAskDoc('a', text, askId);

  @override
  Stream<List<AskPost>> watchPendingAsks() => _db
      .collection('asks')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => (s.docs.map(_ask).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt))));

  @override
  Future<void> setAskStatus(AskPost p, String status) async {
    await _db.collection('asks').doc(p.id).update({'status': status, 'reviewedAt': FieldValue.serverTimestamp()});
    if (status == 'approved' && p.authorId != _auth.currentUser!.uid) {
      await _notify(p.authorId, {
        'type': 'approved',
        'text': p.kind == 'q' ? 'سؤالك اتوافق عليه وبقى ظاهر للناس' : 'ردك اتوافق عليه وبقى ظاهر للناس',
        'problemId': p.parentId ?? p.id,
      });
      if (p.kind == 'a' && p.parentId != null) {
        final q = await _db.doc('asks/${p.parentId}').get();
        final qa = q.data()?['authorId'] as String?;
        if (qa != null && qa != p.authorId && qa != _auth.currentUser!.uid) {
          await _notify(qa, {'type': 'approved', 'text': 'فيه رد جديد على سؤالك', 'problemId': p.parentId!});
        }
      }
    }
  }

  @override
  Future<bool> isAdmin() async {
    final d = await _db.doc('users/${_auth.currentUser!.uid}').get();
    return d.exists && d.data()?['role'] == 'admin';
  }

  // ---------- private 1:1 chat ----------
  @override
  Stream<List<ChatInfo>> watchChats() {
    final me = _auth.currentUser!.uid;
    return _db.collection('chats').where('members', arrayContains: me).snapshots().map((s) {
      final l = s.docs.map((d) {
        final m = d.data();
        final members = List<String>.from(m['members'] ?? []);
        final other = members.firstWhere((x) => x != me, orElse: () => me);
        final names = Map<String, dynamic>.from(m['names'] ?? {});
        return ChatInfo(d.id, other, (names[other] ?? 'مستخدم') as String, (m['lastText'] ?? '') as String,
            (m['lastAt'] as Timestamp?)?.toDate() ?? DateTime.now());
      }).toList();
      l.sort((a, b) => b.lastAt.compareTo(a.lastAt));
      return l;
    });
  }

  @override
  Future<String> openChat(String otherUid, String otherName) async {
    final me = _auth.currentUser!.uid;
    final ids = [me, otherUid]..sort();
    final id = ids.join('_');
    final ref = _db.collection('chats').doc(id);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'members': ids,
        'names': {me: currentUser!.name, otherUid: otherName},
        'lastText': '',
        'lastAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return id;
  }

  @override
  Stream<List<ChatMsg>> watchMessages(String cid) => _db
      .collection('chats/$cid/messages')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map((d) {
            final m = d.data();
            return ChatMsg(d.id, (m['from'] ?? '') as String, (m['text'] ?? '') as String,
                (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now());
          }).toList());

  @override
  Future<void> sendMessage(String cid, String text) async {
    final me = _auth.currentUser!.uid;
    await _db.collection('chats/$cid/messages').add({
      'from': me,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await _db.collection('chats').doc(cid).update({
        'lastText': text.length > 80 ? text.substring(0, 80) : text,
        'lastAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  Future<void> setBlocked(String otherUid, bool on) {
    final ref = _db.doc('users/${_auth.currentUser!.uid}/blocked/$otherUid');
    return on ? ref.set({'createdAt': FieldValue.serverTimestamp()}) : ref.delete();
  }

  @override
  Future<Map<String, int>> stats() async {
    Future<int> c(AggregateQuery q) async => (await q.get()).count ?? 0;
    final r = await Future.wait([
      c(_db.collection('problems').count()),
      c(_db.collection('problems').where('status', isEqualTo: 'solved').count()),
      c(_db.collectionGroup('solutions').count()),
      c(_db.collectionGroup('votes').count()),
    ]);
    return {'problems': r[0], 'solved': r[1], 'solutions': r[2], 'votes': r[3]};
  }
}
