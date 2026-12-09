import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/box_backend.dart';

enum _Section { home, chats, library, profile }
enum _RecordKind { tasks, calendar, exams, alerts }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _Section _section = _Section.home;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _DashboardPage(),
      const _ChatsPage(),
      const _LibraryPage(),
      const _ProfilePage(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _section.index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section.index,
        onDestinationSelected: (index) => setState(() => _section = _Section.values[index]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'المحادثات'),
          NavigationDestination(icon: Icon(Icons.folder_open_outlined), selectedIcon: Icon(Icons.folder), label: 'المكتبة'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context) {
    final user = BoxBackend.client.auth.currentUser;
    final name = user?.userMetadata?['name']?.toString().trim();
    final cards = <(String, IconData, _RecordKind)>[
      ('المهام', Icons.task_alt_rounded, _RecordKind.tasks),
      ('التقويم', Icons.calendar_month_rounded, _RecordKind.calendar),
      ('الاختبارات', Icons.quiz_outlined, _RecordKind.exams),
      ('التنبيهات', Icons.notifications_active_outlined, _RecordKind.alerts),
    ];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          sliver: SliverList.list(children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('مساحتك في Box', style: TextStyle(color: Color(0xFF65718F))),
                      const SizedBox(height: 4),
                      Text(name?.isNotEmpty == true ? 'مرحباً، $name' : 'مرحباً بك',
                          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: const Color(0xFF071A4B), borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.all_inbox_rounded, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF123B86), Color(0xFF075BFF)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('كل ما تحتاجه في مكان واحد',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  SizedBox(height: 8),
                  Text('نظّم مهامك، تابع مواعيدك، وتواصل مع مجموعتك الدراسية.',
                      style: TextStyle(color: Colors.white, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('مساحتك الدراسية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cards.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final card = cards[index];
                return _ModuleCard(
                  title: card.$1,
                  icon: card.$2,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => _RecordsPage(kind: card.$3),
                  )),
                );
              },
            ),
            const SizedBox(height: 18),
            const Text('ابدأ من هنا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            const _QuickTip(
              icon: Icons.groups_2_outlined,
              title: 'تواصل مع مجموعتك',
              detail: 'استخدم المحادثات للوصول إلى زملائك ومشاركة الملفات.',
            ),
            const SizedBox(height: 10),
            const _QuickTip(
              icon: Icons.cloud_done_outlined,
              title: 'بياناتك محفوظة',
              detail: 'تتم مزامنة معلوماتك مع حسابك عبر Supabase.',
            ),
          ]),
        ),
      ],
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.title, required this.icon, required this.onTap});
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: const Color(0xFF075BFF), size: 28),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
          ),
        ),
      );
}

