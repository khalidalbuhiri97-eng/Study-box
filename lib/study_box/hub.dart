import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'backend.dart';
import 'auth_service.dart';
import 'chat.dart';
import 'remote_config.dart';

String _mimeTypeForName(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'doc' => 'application/msword',
    'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls' => 'application/vnd.ms-excel',
    'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt' => 'application/vnd.ms-powerpoint',
    'pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'mp3' => 'audio/mpeg',
    'mp4' => 'video/mp4',
    _ => 'application/octet-stream',
  };
}

class StudyBoxHubPage extends StatelessWidget {
  const StudyBoxHubPage({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5756D8),
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF6F7FC),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Color(0xFFF6F7FC),
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F2F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE5E7F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5756D8), width: 1.5),
        ),
      ),
    ),
    home: !StudyBoxBackend.isInitialized
      ? const _BackendUnavailablePage()
      : StreamBuilder<AuthState>(
          stream: StudyBoxAuthService.authChanges,
          builder: (_, __) => StudyBoxAuthService.currentUser == null
            ? const _SignInPage()
            : const _ModulesPage(),
        ),
  );
}

class _BackendUnavailablePage extends StatelessWidget {
  const _BackendUnavailablePage();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 54),
            SizedBox(height: 16),
            Text('تعذر الاتصال بخدمات Box',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Text('تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
              textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}
class _SignInPage extends StatefulWidget {
  const _SignInPage();
  @override State<_SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<_SignInPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final username = TextEditingController();
  bool signup = false;
  bool busy = false;
  bool hidePassword = true;
  String? message;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    username.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final normalizedUsername = username.text.trim().toLowerCase();
    if (signup && !RegExp(r'^@[a-z][a-z0-9_]{2,29}$').hasMatch(normalizedUsername)) {
      setState(() => message = 'اسم المستخدم يجب أن يبدأ بـ @ ويتكون من 3 إلى 30 حرفاً إنجليزياً أو رقماً أو _');
      return;
    }
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => message = 'أدخل البريد الإلكتروني وكلمة المرور');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      if (signup) {
        final result = await StudyBoxAuthService.signUp(
          email: email.text,
          password: password.text,
          displayName: name.text,
          username: normalizedUsername,
        );
        if (result.session == null) {
          message = 'تم إنشاء الحساب. تحقق من بريدك ثم سجّل الدخول.';
        }
      } else {
        await StudyBoxAuthService.signIn(email: email.text, password: password.text);
      }
    } on AuthException catch (error) {
      message = error.message;
    } catch (error) {
      message = 'تعذر إكمال العملية: $error';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> resetPassword() async {
    if (email.text.trim().isEmpty) {
      setState(() => message = 'أدخل بريدك الإلكتروني أولاً لإرسال رابط الاستعادة.');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      await StudyBoxBackend.client.auth.resetPasswordForEmail(email.text.trim());
      message = 'إذا كان البريد مسجلاً، فسيصلك رابط إعادة تعيين كلمة المرور.';
    } catch (error) {
      message = 'تعذر إرسال رابط الاستعادة: $error';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            shrinkWrap: true,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF5756D8).withValues(alpha: 0.20),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset('assets/app-icons/box-app-icon.webp'),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Box',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 0.3),
              ),
              const SizedBox(height: 7),
              Text(
                'مساحتك للتواصل والتنظيم في مكان واحد',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF73768A),
                ),
              ),
              const SizedBox(height: 30),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                  side: const BorderSide(color: Color(0xFFE9EAF2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        signup ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        signup ? 'أنشئ حسابك وابدأ باستخدام Box' : 'سجّل الدخول للمتابعة إلى حسابك',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Color(0xFF777A8D)),
                      ),
                      const SizedBox(height: 22),
                      if (signup) ...[
                        TextField(
                          controller: name,
                          textDirection: TextDirection.rtl,
                          decoration: const InputDecoration(
                            labelText: 'الاسم',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 13),
                        TextField(
                          controller: username,
                          autocorrect: false,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'اسم المستخدم الفريد',
                            hintText: '@username',
                            helperText: 'يبدأ بـ @، أحرف إنجليزية وأرقام وشرطة سفلية',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                        ),
                        const SizedBox(height: 13),
                      ],
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: password,
                        obscureText: hidePassword,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: hidePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                            onPressed: () => setState(() => hidePassword = !hidePassword),
                            icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                      ),
                      if (!signup)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: busy ? null : resetPassword,
                            child: const Text('نسيت كلمة المرور؟'),
                          ),
                        ),
                      if (message != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(message!, textAlign: TextAlign.right,
                            style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(signup ? 'إنشاء الحساب' : 'تسجيل الدخول',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: busy ? null : () => setState(() {
                          signup = !signup;
                          message = null;
                        }),
                        child: Text(signup ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'ليس لديك حساب؟ إنشاء حساب جديد'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Box • تواصل، مهام، مواعيد وملفات',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF9295A7)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
enum _Module { tasks, calendar, exams, alerts, files }
class _ModulesPage extends StatefulWidget {
  const _ModulesPage();
  @override State<_ModulesPage> createState()=>_ModulesPageState();
}
class _ModulesPageState extends State<_ModulesPage> {
  _Module module=_Module.tasks;
  bool _isAdmin=false;
  @override void initState(){super.initState();_checkAdmin();}
  Future<void> _checkAdmin() async {
    try {
      final id=StudyBoxAuthService.currentUser!.id;
      final rows=await StudyBoxBackend.client.from('user_roles').select('role').eq('user_id',id);
      if(mounted)setState(()=>_isAdmin=(rows as List).any((r)=>r['role']=='admin'));
    } catch (_) {}
  }
  Future<void> _createAccount() async {
    final email=TextEditingController(), password=TextEditingController(), display=TextEditingController(), username=TextEditingController();
    String role='user';
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,update)=>AlertDialog(
      title:const Text('إنشاء حساب بواسطة المدير'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:display,decoration:const InputDecoration(labelText:'الاسم')),
        TextField(controller:username,autocorrect:false,decoration:const InputDecoration(labelText:'اسم المستخدم',hintText:'@username')),
        TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'البريد الإلكتروني')),
        TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'كلمة مرور (12 حرفاً على الأقل)')),
        DropdownButtonFormField<String>(value:role,decoration:const InputDecoration(labelText:'الصلاحية'),
          items:const [DropdownMenuItem(value:'user',child:Text('مستخدم')),DropdownMenuItem(value:'admin',child:Text('مدير'))],
          onChanged:(v)=>update(()=>role=v??'user')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('إنشاء'))],
    )));
    if(ok==true){
      try{
        await StudyBoxAuthService.provisionAccount(email:email.text,password:password.text,displayName:display.text,username:username.text,role:role);
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم إرسال طلب إنشاء الحساب')));
      }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر إنشاء الحساب: $e')));}
    }
    email.dispose();password.dispose();display.dispose();username.dispose();
  }
  String get title=>const ['المهام','التقويم والمواعيد','الاختبارات','التنبيهات','الملفات'][module.index];
  Future<void> _editRemoteConfig(Map<String, dynamic> current) async {
    final announcement = TextEditingController(
      text: current['announcement']?.toString() ?? '',
    );
    var maintenance = current['maintenance_mode'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('إعدادات النظام المباشرة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وضع الصيانة'),
                  subtitle: const Text('إيقاف دخول المستخدمين مؤقتاً مع إبقاء المدير قادراً على الإدارة'),
                  value: maintenance,
                  onChanged: (value) => updateDialog(() => maintenance = value),
                ),
                TextField(
                  controller: announcement,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'إعلان يظهر لجميع المستخدمين',
                    hintText: 'اتركه فارغاً لإخفاء الإعلان',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حفظ ونشر فوراً'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      final next = <String, dynamic>{
        ...current,
        'maintenance_mode': maintenance,
        'announcement': announcement.text.trim(),
      };
      try {
        await StudyBoxBackend.client.from('box_system_config').update({
          'config_value': next,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'updated_by': StudyBoxAuthService.currentUser!.id,
        }).eq('config_key', 'app');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم نشر إعدادات Box لجميع الأجهزة')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر نشر الإعدادات: $error')),
          );
        }
      }
    }
    announcement.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Map<String, dynamic>>>(
    stream: BoxRemoteConfigService.watchAppConfig(),
    builder: (context, snapshot) {
      final config = BoxRemoteConfigService.decodeAppConfig(
        snapshot.data ?? const [],
      );
      final maintenance = config['maintenance_mode'] == true;
      final announcement = config['announcement']?.toString().trim() ?? '';
      const moduleKeys = ['tasks', 'calendar', 'exams', 'alerts', 'files'];
      final visibleModules = _Module.values
          .where((item) => BoxRemoteConfigService.isModuleEnabled(
                config, moduleKeys[item.index],
              ))
          .toList();
      final activeModule = visibleModules.contains(module)
          ? module
          : (visibleModules.isEmpty ? null : visibleModules.first);
      if (maintenance && !_isAdmin) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.construction_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    config['maintenance_message']?.toString() ??
                        'نعمل على تحسين Box. يرجى المحاولة بعد قليل.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            if (BoxRemoteConfigService.isModuleEnabled(config, 'chat'))
              IconButton(
                tooltip: BoxRemoteConfigService.moduleLabel(
                  config, 'chat', 'المحادثات',
                ),
                icon: const Icon(Icons.forum_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const BoxChatPage()),
                ),
              ),
            if (_isAdmin)
              IconButton(
                tooltip: 'إعدادات النظام المباشرة',
                icon: const Icon(Icons.tune),
                onPressed: () => _editRemoteConfig(config),
              ),
            if (_isAdmin)
              IconButton(
                tooltip: 'إدارة الحسابات',
                icon: const Icon(Icons.admin_panel_settings_outlined),
                onPressed: _createAccount,
              ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await StudyBoxAuthService.signOut();
              },
            ),
          ],
        ),
        body: Column(
          children: [
            if (maintenance)
              MaterialBanner(
                content: const Text('وضع الصيانة مفعّل — يظهر التطبيق للمدير فقط'),
                actions: [
                  TextButton(
                    onPressed: () => _editRemoteConfig(config),
                    child: const Text('الإعدادات'),
                  ),
                ],
              ),
            if (announcement.isNotEmpty)
              Material(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      announcement,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: activeModule == null
                  ? const Center(child: Text('لا توجد وحدات مفعّلة حالياً'))
                  : activeModule == _Module.files
                      ? const _Files()
                      : _Records(module: activeModule),
            ),
          ],
        ),
        bottomNavigationBar: visibleModules.isEmpty
            ? null
            : NavigationBar(
                selectedIndex: activeModule == null
                    ? 0
                    : visibleModules.indexOf(activeModule),
                onDestinationSelected: (i) =>
                    setState(() => module = visibleModules[i]),
                destinations: [
                  for (final item in visibleModules)
                    NavigationDestination(
                      icon: Icon([
                        Icons.checklist,
                        Icons.calendar_month,
                        Icons.quiz_outlined,
                        Icons.notifications_outlined,
                        Icons.folder_outlined,
                      ][item.index]),
                      label: BoxRemoteConfigService.moduleLabel(
                        config,
                        moduleKeys[item.index],
                        const ['المهام', 'التقويم', 'الاختبارات', 'التنبيهات', 'الملفات'][item.index],
                      ),
                    ),
                ],
              ),
      );
    },
  );
}
class _Records extends StatefulWidget {
  const _Records({required this.module}); final _Module module;
  @override State<_Records> createState()=>_RecordsState();
}
class _RecordsState extends State<_Records> {
  String get table=>['tasks','calendar_events','exams','alerts'][widget.module.index];
  String get dateKey=>widget.module==_Module.tasks?'due_at':widget.module==_Module.alerts?'trigger_at':'starts_at';
  Future<List<Map<String,dynamic>>> load() async {
    final rows=await StudyBoxBackend.client.from(table).select().eq('user_id',StudyBoxAuthService.currentUser!.id).order(dateKey,ascending:true);
    return (rows as List).cast<Map<String,dynamic>>();
  }
  Future<void> add() async {
    final title=TextEditingController(), detail=TextEditingController(), subject=TextEditingController();
    DateTime date=DateTime.now().add(const Duration(hours:1)); String priority='normal';
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,update)=>AlertDialog(
      title:Text(['إضافة مهمة','إضافة موعد','جدولة اختبار','إضافة تنبيه'][widget.module.index]),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:title,decoration:const InputDecoration(labelText:'العنوان')),
        if(widget.module==_Module.exams) TextField(controller:subject,decoration:const InputDecoration(labelText:'المادة')),
        TextField(controller:detail,maxLines:3,decoration:const InputDecoration(labelText:'التفاصيل')),
        if(widget.module==_Module.tasks) DropdownButtonFormField(value:priority,decoration:const InputDecoration(labelText:'الأولوية'),items:const[
          DropdownMenuItem(value:'low',child:Text('منخفضة')),DropdownMenuItem(value:'normal',child:Text('عادية')),
          DropdownMenuItem(value:'high',child:Text('عالية')),DropdownMenuItem(value:'urgent',child:Text('عاجلة'))],
          onChanged:(v)=>update(()=>priority=v??'normal')),
        OutlinedButton.icon(icon:const Icon(Icons.event),label:Text(date.toLocal().toString().substring(0,16)),onPressed:()async{
          final day=await showDatePicker(context:c,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2100));
          if(day!=null){final time=await showTimePicker(context:c,initialTime:TimeOfDay.fromDateTime(date));if(time!=null)update(()=>date=DateTime(day.year,day.month,day.day,time.hour,time.minute));}
        }),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))],
    )));
    if(ok==true&&title.text.trim().isNotEmpty){
      final payload=<String,dynamic>{'user_id':StudyBoxAuthService.currentUser!.id,'title':title.text.trim(),dateKey:date.toUtc().toIso8601String(),'timezone':'Asia/Aden'};
      if(detail.text.trim().isNotEmpty)payload[widget.module==_Module.alerts?'body':widget.module==_Module.exams?'notes':'description']=detail.text.trim();
      if(widget.module==_Module.tasks)payload['priority']=priority;
      if(widget.module==_Module.exams&&subject.text.trim().isNotEmpty)payload['subject']=subject.text.trim();
      if(widget.module==_Module.alerts)payload['channel']='push';
      try{await StudyBoxBackend.client.from(table).insert(payload);if(mounted)setState((){});}
      catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر الحفظ: $e')));}
    }
    title.dispose();detail.dispose();subject.dispose();
  }
  Future<void> remove(String id)async{await StudyBoxBackend.client.from(table).delete().eq('id',id);if(mounted)setState((){});}
  Future<void> complete(Map<String,dynamic> row)async{
    final patch=widget.module==_Module.tasks?{'status':'done','completed_at':DateTime.now().toUtc().toIso8601String()}:{'status':'completed'};
    await StudyBoxBackend.client.from(table).update(patch).eq('id',row['id']);if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Scaffold(
    body:FutureBuilder<List<Map<String,dynamic>>>(future:load(),builder:(c,s){
      if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(s.hasError)return Center(child:Text('تعذر تحميل البيانات: ${s.error}'));
      final rows=s.data??[];
      if(rows.isEmpty)return Center(child:Text(['لا توجد مهام بعد','لا توجد مواعيد','لا توجد اختبارات','لا توجد تنبيهات'][widget.module.index]));
      return RefreshIndicator(onRefresh:()async{setState((){});await load();},child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows.length,itemBuilder:(c,i){
        final r=rows[i],done=r['status']=='done'||r['status']=='completed',raw=r['due_at']??r['trigger_at']??r['starts_at'];
        final date=raw==null?null:DateTime.tryParse(raw.toString())?.toLocal();
        return Card(child:ListTile(leading:Icon(done?Icons.check_circle:Icons.event_note),
          title:Text(r['title']?.toString()??''),subtitle:Text([
            if(r['subject']!=null)'المادة: ${r['subject']}',
            if(date!=null)date.toString().substring(0,16),
            if(r['description']!=null)r['description'].toString(),
            if(r['notes']!=null)r['notes'].toString(),
            if(r['body']!=null)r['body'].toString(),
            if(r['priority']!=null)'الأولوية: ${r['priority']}',
          ].join(' • ')),
          trailing:PopupMenuButton<String>(onSelected:(v)=>v=='delete'?remove(r['id'].toString()):complete(r),itemBuilder:(_)=>[
            if(!done&&widget.module!=_Module.alerts&&widget.module!=_Module.calendar)const PopupMenuItem(value:'done',child:Text('إكمال')),
            const PopupMenuItem(value:'delete',child:Text('حذف')),
          ])));
      }));
    }),
    floatingActionButton:FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.add),label:const Text('إضافة')));
}
class _Files extends StatefulWidget {
  const _Files(); @override State<_Files> createState()=>_FilesState();
}
class _FilesState extends State<_Files> {
  Future<List<Map<String,dynamic>>> load()async{
    final r=await StudyBoxBackend.client.from('files').select().eq('user_id',StudyBoxAuthService.currentUser!.id).order('created_at',ascending:false);
    return (r as List).cast<Map<String,dynamic>>();
  }
  Future<void> upload()async{
    final f=await FilePicker.pickFile();
    if(f==null)return;
    try{
      final bytes=await f.readAsBytes();
      final size=f.lengthSync()??await f.length()??bytes.length;
      if(size>50*1024*1024){
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('الحد الأقصى 50 ميجابايت')));
        return;
      }
      final uid=StudyBoxAuthService.currentUser!.id;
      final path='$uid/${DateTime.now().microsecondsSinceEpoch}_${f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'),'_')}';
      final mimeType = _mimeTypeForName(f.name);
      await StudyBoxBackend.client.storage.from('study-box-files').uploadBinary(path,bytes,fileOptions:FileOptions(contentType:mimeType));
      await StudyBoxBackend.client.from('files').insert({'user_id':uid,'file_name':f.name,'object_path':path,'mime_type':mimeType,'size_bytes':size});
      if(mounted)setState((){});
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('فشل رفع الملف: $e')));
    }
  }
  Future<void> open(Map<String,dynamic> row)async{
    final url=await StudyBoxBackend.client.storage.from('study-box-files').createSignedUrl(row['object_path'].toString(),300);
    if(!mounted)return;await showDialog<void>(context:context,builder:(c)=>AlertDialog(title:Text(row['file_name'].toString()),content:SelectableText(url),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إغلاق'))]));
  }
  Future<void> remove(Map<String,dynamic> row)async{
    await StudyBoxBackend.client.storage.from('study-box-files').remove([row['object_path'].toString()]);
    await StudyBoxBackend.client.from('files').delete().eq('id',row['id']);if(mounted)setState((){});
  }
  @override Widget build(BuildContext context)=>Scaffold(body:FutureBuilder<List<Map<String,dynamic>>>(future:load(),builder:(c,s){
    if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return Center(child:Text('تعذر تحميل الملفات: ${s.error}'));
    final rows=s.data??[];if(rows.isEmpty)return Center(child:FilledButton.icon(onPressed:upload,icon:const Icon(Icons.upload),label:const Text('رفع أول ملف')));
    return ListView.builder(itemCount:rows.length,itemBuilder:(c,i){final r=rows[i];return ListTile(leading:const Icon(Icons.insert_drive_file),title:Text(r['file_name'].toString()),subtitle:Text('${((r['size_bytes'] as num?)??0)/1024} KB'),onTap:()=>open(r),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>remove(r)));});
  }),floatingActionButton:FloatingActionButton.extended(onPressed:upload,icon:const Icon(Icons.upload),label:const Text('رفع ملف')));
}
