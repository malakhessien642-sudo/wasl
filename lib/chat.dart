import 'package:flutter/material.dart';
import 'main.dart' show app;
import 'ask.dart';
import 'screens_a.dart' show Avatar;
import 'theme.dart';
import 'util.dart';

class ChatInfo {
  final String id, otherUid, otherName, lastText;
  final DateTime lastAt;
  ChatInfo(this.id, this.otherUid, this.otherName, this.lastText, this.lastAt);
}

class ChatMsg {
  final String id, from, text;
  final DateTime at;
  ChatMsg(this.id, this.from, this.text, this.at);
}

const chatNotice =
    'محادثة خاصة بينك وبين شخص واحد. ممنوع تبادل أرقام تليفون أو عناوين أو فلوس أو أي بيانات شخصية. '
    'مفيش صور أو ملفات. لو حد ضايقك اعملي إبلاغ أو حظر. المشرفة ممكن تراجع المحادثة لو اتبلغ عنها.';

/// Opens (or creates) the private chat with [uid]. Chats only start from a user's reply.
Future<void> startChatWith(BuildContext context, String uid, String name) async {
  if (uid == app.user?.uid) return;
  try {
    final id = await app.b.openChat(uid, name);
    if (context.mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(id, uid, name)));
    }
  } catch (e) {
    if (context.mounted) toast(context, authErrorAr(e));
  }
}

class MessageButton extends StatelessWidget {
  final String uid, name;
  const MessageButton(this.uid, this.name, {super.key});
  @override
  Widget build(BuildContext context) => uid == app.user?.uid
      ? const SizedBox.shrink()
      : TextButton.icon(
          onPressed: () => startChatWith(context, uid, name),
          icon: const Icon(Icons.chat_bubble_outline, size: 16, color: C.blue2),
          label: const Text('راسليه', style: TextStyle(color: C.blue2)));
}

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
        child: StreamBuilder<List<ChatInfo>>(
          stream: app.b.watchChats(),
          builder: (context, snap) {
            final l = snap.data ?? [];
            return ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
              const Center(child: Text('المحادثات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              const Text(chatNotice, style: TextStyle(color: C.sub, fontSize: 12, height: 1.6)),
              const SizedBox(height: 6),
              const Text('المحادثة بتبدأ من زرار "راسليه" تحت رد أي عضو. الرسايل بتظهر لما التطبيق يكون مفتوح (مفيش إشعارات والتطبيق مقفول).',
                  style: TextStyle(color: C.amber, fontSize: 12, height: 1.6)),
              const SizedBox(height: 12),
              if (snap.hasError) const Text('مقدرتش أحمل المحادثات', style: TextStyle(color: C.sub)),
              if (snap.hasData && l.isEmpty) const Empty(Icons.chat_bubble_outline, 'مفيش محادثات لسه.'),
              for (final c in l)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(c.id, c.otherUid, c.otherName))),
                    child: Row(children: [
                      Avatar(c.otherName, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.otherName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(c.lastText.isEmpty ? 'ابدأي المحادثة' : c.lastText,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.sub, fontSize: 13)),
                      ])),
                      Text(ago(c.lastAt), style: const TextStyle(color: C.sub, fontSize: 11)),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      );
}

class ChatRoom extends StatefulWidget {
  final String id, otherUid, otherName;
  const ChatRoom(this.id, this.otherUid, this.otherName, {super.key});
  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  final ctl = TextEditingController();
  DateTime? last;

  Future<void> _send() async {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    final bad = askRejectReason(t);
    if (bad != null) return toast(context, bad);
    if (last != null && DateTime.now().difference(last!).inMilliseconds < 1500) {
      return toast(context, 'براحة شوية، استني ثانية');
    }
    last = DateTime.now();
    try {
      await app.b.sendMessage(widget.id, t);
      ctl.clear();
    } catch (e) {
      if (mounted) toast(context, 'مقدرتش أبعت. ممكن المحادثة اتحظرت أو الحساب موقوف.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.otherName),
          actions: [
            PopupMenuButton<String>(
              color: C.card2,
              onSelected: (v) async {
                try {
                  if (v == 'report') {
                    await app.b.report('chat:${widget.id}', 'إبلاغ عن محادثة');
                    if (context.mounted) toast(context, 'شكرًا، اتبلغ عن المحادثة');
                  } else {
                    await app.b.setBlocked(widget.otherUid, v == 'block');
                    if (context.mounted) toast(context, v == 'block' ? 'اتحظر. مش هيقدر يبعتلك' : 'اتشال الحظر');
                  }
                } catch (e) {
                  if (context.mounted) toast(context, authErrorAr(e));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'report', child: Text('إبلاغ')),
                PopupMenuItem(value: 'block', child: Text('حظر')),
                PopupMenuItem(value: 'unblock', child: Text('إلغاء الحظر')),
              ],
            ),
          ],
        ),
        body: Bg(
          child: SafeArea(
            child: Column(children: [
              const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(chatNotice, style: TextStyle(color: C.amber, fontSize: 11, height: 1.5))),
              Expanded(
                child: StreamBuilder<List<ChatMsg>>(
                  stream: app.b.watchMessages(widget.id),
                  builder: (context, snap) {
                    final l = snap.data ?? [];
                    return ListView(reverse: true, padding: const EdgeInsets.all(14), children: [
                      for (final m in l.reversed)
                        Align(
                          alignment: m.from == app.user?.uid ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            constraints: const BoxConstraints(maxWidth: 280),
                            decoration: BoxDecoration(
                                color: m.from == app.user?.uid ? C.blue.withOpacity(.85) : C.card2,
                                borderRadius: BorderRadius.circular(16)),
                            child: Text(m.text, style: const TextStyle(height: 1.5)),
                          ),
                        ),
                    ]);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(children: [
                  Expanded(child: TextField(controller: ctl, maxLength: 500, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'اكتبي رسالة...', counterText: ''))),
                  const SizedBox(width: 8),
                  IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
                ]),
              ),
            ]),
          ),
        ),
      );
}