class _QuickTip extends StatelessWidget {
  const _QuickTip({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF075BFF), size: 25),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(detail, style: const TextStyle(color: Color(0xFF65718F))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _RecordsPage extends StatefulWidget {
  const _RecordsPage({required this.kind});
  final _RecordKind kind;
  @override
  State<_RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<_RecordsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  String get _table => switch (widget.kind) {
        _RecordKind.tasks => 'tasks',
        _RecordKind.calendar => 'calendar_events',
        _RecordKind.exams => 'exams',
        _RecordKind.alerts => 'alerts',
      };

  String get _title => switch (widget.kind) {
        _RecordKind.tasks => 'المهام',
        _RecordKind.calendar => 'التقويم والمواعيد',
        _RecordKind.exams => 'الاختبارات',
        _RecordKind.alerts => 'التنبيهات',
      };

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final userId = BoxBackend.client.auth.currentUser!.id;
      final sortColumn = widget.kind == _RecordKind.tasks
          ? 'created_at'
          : widget.kind == _RecordKind.alerts
              ? 'trigger_at'
              : 'starts_at';
      final rows = await BoxBackend.client.from(_table).select()
          .eq('user_id', userId)
          .order(sortColumn, ascending: widget.kind != _RecordKind.tasks);
      if (mounted) {
        setState(() => _rows = rows.cast<Map<String, dynamic>>());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _add() async {
    if (widget.kind == _RecordKind.alerts) {
      return;
    }
    final title = TextEditingController();
    final detail = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('إضافة إلى ' + _title),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
                const SizedBox(height: 10),
                TextField(controller: detail, maxLines: 3,
                    decoration: const InputDecoration(labelText: 'التفاصيل (اختياري)')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (date != null) {
                      update(() => selectedDate = date);
                    }
                  },
                  icon: const Icon(Icons.event),
                  label: Text('التاريخ: ' + selectedDate.year.toString() + '/' +
                      selectedDate.month.toString() + '/' + selectedDate.day.toString()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (confirmed != true || title.text.trim().isEmpty) {
      title.dispose();
      detail.dispose();
      return;
    }
    final userId = BoxBackend.client.auth.currentUser!.id;
    final payload = <String, dynamic>{'user_id': userId, 'title': title.text.trim()};
    if (widget.kind == _RecordKind.tasks) {
      payload.addAll({
        'description': detail.text.trim(),
        'due_at': selectedDate.toIso8601String(),
        'status': 'todo',
        'priority': 'normal',
      });
    } else if (widget.kind == _RecordKind.calendar) {
      payload.addAll({
        'description': detail.text.trim(),
        'starts_at': selectedDate.toIso8601String(),
        'timezone': 'Asia/Aden',
      });
    } else {
      payload.addAll({
        'subject': detail.text.trim(),
        'starts_at': selectedDate.toIso8601String(),
        'timezone': 'Asia/Aden',
        'status': 'scheduled',
      });
    }
    title.dispose();
    detail.dispose();
    try {
      await BoxBackend.client.from(_table).insert(payload);
      await _load();
    } catch (error) {
      if (mounted) {
        _notify('تعذر الحفظ: ' + error.toString());
      }
    }
  }

  Future<void> _toggleTask(Map<String, dynamic> row) async {
    final done = row['status'] == 'done';
    try {
      await BoxBackend.client.from('tasks').update({
        'status': done ? 'todo' : 'done',
        'completed_at': done ? null : DateTime.now().toIso8601String(),
      }).eq('id', row['id'].toString());
      await _load();
    } catch (error) {
      if (mounted) {
        _notify('تعذر تحديث المهمة: ' + error.toString());
      }
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    try {
      await BoxBackend.client.from(_table).delete().eq('id', row['id'].toString());
      await _load();
    } catch (error) {
      if (mounted) {
        _notify('تعذر الحذف: ' + error.toString());
      }
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = widget.kind != _RecordKind.alerts;
    return Scaffold(
      appBar: AppBar(title: Text(_title), actions: [
        IconButton(onPressed: _load, tooltip: 'تحديث', icon: const Icon(Icons.refresh)),
      ]),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.add), label: const Text('إضافة'))
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : _rows.isEmpty
                  ? const _EmptyState(message: 'لا توجد عناصر بعد')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 9),
                        itemBuilder: (context, index) {
                          final row = _rows[index];
                          final subtitle = switch (widget.kind) {
                            _RecordKind.tasks => (row['status'] == 'done' ? 'مكتملة' : 'قيد المتابعة') +
                                ' • ' + (row['description'] ?? '').toString(),
                            _RecordKind.calendar => (row['starts_at'] ?? '').toString() +
                                ' • ' + (row['description'] ?? '').toString(),
                            _RecordKind.exams => (row['starts_at'] ?? '').toString() +
                                ' • ' + (row['subject'] ?? '').toString(),
                            _RecordKind.alerts => (row['trigger_at'] ?? '').toString() +
                                ' • ' + (row['body'] ?? '').toString(),
                          };
                          return Card(
                            child: ListTile(
                              leading: widget.kind == _RecordKind.tasks
                                  ? Checkbox(value: row['status'] == 'done',
                                      onChanged: (_) => _toggleTask(row))
                                  : Icon(switch (widget.kind) {
                                      _RecordKind.calendar => Icons.event_outlined,
                                      _RecordKind.exams => Icons.quiz_outlined,
                                      _RecordKind.alerts => Icons.notifications_outlined,
                                      _RecordKind.tasks => Icons.task_alt,
                                    }, color: const Color(0xFF075BFF)),
                              title: Text(row['title']?.toString() ?? 'بدون عنوان',
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: IconButton(
                                tooltip: 'حذف',
                                onPressed: () => _delete(row),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _ChatsPage extends StatefulWidget {
  const _ChatsPage();
  @override
  State<_ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<_ChatsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = BoxBackend.client;
      final userId = db.auth.currentUser!.id;
      final memberships = await db.from('box_conversation_members')
          .select('conversation_id').eq('user_id', userId);
      final ids = memberships.map((item) => item['conversation_id'].toString()).toList();
      final rows = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : (await db.from('box_conversations').select()
              .inFilter('id', ids).eq('is_archived', false)
              .order('last_message_at', ascending: false)).cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() => _rows = rows);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _newChat() async {
    final controller = TextEditingController();
    final username = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بدء محادثة'),
        content: TextField(controller: controller, textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: '@username')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('بحث')),
        ],
      ),
    );
    controller.dispose();
    if (username == null || username.trim().length < 3) {
      return;
    }
    try {
      final db = BoxBackend.client;
      final matches = await db.rpc<List<dynamic>>('search_profiles_by_username', params: {
        'search_prefix': username.startsWith('@') ? username : '@' + username,
      });
      final profiles = matches.cast<Map<String, dynamic>>();
      final currentId = db.auth.currentUser!.id;
      Map<String, dynamic>? target;
      for (final profile in profiles) {
        if (profile['user_id'] != currentId) {
          target = profile;
          break;
        }
      }
      if (target == null) {
        if (mounted) {
          _notify('لم يتم العثور على مستخدم بهذا الاسم.');
        }
        return;
      }
      final conversationId = await db.rpc<String>('box_create_conversation', params: {
        'p_kind': 'direct',
        'p_title': null,
        'p_member_ids': [target['user_id']],
      });
      await _load();
      if (!mounted) {
        return;
      }
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => _ChatThreadPage(
          conversationId: conversationId.toString(),
          title: target?['display_name']?.toString() ?? target?['username']?.toString() ?? 'محادثة',
        ),
      ));
    } catch (error) {
      if (mounted) {
        _notify('تعذر بدء المحادثة: ' + error.toString());
      }
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('المحادثات', style: TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            IconButton(onPressed: _newChat, tooltip: 'محادثة جديدة', icon: const Icon(Icons.add_comment_outlined)),
            IconButton(onPressed: _load, tooltip: 'تحديث', icon: const Icon(Icons.refresh)),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _load)
                : _rows.isEmpty
                    ? const _EmptyState(message: 'لا توجد محادثات. ابدأ محادثة جديدة من زر الإضافة.')
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final row = _rows[index];
                            final title = row['title']?.toString() ??
                                (row['kind'] == 'direct' ? 'محادثة خاصة' : 'محادثة');
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE8EFFF),
                                  child: Icon(Icons.forum_outlined, color: Color(0xFF075BFF)),
                                ),
                                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                                subtitle: Text(row['kind'] == 'channel'
                                    ? 'قناة'
                                    : row['kind'] == 'group' ? 'مجموعة' : 'محادثة خاصة'),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => _ChatThreadPage(
                                    conversationId: row['id'].toString(), title: title,
                                  ),
                                )),
                              ),
                            );
                          },
                        ),
                      ),
      );
}

class _ChatThreadPage extends StatefulWidget {
  const _ChatThreadPage({required this.conversationId, required this.title});
  final String conversationId;
  final String title;
  @override
  State<_ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<_ChatThreadPage> {
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _message.text.trim();
    if (body.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);
    try {
      await BoxBackend.client.from('box_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': BoxBackend.client.auth.currentUser!.id,
        'body': body,
        'message_type': 'text',
      });
      _message.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الرسالة: ' + error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messageStream = BoxBackend.client.from('box_messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.conversationId)
        .order('created_at');
    final userId = BoxBackend.client.auth.currentUser!.id;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: messageStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _ErrorState(message: snapshot.error.toString(), onRetry: () => setState(() {}));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                if (messages.isEmpty) {
                  return const _EmptyState(message: 'ابدأ المحادثة برسالة جديدة');
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final mine = message['sender_id'] == userId;
                    return Align(
                      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 310),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: mine ? const Color(0xFFE5EDFF) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(message['body']?.toString() ?? ''),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(child: TextField(
                    controller: _message, minLines: 1, maxLines: 4,
                    decoration: const InputDecoration(hintText: 'اكتب رسالة...'),
                  )),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryPage extends StatefulWidget {
  const _LibraryPage();
  @override
  State<_LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<_LibraryPage> {
  List<Map<String, dynamic>> _files = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final userId = BoxBackend.client.auth.currentUser!.id;
      final rows = await BoxBackend.client.from('files').select()
          .eq('user_id', userId).order('created_at', ascending: false);
      if (mounted) {
        setState(() => _files = rows.cast<Map<String, dynamic>>());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _upload() async {
    setState(() => _uploading = true);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      final fileLength = await file.length();
      if (fileLength == null) {
        throw StateError('تعذر تحديد حجم الملف.');
      }
      if (fileLength > 50 * 1024 * 1024) {
        throw StateError('الحد الأقصى لحجم الملف 50 ميجابايت.');
      }
      final userId = BoxBackend.client.auth.currentUser!.id;
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = userId + '/' + DateTime.now().microsecondsSinceEpoch.toString() + '_' + safeName;
      await BoxBackend.client.storage.from('study-box-files').uploadBinary(path, bytes);
      await BoxBackend.client.from('files').insert({
        'user_id': userId,
        'file_name': file.name,
        'object_path': path,
        'mime_type': _mimeFor(file.extension),
        'size_bytes': fileLength,
        'library_category': 'lecture',
        'is_public': false,
      });
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر رفع الملف: ' + error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  String? _mimeFor(String? extension) => switch ((extension ?? '').toLowerCase()) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        'webp' => 'image/webp',
        'doc' => 'application/msword',
        'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'xls' => 'application/vnd.ms-excel',
        'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        _ => null,
      };

  Future<void> _open(Map<String, dynamic> file) async {
    try {
      final url = await BoxBackend.client.storage.from('study-box-files')
          .createSignedUrl(file['object_path'].toString(), 3600);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الملف: ' + error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المكتبة', style: TextStyle(fontWeight: FontWeight.w900)),
            actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _uploading ? null : _upload,
          icon: _uploading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.upload_file),
          label: const Text('رفع ملف'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _load)
                : _files.isEmpty
                    ? const _EmptyState(message: 'مكتبتك فارغة. ارفع أول ملف لحفظه في حسابك.')
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                          itemCount: _files.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final file = _files[index];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.insert_drive_file_outlined, color: Color(0xFF075BFF)),
                                title: Text(file['file_name']?.toString() ?? 'ملف',
                                    maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                subtitle: Text((file['size_bytes'] ?? 0).toString() + ' بايت'),
                                trailing: const Icon(Icons.open_in_new),
                                onTap: () => _open(file),
                              ),
                            );
                          },
                        ),
                      ),
      );
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  @override
  Widget build(BuildContext context) {
    final user = BoxBackend.client.auth.currentUser!;
    final displayName = user.userMetadata?['name']?.toString();
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي', style: TextStyle(fontWeight: FontWeight.w900))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 34,
                    backgroundColor: Color(0xFFE6EDFF),
                    child: Icon(Icons.person, color: Color(0xFF075BFF), size: 36),
                  ),
                  const SizedBox(height: 12),
                  Text(displayName?.isNotEmpty == true ? displayName! : 'مستخدم Box',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(user.email ?? '', style: const TextStyle(color: Color(0xFF65718F))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Color(0xFFB3261E)),
              title: const Text('تسجيل الخروج'),
              onTap: () async => BoxBackend.client.auth.signOut(),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inbox_outlined, size: 46, color: Color(0xFF8290B2)),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF65718F))),
            ],
          ),
        ),
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 42, color: Color(0xFFB3261E)),
              const SizedBox(height: 12),
              const Text('تعذر تحميل البيانات',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 14),
              OutlinedButton.icon(onPressed: onRetry,
                  icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
            ],
          ),
        ),
      );
}
