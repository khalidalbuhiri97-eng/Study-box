import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'backend.dart';
import 'auth_service.dart';
import 'chat.dart';

const bool _phaseOnePreview = bool.fromEnvironment(
  'BOX_PHASE_ONE_PREVIEW',
  defaultValue: false,
);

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
  const StudyBoxHubPage({super.key, required this.backendInitialization});
  final Future<void> backendInitialization;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: BoxThemeController.mode,
    builder: (context, mode, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      themeMode: mode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF075BFF), brightness: Brightness.light).copyWith(
          primary: const Color(0xFF075BFF),
          secondary: const Color(0xFF08BCEB),
          tertiary: const Color(0xFF08BCEB),
          surface: const Color(0xFFF9FAFF),
        ),
        scaffoldBackgroundColor: const Color(0xFFF0F4FF),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFFF7F9FF),
          foregroundColor: Color(0xFF101B3B),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white.withValues(alpha: 0.94),
          elevation: 2,
          shadowColor: const Color(0xFF355DCC).withValues(alpha: 0.10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFDCE5FF)),
          ),
          margin: EdgeInsets.zero,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE3EBFF),
          elevation: 8,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? const Color(0xFF075BFF) : const Color(0xFF626D91),
          )),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF075BFF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
            elevation: 2,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFF3F6FF),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: Color(0xFFCBD6FA), width: 1.2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: Color(0xFF075BFF), width: 1.8)),
          labelStyle: const TextStyle(color: Color(0xFF59658E), fontWeight: FontWeight.w600),
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFFDCE5FF), thickness: 1),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3B82FF), brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0C1228),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF111B39), foregroundColor: Colors.white),
        cardTheme: CardThemeData(
          color: const Color(0xFF172344),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFF2B3D69))),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF111B39),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      home: FutureBuilder<void>(
        future: backendInitialization,
        builder: (context, snapshot) {
          // Keep the native sign-in form visible while Supabase initializes.
          // The form already handles unavailable-backend errors without changing its UI.
          if (snapshot.connectionState != ConnectionState.done ||
              !StudyBoxBackend.isInitialized) {
            return const _SignInPage();
          }
          return StreamBuilder<AuthState>(
            stream: StudyBoxAuthService.authChanges,
            builder: (_, __) => StudyBoxAuthService.currentUser == null
              ? const _SignInPage()
              : (_phaseOnePreview ? const _PhaseOneHomePage() : const _ModulesPage()),
          );
        },
      ),
    ),
  );
}
class _StartingPage extends StatelessWidget {
  const _StartingPage();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Color(0xFFF5F8FC),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(height: 16),
          Text('جارٍ تشغيل Box', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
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
    if (!StudyBoxBackend.isInitialized) {
      setState(() => message = 'خدمات الدخول لم تجهز بعد. تحقق من الاتصال ثم أعد المحاولة.');
      return;
    }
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
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDBE8FF), Color(0xFFF9FAFF), Color(0xFFDDEBFF)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(top: -100, left: -80, child: _BrandOrb(size: 250, color: Color(0xFF087BFF))),
          const Positioned(top: 120, right: -105, child: _BrandOrb(size: 230, color: Color(0xFF55CFFF))),
          const Positioned(bottom: -130, left: -70, child: _BrandOrb(size: 270, color: Color(0xFF087BFF))),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 56
                        ? constraints.maxHeight - 56
                        : 0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF06194D), Color(0xFF020A27), Color(0xFF111A65)],
                    ),
                    border: Border.all(color: const Color(0xFF9AB9FF), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF075BFF).withValues(alpha: 0.28),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.35, 0, 0, 0, 0,
                      0, 1, 0, 0, 0,
                      0, 0, 1, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
                    child: Image.asset('assets/images/box_logo.jpg', fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Box',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 0.3),
              ),
              const SizedBox(height: 7),
              Text(
                'مساحتك للتواصل والتنظيم في مكان واحد',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF56648F),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(34),
                  side: const BorderSide(color: Color(0xFFFFFFFF), width: 1.6),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        signup ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        signup ? 'أنشئ حسابك وابدأ باستخدام Box' : 'سجّل الدخول للمتابعة إلى حسابك',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Color(0xFF59658E), fontSize: 15),
                      ),
                      const SizedBox(height: 22),
                      if (signup) ...[
                        SizedBox(
                          height: 56,
                          child: TextField(
                            controller: name,
                            enabled: true,
                            readOnly: false,
                            cursorColor: const Color(0xFF075BFF),
                            style: const TextStyle(color: Color(0xFF172344), fontSize: 16),
                            expands: false,
                            textDirection: TextDirection.rtl,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: Color(0xFFF3F6FF),
                              isDense: false,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFCBD6FA), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF075BFF), width: 2)),
                              labelText: 'الاسم',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        SizedBox(
                          height: 56,
                          child: TextField(
                            controller: username,
                            enabled: true,
                            readOnly: false,
                            cursorColor: const Color(0xFF075BFF),
                            style: const TextStyle(color: Color(0xFF172344), fontSize: 16),
                            expands: false,
                            autocorrect: false,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: Color(0xFFF3F6FF),
                              isDense: false,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFCBD6FA), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF075BFF), width: 2)),
                              labelText: 'اسم المستخدم الفريد',
                              hintText: '@username',
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'يبدأ بـ @، أحرف إنجليزية وأرقام وشرطة سفلية',
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 11, color: Color(0xFF59658E)),
                          ),
                        ),
                        const SizedBox(height: 9),
                      ],
                      SizedBox(
                        height: 56,
                        child: TextField(
                          controller: email,
                            enabled: true,
                            readOnly: false,
                            cursorColor: const Color(0xFF075BFF),
                            style: const TextStyle(color: Color(0xFF172344), fontSize: 16),
                            expands: false,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: Color(0xFFF3F6FF),
                            isDense: false,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFCBD6FA), width: 1.2)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF075BFF), width: 2)),
                            labelText: 'البريد الإلكتروني',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      SizedBox(
                        height: 56,
                        child: TextField(
                          controller: password,
                            enabled: true,
                            readOnly: false,
                            cursorColor: const Color(0xFF075BFF),
                            style: const TextStyle(color: Color(0xFF172344), fontSize: 16),
                            expands: false,
                          obscureText: hidePassword,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Color(0xFFF3F6FF),
                            isDense: false,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFCBD6FA), width: 1.2)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF075BFF), width: 2)),
                            labelText: 'كلمة المرور',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: hidePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                              onPressed: () => setState(() => hidePassword = !hidePassword),
                              icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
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
                        height: 62,
                        child: FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(signup ? 'إنشاء الحساب' : 'تسجيل الدخول',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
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
                style: TextStyle(fontSize: 13, color: Color(0xFF59658E)),
              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BrandOrb extends StatelessWidget {
  const _BrandOrb({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)]),
      ),
    ),
  );
}

enum _Module { tasks, calendar, exams, alerts, files }
enum _PortalTab { home, chats, schedule, files, alerts }

class BoxThemeController {
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);
}

class _ModulesPage extends StatefulWidget {
  const _ModulesPage();
  @override State<_ModulesPage> createState()=>_ModulesPageState();
}
class _ModulesPageState extends State<_ModulesPage> {
  _PortalTab tab=_PortalTab.home;
  bool admin=false,representative=false,loading=true;
  String? batchId,batchName,batchDepartment,displayName,username;
  int unread=0;
  Map<String,dynamic> prefs={};
  String previewRole='auto';
  RealtimeChannel? alertsChannel;
  @override void initState(){super.initState();loadIdentity();final uid=StudyBoxAuthService.currentUser!.id;alertsChannel=StudyBoxBackend.client.channel('box-alerts-'+uid).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'alerts',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'user_id',value:uid),callback:(_)=>loadIdentity()).subscribe();}
  @override void dispose(){alertsChannel?.unsubscribe();super.dispose();}
  Future<void> loadIdentity()async{
    try{
      final db=StudyBoxBackend.client,uid=StudyBoxAuthService.currentUser!.id;
      final p=await db.from('profiles').select().eq('user_id',uid).maybeSingle();
      final roles=await db.from('user_roles').select('role').eq('user_id',uid);
      final members=await db.from('student_batch_members').select('batch_id,member_role,student_batches(id,name,department,cohort)').eq('user_id',uid).limit(1);
      final alerts=await db.from('alerts').select('id').eq('user_id',uid).isFilter('read_at',null);
      final m=(members as List).isEmpty?null:(members as List).first;
      final b=m==null?null:m['student_batches'];
      if(!mounted)return;
      setState((){
        displayName=p?['display_name']?.toString();username=p?['username']?.toString();
        prefs=Map<String,dynamic>.from(p?['notification_preferences'] as Map? ?? {});
        admin=(roles as List).any((r)=>r['role']=='admin');
        representative=m?['member_role']=='representative';
        batchId=m?['batch_id']?.toString();batchName=b?['name']?.toString();batchDepartment=b?['department']?.toString();
        unread=(alerts as List).length;loading=false;
        final tm=p?['theme_mode']?.toString()??'light';
        BoxThemeController.mode.value=tm=='dark'?ThemeMode.dark:tm=='system'?ThemeMode.system:ThemeMode.light;
      });
    }catch(_){if(mounted)setState(()=>loading=false);}
  }
  String get title=>const ['الرئيسية','القنوات والمجموعات','الجداول والمواعيد','الملفات','التنبيهات'][tab.index];
  String get roleLabel=>!kDebugMode||previewRole=='auto'?(admin?'مدير':representative?'مندوب الدفعة':'عضو'):'معاينة: '+({'student':'طالب','representative':'مندوب الدفعة','admin':'مدير'}[previewRole]??'الدور الفعلي');
  void go(_PortalTab t){Navigator.maybePop(context);setState(()=>tab=t);}
  Future<void> openSettings()async{
    await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>_BoxSettingsPage(name:displayName??'',prefs:prefs,onSaved:(n,p,m){setState((){displayName=n;prefs=p;});BoxThemeController.mode.value=m;})));
    loadIdentity();
  }
  Future<void> openAdmin()async{await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const _BoxAdminPage()));loadIdentity();}
  Widget page()=>switch(tab){
    _PortalTab.home=>_StudentDashboard(batchId:batchId,batchName:batchName,name:displayName??'',canManage:admin||representative,onLibrary:()=>setState(()=>tab=_PortalTab.files),onSchedule:()=>setState(()=>tab=_PortalTab.schedule),onChats:()=>setState(()=>tab=_PortalTab.chats)),
    _PortalTab.chats=>const BoxChatPage(),
    _PortalTab.schedule=>_BatchSchedulePage(batchId:batchId,batchName:batchName,canManage:admin||representative),
    _PortalTab.files=>_Files(batchId:batchId,batchName:batchName,canManage:admin||representative,canPublishPublic:admin),
    _PortalTab.alerts=>_StudentAlertsPage(onRead:loadIdentity),
  };
  @override Widget build(BuildContext context){
    if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    return Directionality(textDirection:TextDirection.rtl,child:Scaffold(
      appBar:AppBar(
        leading:Builder(builder:(c)=>IconButton(tooltip:'القائمة',icon:const Icon(Icons.menu_rounded),onPressed:()=>Scaffold.of(c).openDrawer())),
        title:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),
          Text(batchName==null?'مساحة Box':batchName!+(batchDepartment?.isNotEmpty==true?' • '+batchDepartment! :''),style:TextStyle(fontSize:11,color:Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
        actions:[
          IconButton(tooltip:'التنبيهات',onPressed:()=>go(_PortalTab.alerts),icon:Badge(isLabelVisible:unread>0,label:Text(unread>99?'99+':unread.toString()),child:const Icon(Icons.notifications_none_rounded))),
          IconButton(tooltip:'الإعدادات',onPressed:openSettings,icon:const Icon(Icons.settings_outlined)),
        ],
      ),
      drawer:Drawer(child:SafeArea(child:Column(children:[
        Container(width:double.infinity,padding:const EdgeInsets.all(20),decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0xFF315C9B),Color(0xFF6F91C2)])),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const CircleAvatar(radius:27,backgroundColor:Colors.white24,child:Icon(Icons.school_rounded,color:Colors.white,size:28)),
          const SizedBox(height:10),Text(displayName?.isNotEmpty==true?displayName!:'مرحباً بك في Box',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:17)),
          Text(username??StudyBoxAuthService.currentUser?.email??'',style:const TextStyle(color:Colors.white70,fontSize:12)),
          const SizedBox(height:8),Text(roleLabel,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),
        ])),
        Expanded(child:ListView(children:[
          drawerItem(Icons.dashboard_outlined,'الرئيسية',_PortalTab.home),
          drawerItem(Icons.forum_outlined,'القنوات والمجموعات',_PortalTab.chats),
          drawerItem(Icons.calendar_month_outlined,'الجداول والمواعيد',_PortalTab.schedule),
          ListTile(leading:const Icon(Icons.task_alt),title:const Text('المهام'),onTap:(){Navigator.pop(context);Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const _Records(module:_Module.tasks)));}),
          drawerItem(Icons.folder_outlined,'المكتبة',_PortalTab.files),
          drawerItem(Icons.notifications_outlined,'التنبيهات',_PortalTab.alerts),
          const Divider(),
          ListTile(leading:const Icon(Icons.settings_outlined),title:const Text('الإعدادات'),onTap:(){Navigator.pop(context);openSettings();}),
          if(admin)ListTile(leading:const Icon(Icons.admin_panel_settings_outlined),title:const Text('لوحة المدير'),onTap:(){Navigator.pop(context);openAdmin();}),
          if(kDebugMode)...[
            const Divider(),
            const ListTile(title:Text('معاينة الأدوار — وضع التطوير فقط'),dense:true),
            Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:DropdownButtonFormField<String>(value:previewRole,decoration:const InputDecoration(labelText:'الدور المعروض'),items:const[
              DropdownMenuItem(value:'auto',child:Text('الدور الفعلي')),
              DropdownMenuItem(value:'student',child:Text('طالب')),
              DropdownMenuItem(value:'representative',child:Text('مندوب')),
              DropdownMenuItem(value:'admin',child:Text('مدير')),
            ],onChanged:(v)=>setState(()=>previewRole=v??'auto'))),
            const Padding(padding:EdgeInsets.all(16),child:Text('معاينة شكل الواجهة فقط؛ لا تمنح صلاحيات فعلية.',style:TextStyle(fontSize:11,color:Colors.orange))),
          ],
        ])),
        const Divider(height:1),
        ListTile(leading:const Icon(Icons.logout),title:const Text('تسجيل الخروج'),onTap:()async{Navigator.pop(context);await StudyBoxAuthService.signOut();}),
      ]))),
      body:page(),
      bottomNavigationBar:NavigationBar(selectedIndex:tab.index,onDestinationSelected:(i)=>setState(()=>tab=_PortalTab.values[i]),destinations:const[
        NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'الرئيسية'),
        NavigationDestination(icon:Icon(Icons.forum_outlined),selectedIcon:Icon(Icons.forum),label:'المحادثات'),
        NavigationDestination(icon:Icon(Icons.calendar_month_outlined),selectedIcon:Icon(Icons.calendar_month),label:'الجداول'),
        NavigationDestination(icon:Icon(Icons.folder_outlined),selectedIcon:Icon(Icons.folder),label:'المكتبة'),
        NavigationDestination(icon:Icon(Icons.notifications_outlined),selectedIcon:Icon(Icons.notifications),label:'التنبيهات'),
      ]),
    ));
  }
  Widget drawerItem(IconData icon,String label,_PortalTab dest)=>ListTile(leading:Icon(icon),title:Text(label),selected:tab==dest,onTap:()=>go(dest));
}

class _StudentDashboard extends StatefulWidget {
  const _StudentDashboard({required this.batchId,required this.batchName,required this.name,required this.canManage,required this.onLibrary,required this.onSchedule,required this.onChats});
  final String? batchId,batchName;
  final String name;
  final bool canManage;
  final VoidCallback onLibrary,onSchedule,onChats;
  @override State<_StudentDashboard> createState()=>_StudentDashboardState();
}
class _StudentDashboardState extends State<_StudentDashboard>{
  Future<Map<String,dynamic>>? future;RealtimeChannel? channel;
  @override void initState(){super.initState();future=load();if(widget.batchId!=null){channel=StudyBoxBackend.client.channel('box-dashboard-'+widget.batchId!).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'batch_schedule_items',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'batch_id',value:widget.batchId!),callback:(_)=>refresh()).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'batch_exams',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'batch_id',value:widget.batchId!),callback:(_)=>refresh()).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'batch_announcements',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'batch_id',value:widget.batchId!),callback:(_)=>refresh()).subscribe();}}
  @override void dispose(){channel?.unsubscribe();super.dispose();}
  void refresh(){if(mounted)setState(()=>future=load());}
  Future<Map<String,dynamic>> load()async{
    final db=StudyBoxBackend.client,uid=StudyBoxAuthService.currentUser!.id;
    final tasks=await db.from('tasks').select('id').eq('user_id',uid).neq('status','done');
    List<Map<String,dynamic>> exams=[],announcements=[],schedule=[];
    if(widget.batchId!=null){
      exams=(await db.from('batch_exams').select().eq('batch_id',widget.batchId!).gte('starts_at',DateTime.now().toUtc().toIso8601String()).order('starts_at').limit(4)).cast<Map<String,dynamic>>();
      announcements=(await db.from('batch_announcements').select().eq('batch_id',widget.batchId!).order('created_at',ascending:false).limit(4)).cast<Map<String,dynamic>>();
      schedule=(await db.from('batch_schedule_items').select().eq('batch_id',widget.batchId!).eq('weekday',DateTime.now().weekday).order('starts_at').limit(4)).cast<Map<String,dynamic>>();
    }else{
      exams=(await db.from('exams').select().eq('user_id',uid).gte('starts_at',DateTime.now().toUtc().toIso8601String()).order('starts_at').limit(4)).cast<Map<String,dynamic>>();
    }
    return {'tasks':(tasks as List).length,'exams':exams,'announcements':announcements,'schedule':schedule};
  }
  Future<void> editAnnouncement(Map<String,dynamic> row)async{
    final title=TextEditingController(text:row['title']?.toString()??''),body=TextEditingController(text:row['body']?.toString()??'');bool urgent=row['is_urgent']==true;
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('تعديل إعلان الدفعة'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:title,decoration:const InputDecoration(labelText:'عنوان الإعلان')),
      TextField(controller:body,maxLines:4,decoration:const InputDecoration(labelText:'التفاصيل')),
      SwitchListTile(value:urgent,title:const Text('تنبيه عاجل'),onChanged:(v)=>u(()=>urgent=v)),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))])));
    if(ok==true){try{await StudyBoxBackend.client.from('batch_announcements').update({'title':title.text.trim(),'body':body.text.trim(),'is_urgent':urgent}).eq('id',row['id'].toString());if(mounted)setState(()=>future=load());}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تعديل الإعلان: '+e.toString())));}}
    title.dispose();body.dispose();
  }
  Future<void> addAnnouncement()async{
    final title=TextEditingController(),body=TextEditingController();bool urgent=false;
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('إعلان جديد للدفعة'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:title,decoration:const InputDecoration(labelText:'عنوان الإعلان')),
      TextField(controller:body,maxLines:4,decoration:const InputDecoration(labelText:'التفاصيل')),
      SwitchListTile(value:urgent,title:const Text('تنبيه عاجل'),onChanged:(v)=>u(()=>urgent=v)),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('نشر'))])));
    if(ok==true&&title.text.trim().isNotEmpty&&widget.batchId!=null){
      try{await StudyBoxBackend.client.from('batch_announcements').insert({'batch_id':widget.batchId,'title':title.text.trim(),'body':body.text.trim(),'is_urgent':urgent});if(mounted)setState(()=>future=load());}
      catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر نشر الإعلان: '+e.toString())));}
    }
    title.dispose();body.dispose();
  }
  @override Widget build(BuildContext context)=>RefreshIndicator(onRefresh:()async{setState(()=>future=load());await future;},child:FutureBuilder<Map<String,dynamic>>(future:future,builder:(c,s){
    if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return ListView(children:[Padding(padding:const EdgeInsets.all(20),child:Text('تعذر تحميل لوحة الدفعة: '+s.error.toString()))]);
    final d=s.data!,exams=d['exams'] as List<Map<String,dynamic>>,ann=d['announcements'] as List<Map<String,dynamic>>,schedule=d['schedule'] as List<Map<String,dynamic>>;
    return ListView(padding:const EdgeInsets.all(16),children:[
      Row(children:[
        Expanded(child:Text('القصص والتحديثات',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))),
        TextButton(onPressed:widget.canManage?addAnnouncement:null,child:const Text('إضافة قصة')),
      ]),
      SizedBox(height:104,child:ListView(scrollDirection:Axis.horizontal,children:[
        _storyChip('الإعلانات',Icons.campaign_rounded,const Color(0xFF315C9B),onTap:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('إعلانات الدفعة ظاهرة أسفل اللوحة')))),
        _storyChip('الجداول',Icons.calendar_month_rounded,const Color(0xFF4D9A9A),onTap:widget.onSchedule),
        _storyChip('الاختبارات',Icons.quiz_rounded,const Color(0xFFB68A36),onTap:widget.onSchedule),
        _storyChip('المكتبة',Icons.local_library_rounded,const Color(0xFF7B69B0),onTap:widget.onLibrary),
        _storyChip('المجموعات',Icons.groups_rounded,const Color(0xFF398B78),onTap:widget.onChats),
      ])),
      Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF244783),Color(0xFF4774B5)]),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('أهلاً '+(widget.name.isEmpty?'بك':widget.name),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w800)),
        const SizedBox(height:5),Text(widget.batchName??'مساحتك الدراسية في Box',style:const TextStyle(color:Colors.white70)),
        const SizedBox(height:16),const Text('تواصل وتنظيم ومشاركة المعرفة في مكان واحد',style:TextStyle(color:Colors.white)),
      ])),
      const SizedBox(height:14),
      Row(children:[Expanded(child:metric(context,'مهامي',(d['tasks']).toString(),Icons.task_alt)),const SizedBox(width:10),Expanded(child:metric(context,'المواعيد القادمة',exams.length.toString(),Icons.quiz_outlined))]),
      const SizedBox(height:12),
      Row(children:[
        Expanded(child:_quickPortalCard(context,'الجدول والمواعيد','مواعيد اليوم',Icons.calendar_month_rounded,widget.onSchedule)),
        const SizedBox(width:9),
        Expanded(child:_quickPortalCard(context,'المكتبة','محاضرات وملخصات وصور وملفات',Icons.local_library_rounded,widget.onLibrary)),
      ]),
      const SizedBox(height:9),
      Row(children:[
        Expanded(child:_quickPortalCard(context,'المواعيد القادمة',exams.isEmpty?'لا توجد مواعيد':exams.length.toString()+' مواعيد',Icons.event_available_rounded,widget.onSchedule)),
        const SizedBox(width:9),
        Expanded(child:_quickPortalCard(context,'المحادثات','ابدأ محادثة أو مجموعة',Icons.forum_outlined,widget.onChats)),
      ]),
      const SizedBox(height:20),Row(children:[Expanded(child:_sectionTitle(context,'إعلانات الدفعة',Icons.campaign_outlined)),if(widget.canManage&&widget.batchId!=null)IconButton(tooltip:'إضافة إعلان',onPressed:addAnnouncement,icon:const Icon(Icons.add_circle_outline))]),
      if(ann.isEmpty)emptyCard('لا توجد إعلانات جديدة حالياً') else ...ann.map((a)=>Card(elevation:0,child:ListTile(leading:Icon(a['is_urgent']==true?Icons.priority_high:Icons.campaign_outlined,color:a['is_urgent']==true?Colors.red:null),title:Text(a['title'].toString(),style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(a['body']?.toString()??''),onTap:widget.canManage?()=>editAnnouncement(a):null))),
      const SizedBox(height:16),_sectionTitle(context,'مواعيد اليوم',Icons.today_outlined),
      if(schedule.isEmpty)emptyCard('لا يوجد جدول مسجل لهذا اليوم') else ...schedule.map((r)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.menu_book_outlined),title:Text(r['subject'].toString()),subtitle:Text(r['starts_at'].toString()+' - '+r['ends_at'].toString()+' • '+(r['room']?.toString()??''))))),
      const SizedBox(height:16),_sectionTitle(context,'المواعيد القادمة',Icons.event_available_outlined),
      if(exams.isEmpty)emptyCard('لا توجد مواعيد مجدولة') else ...exams.map((e)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.quiz_outlined),title:Text(e['title'].toString()),subtitle:Text((e['subject']?.toString()??'')+' • '+DateTime.parse(e['starts_at'].toString()).toLocal().toString().substring(0,16))))),
    ]);
  }));
}
Widget _storyChip(String label,IconData icon,Color color,{required VoidCallback onTap})=>Padding(padding:const EdgeInsetsDirectional.only(end:12),child:SizedBox(width:70,child:InkWell(borderRadius:BorderRadius.circular(40),onTap:onTap,child:Column(children:[Container(width:58,height:58,padding:const EdgeInsets.all(3),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:color,width:2)),child:CircleAvatar(backgroundColor:color.withValues(alpha:.12),child:Icon(icon,color:color,size:25))),const SizedBox(height:5),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w600))]))));
Widget _quickPortalCard(BuildContext context,String title,String subtitle,IconData icon,VoidCallback onTap)=>Card(elevation:0,child:InkWell(borderRadius:BorderRadius.circular(16),onTap:onTap,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:Theme.of(context).colorScheme.primary,size:23),const SizedBox(height:9),Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),Text(subtitle,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall)]))));
Widget metric(BuildContext c,String label,String value,IconData icon)=>Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:Theme.of(c).colorScheme.primary),const SizedBox(height:8),Text(value,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800)),Text(label,style:Theme.of(c).textTheme.bodySmall)])));
Widget _sectionTitle(BuildContext c,String title,IconData icon)=>Padding(padding:const EdgeInsets.only(bottom:9),child:Row(children:[Icon(icon,size:19,color:Theme.of(c).colorScheme.primary),const SizedBox(width:8),Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))]));
Widget emptyCard(String text)=>Card(elevation:0,child:Padding(padding:const EdgeInsets.all(15),child:Text(text,style:const TextStyle(color:Color(0xFF777F8C)))));

class _BatchSchedulePage extends StatefulWidget {
  const _BatchSchedulePage({required this.batchId,required this.batchName,required this.canManage});
  final String? batchId,batchName;final bool canManage;
  @override State<_BatchSchedulePage> createState()=>_BatchSchedulePageState();
}
class _BatchSchedulePageState extends State<_BatchSchedulePage>{
  int selected=0;Future<List<Map<String,dynamic>>>? future;RealtimeChannel? channel;
  @override void initState(){super.initState();future=load();if(widget.batchId!=null){channel=StudyBoxBackend.client.channel('box-schedule-'+widget.batchId!).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'batch_schedule_items',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'batch_id',value:widget.batchId!),callback:(_)=>refresh()).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'batch_exams',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'batch_id',value:widget.batchId!),callback:(_)=>refresh()).subscribe();}}
  @override void dispose(){channel?.unsubscribe();super.dispose();}
  Future<List<Map<String,dynamic>>> load()async{if(widget.batchId==null)return [];final table=selected==0?'batch_schedule_items':'batch_exams';final r=await StudyBoxBackend.client.from(table).select().eq('batch_id',widget.batchId!).order(selected==0?'weekday':'starts_at');return (r as List).cast<Map<String,dynamic>>();}
  void refresh()=>setState(()=>future=load());
  Future<void> editRow(Map<String,dynamic> row)async{
    if(selected==0){
      final subject=TextEditingController(text:row['subject']?.toString()??''),teacher=TextEditingController(text:row['instructor']?.toString()??''),room=TextEditingController(text:row['room']?.toString()??'');
      int day=(row['weekday'] as num).toInt();final st=row['starts_at'].toString().split(':');final en=row['ends_at'].toString().split(':');
      TimeOfDay from=TimeOfDay(hour:int.parse(st[0]),minute:int.parse(st[1])),to=TimeOfDay(hour:int.parse(en[0]),minute:int.parse(en[1]));
      final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('تعديل المحاضرة'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:subject,decoration:const InputDecoration(labelText:'المادة')),
        DropdownButtonFormField<int>(value:day,decoration:const InputDecoration(labelText:'اليوم'),items:const [DropdownMenuItem(value:1,child:Text('الإثنين')),DropdownMenuItem(value:2,child:Text('الثلاثاء')),DropdownMenuItem(value:3,child:Text('الأربعاء')),DropdownMenuItem(value:4,child:Text('الخميس')),DropdownMenuItem(value:5,child:Text('الجمعة')),DropdownMenuItem(value:6,child:Text('السبت')),DropdownMenuItem(value:7,child:Text('الأحد'))],onChanged:(v)=>u(()=>day=v??1)),
        TextField(controller:teacher,decoration:const InputDecoration(labelText:'المحاضر')),TextField(controller:room,decoration:const InputDecoration(labelText:'القاعة')),
        ListTile(title:const Text('من'),subtitle:Text(from.format(c)),onTap:()async{final t=await showTimePicker(context:c,initialTime:from);if(t!=null)u(()=>from=t);}),
        ListTile(title:const Text('إلى'),subtitle:Text(to.format(c)),onTap:()async{final t=await showTimePicker(context:c,initialTime:to);if(t!=null)u(()=>to=t);}),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))])));
      if(ok==true){try{await StudyBoxBackend.client.from('batch_schedule_items').update({'subject':subject.text.trim(),'weekday':day,'starts_at':from.hour.toString().padLeft(2,'0')+':'+from.minute.toString().padLeft(2,'0')+':00','ends_at':to.hour.toString().padLeft(2,'0')+':'+to.minute.toString().padLeft(2,'0')+':00','instructor':teacher.text.trim(),'room':room.text.trim(),'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',row['id'].toString());refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تعديل المحاضرة: '+e.toString())));}}
      subject.dispose();teacher.dispose();room.dispose();
    }else{
      final title=TextEditingController(text:row['title']?.toString()??''),subject=TextEditingController(text:row['subject']?.toString()??''),place=TextEditingController(text:row['location']?.toString()??'');
      DateTime date=DateTime.parse(row['starts_at'].toString()).toLocal();
      final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('تعديل الاختبار'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:title,decoration:const InputDecoration(labelText:'العنوان')),TextField(controller:subject,decoration:const InputDecoration(labelText:'المادة')),TextField(controller:place,decoration:const InputDecoration(labelText:'المكان')),
        ListTile(title:const Text('موعد الاختبار'),subtitle:Text(date.toString().substring(0,16)),onTap:()async{final day=await showDatePicker(context:c,initialDate:date,firstDate:DateTime.now(),lastDate:DateTime(2100));if(day!=null){final t=await showTimePicker(context:c,initialTime:TimeOfDay.fromDateTime(date));if(t!=null)u(()=>date=DateTime(day.year,day.month,day.day,t.hour,t.minute));}}),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))])));
      if(ok==true){try{await StudyBoxBackend.client.from('batch_exams').update({'title':title.text.trim(),'subject':subject.text.trim(),'location':place.text.trim(),'starts_at':date.toUtc().toIso8601String(),'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',row['id'].toString());refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تعديل الاختبار: '+e.toString())));}}
      title.dispose();subject.dispose();place.dispose();
    }
  }
  Future<void> addSchedule()async{
    final subject=TextEditingController(),room=TextEditingController(),teacher=TextEditingController();int day=DateTime.now().weekday;TimeOfDay from=const TimeOfDay(hour:8,minute:0),to=const TimeOfDay(hour:9,minute:0);
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('إضافة محاضرة'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:subject,decoration:const InputDecoration(labelText:'المادة')),
      DropdownButtonFormField<int>(value:day,decoration:const InputDecoration(labelText:'اليوم'),items:const [DropdownMenuItem(value:1,child:Text('الإثنين')),DropdownMenuItem(value:2,child:Text('الثلاثاء')),DropdownMenuItem(value:3,child:Text('الأربعاء')),DropdownMenuItem(value:4,child:Text('الخميس')),DropdownMenuItem(value:5,child:Text('الجمعة')),DropdownMenuItem(value:6,child:Text('السبت')),DropdownMenuItem(value:7,child:Text('الأحد'))],onChanged:(v)=>u(()=>day=v??1)),
      TextField(controller:teacher,decoration:const InputDecoration(labelText:'المحاضر')),TextField(controller:room,decoration:const InputDecoration(labelText:'القاعة')),
      ListTile(title:const Text('من'),subtitle:Text(from.format(c)),onTap:()async{final t=await showTimePicker(context:c,initialTime:from);if(t!=null)u(()=>from=t);}),
      ListTile(title:const Text('إلى'),subtitle:Text(to.format(c)),onTap:()async{final t=await showTimePicker(context:c,initialTime:to);if(t!=null)u(()=>to=t);}),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))])));
    if(ok==true&&subject.text.trim().isNotEmpty){try{await StudyBoxBackend.client.from('batch_schedule_items').insert({'batch_id':widget.batchId,'weekday':day,'starts_at':from.hour.toString().padLeft(2,'0')+':'+from.minute.toString().padLeft(2,'0')+':00','ends_at':to.hour.toString().padLeft(2,'0')+':'+to.minute.toString().padLeft(2,'0')+':00','subject':subject.text.trim(),'instructor':teacher.text.trim(),'room':room.text.trim()});refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر حفظ الجدول: '+e.toString())));}}
    subject.dispose();room.dispose();teacher.dispose();
  }
  Future<void> addExam()async{
    final title=TextEditingController(),subject=TextEditingController(),place=TextEditingController();DateTime date=DateTime.now().add(const Duration(days:7));
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(title:const Text('إضافة اختبار'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:title,decoration:const InputDecoration(labelText:'عنوان الاختبار')),TextField(controller:subject,decoration:const InputDecoration(labelText:'المادة')),TextField(controller:place,decoration:const InputDecoration(labelText:'المكان')),
      ListTile(title:const Text('موعد الاختبار'),subtitle:Text(date.toLocal().toString().substring(0,16)),onTap:()async{final day=await showDatePicker(context:c,initialDate:date,firstDate:DateTime.now(),lastDate:DateTime(2100));if(day!=null){final t=await showTimePicker(context:c,initialTime:TimeOfDay.fromDateTime(date));if(t!=null)u(()=>date=DateTime(day.year,day.month,day.day,t.hour,t.minute));}}),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('حفظ'))])));
    if(ok==true&&title.text.trim().isNotEmpty){try{await StudyBoxBackend.client.from('batch_exams').insert({'batch_id':widget.batchId,'title':title.text.trim(),'subject':subject.text.trim(),'location':place.text.trim(),'starts_at':date.toUtc().toIso8601String()});refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر حفظ الاختبار: '+e.toString())));}}
    title.dispose();subject.dispose();place.dispose();
  }
  Future<void> remove(String table,String id)async{try{await StudyBoxBackend.client.from(table).delete().eq('id',id);refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر الحذف: '+e.toString())));}}
  @override Widget build(BuildContext context)=>Column(children:[
    if(widget.batchName!=null)Padding(padding:const EdgeInsets.all(12),child:Text(widget.batchName!,style:const TextStyle(fontWeight:FontWeight.w700))),
    Padding(padding:const EdgeInsets.all(12),child:SegmentedButton<int>(segments:const [ButtonSegment(value:0,label:Text('الجدول الأسبوعي')),ButtonSegment(value:1,label:Text('الاختبارات'))],selected:{selected},onSelectionChanged:(v){setState(()=>selected=v.first);refresh();})),
    Expanded(child:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){
      if(widget.batchId==null)return const Center(child:Text('لم يتم ربط حسابك بدفعة بعد.'));
      if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(s.hasError)return Center(child:Text('تعذر تحميل البيانات: '+s.error.toString()));
      final rows=s.data??[];if(rows.isEmpty)return Center(child:Text(selected==0?'لم تتم إضافة جدول أسبوعي بعد':'لا توجد اختبارات قادمة'));
      return RefreshIndicator(onRefresh:()async{refresh();await future;},child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows.length,itemBuilder:(c,i){final r=rows[i],isSchedule=selected==0;final sub=isSchedule?r['subject'].toString():r['title'].toString();final detail=isSchedule?('اليوم '+r['weekday'].toString()+' • '+r['starts_at'].toString()+' - '+r['ends_at'].toString()):DateTime.parse(r['starts_at'].toString()).toLocal().toString();return Card(elevation:0,child:ListTile(leading:CircleAvatar(child:Icon(isSchedule?Icons.menu_book_outlined:Icons.quiz_outlined)),title:Text(sub,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(detail),trailing:widget.canManage?PopupMenuButton<String>(onSelected:(v)=>v=='edit'?editRow(r):remove(isSchedule?'batch_schedule_items':'batch_exams',r['id'].toString()),itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('تعديل')),PopupMenuItem(value:'delete',child:Text('حذف'))]):null));}));})),
    if(widget.canManage&&widget.batchId!=null)Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:selected==0?addSchedule:addExam,icon:const Icon(Icons.add),label:Text(selected==0?'إضافة محاضرة':'إضافة اختبار'))),
  ]);
}

class _StudentAlertsPage extends StatefulWidget {
  const _StudentAlertsPage({required this.onRead});
  final VoidCallback onRead;
  @override State<_StudentAlertsPage> createState()=>_StudentAlertsPageState();
}
class _StudentAlertsPageState extends State<_StudentAlertsPage>{
  Future<List<Map<String,dynamic>>>? future;
  @override void initState(){super.initState();future=load();}
  Future<List<Map<String,dynamic>>> load()async{final r=await StudyBoxBackend.client.from('alerts').select().eq('user_id',StudyBoxAuthService.currentUser!.id).order('created_at',ascending:false).limit(100);return (r as List).cast<Map<String,dynamic>>();}
  Future<void> markRead(String id)async{await StudyBoxBackend.client.from('alerts').update({'read_at':DateTime.now().toUtc().toIso8601String()}).eq('id',id);if(mounted){setState(()=>future=load());widget.onRead();}}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text('تعذر تحميل التنبيهات: '+s.error.toString()));final rows=s.data??[];if(rows.isEmpty)return const Center(child:Text('لا توجد تنبيهات حالياً'));return RefreshIndicator(onRefresh:()async{setState(()=>future=load());await future;},child:ListView.separated(padding:const EdgeInsets.all(12),itemCount:rows.length,separatorBuilder:(_,__)=>const SizedBox(height:6),itemBuilder:(c,i){final r=rows[i];return Card(elevation:0,child:ListTile(leading:const Icon(Icons.notifications_active_outlined),title:Text(r['title'].toString(),style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(r['body']?.toString()??''),trailing:Icon(r['read_at']==null?Icons.mark_email_unread_outlined:Icons.drafts_outlined),onTap:()=>markRead(r['id'].toString())));}));});
}

class _BoxSettingsPage extends StatefulWidget {
  const _BoxSettingsPage({required this.name,required this.prefs,required this.onSaved});
  final String name;final Map<String,dynamic> prefs;final void Function(String,Map<String,dynamic>,ThemeMode) onSaved;
  @override State<_BoxSettingsPage> createState()=>_BoxSettingsPageState();
}
class _BoxSettingsPageState extends State<_BoxSettingsPage>{
  late final name=TextEditingController(text:widget.name);late Map<String,dynamic> prefs=Map<String,dynamic>.from(widget.prefs);late ThemeMode mode=BoxThemeController.mode.value;bool busy=false;
  @override void dispose(){name.dispose();super.dispose();}
  Future<void> save()async{setState(()=>busy=true);try{await StudyBoxBackend.client.from('profiles').update({'display_name':name.text.trim(),'notification_preferences':prefs,'theme_mode':mode.name}).eq('user_id',StudyBoxAuthService.currentUser!.id);widget.onSaved(name.text.trim(),prefs,mode);if(mounted)Navigator.pop(context);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر حفظ الإعدادات: '+e.toString())));}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('الإعدادات')),body:ListView(padding:const EdgeInsets.all(16),children:[
    _sectionTitle(context,'الملف الشخصي',Icons.person_outline),TextField(controller:name,decoration:const InputDecoration(labelText:'الاسم الظاهر')),
    const SizedBox(height:18),_sectionTitle(context,'التنبيهات',Icons.notifications_none),
    for(final e in const {'announcements':'إعلانات الدفعة','messages':'الرسائل الجديدة','exams':'المواعيد القادمة','tasks':'المهام والتذكيرات'}.entries)SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(e.value),value:prefs[e.key]!=false,onChanged:(v)=>setState(()=>prefs[e.key]=v)),
    const SizedBox(height:12),_sectionTitle(context,'المظهر',Icons.palette_outlined),
    RadioListTile<ThemeMode>(value:ThemeMode.light,groupValue:mode,title:const Text('فاتح'),onChanged:(v)=>setState(()=>mode=v!)),
    RadioListTile<ThemeMode>(value:ThemeMode.dark,groupValue:mode,title:const Text('داكن'),onChanged:(v)=>setState(()=>mode=v!)),
    RadioListTile<ThemeMode>(value:ThemeMode.system,groupValue:mode,title:const Text('حسب الجهاز'),onChanged:(v)=>setState(()=>mode=v!)),
    const SizedBox(height:16),FilledButton.icon(onPressed:busy?null:save,icon:const Icon(Icons.save_outlined),label:Text(busy?'جارٍ الحفظ...':'حفظ الإعدادات')),
  ]));
}

class _BoxAdminPage extends StatefulWidget {
  const _BoxAdminPage();
  @override State<_BoxAdminPage> createState()=>_BoxAdminPageState();
}
class _BoxAdminPageState extends State<_BoxAdminPage>{
  Future<List<Map<String,dynamic>>>? future;
  @override void initState(){super.initState();future=load();}
  Future<List<Map<String,dynamic>>> load()async{final r=await StudyBoxBackend.client.from('student_batches').select().order('created_at',ascending:false);return (r as List).cast<Map<String,dynamic>>();}
  Future<void> createBatch()async{final n=TextEditingController(),dpt=TextEditingController(),cohort=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('إنشاء دفعة دراسية'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'اسم الدفعة')),TextField(controller:dpt,decoration:const InputDecoration(labelText:'التخصص')),TextField(controller:cohort,decoration:const InputDecoration(labelText:'السنة / المستوى'))]),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('إنشاء'))]));if(ok==true&&n.text.trim().isNotEmpty){try{final b=await StudyBoxBackend.client.from('student_batches').insert({'name':n.text.trim(),'department':dpt.text.trim(),'cohort':cohort.text.trim()}).select().single();await StudyBoxBackend.client.from('student_batch_members').insert({'batch_id':b['id'],'user_id':StudyBoxAuthService.currentUser!.id,'member_role':'representative'});setState(()=>future=load());}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر إنشاء الدفعة: '+e.toString())));}}n.dispose();dpt.dispose();cohort.dispose();}
  Future<void> addMember(String batchId)async{final u=TextEditingController(text:'@');String role='student',selected='';List<Map<String,dynamic>> matches=[];await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(c,setD)=>AlertDialog(title:const Text('إضافة عضو أو مندوب'),content:Column(mainAxisSize:MainAxisSize.min,children:[
    TextField(controller:u,decoration:const InputDecoration(labelText:'اسم المستخدم @')),
    DropdownButtonFormField<String>(value:role,decoration:const InputDecoration(labelText:'الدور'),items:const [DropdownMenuItem(value:'student',child:Text('طالب')),DropdownMenuItem(value:'representative',child:Text('مندوب دفعة'))],onChanged:(v)=>setD(()=>role=v??'student')),
    TextButton.icon(onPressed:()async{final r=await StudyBoxBackend.client.rpc('search_profiles_by_username',params:{'search_prefix':u.text.trim().toLowerCase()});setD(()=>matches=(r as List).cast<Map<String,dynamic>>());},icon:const Icon(Icons.search),label:const Text('بحث')),
    ...matches.map((m)=>ListTile(title:Text(m['display_name']?.toString()??''),subtitle:Text(m['username'].toString()),selected:selected==m['user_id'].toString(),onTap:()=>setD(()=>selected=m['user_id'].toString()))),
  ]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('إلغاء')),FilledButton(onPressed:selected.isEmpty?null:()async{try{await StudyBoxBackend.client.from('student_batch_members').upsert({'batch_id':batchId,'user_id':selected,'member_role':role});if(c.mounted)Navigator.pop(c);}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('تعذرت الإضافة: '+e.toString())));}},child:const Text('إضافة'))])));u.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('لوحة المدير')),body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text('تعذر تحميل الدفعات: '+s.error.toString()));final rows=s.data??[];if(rows.isEmpty)return const Center(child:Text('لم يتم إنشاء دفعات بعد'));return ListView(padding:const EdgeInsets.all(12),children:rows.map((b)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.groups_2_outlined),title:Text(b['name'].toString()),subtitle:Text((b['department']??'').toString()+' • '+(b['cohort']??'').toString()),trailing:IconButton(tooltip:'إضافة عضو أو مندوب',icon:const Icon(Icons.person_add_alt_1),onPressed:()=>addMember(b['id'].toString()))))).toList());}),floatingActionButton:FloatingActionButton.extended(onPressed:createBatch,icon:const Icon(Icons.add),label:const Text('إنشاء دفعة')));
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
    await StudyBoxBackend.client.from(table).update(patch).eq('id',row['id'].toString());if(mounted)setState((){});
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
  const _Files({this.batchId,this.batchName,this.canManage=false,this.canPublishPublic=false});
  final String? batchId,batchName;final bool canManage,canPublishPublic;
  @override State<_Files> createState()=>_FilesState();
}
class _FilesState extends State<_Files> {
  String category='all',courseFilter='الكل';
  Future<List<Map<String,dynamic>>> load()async{
    final db=StudyBoxBackend.client,uid=StudyBoxAuthService.currentUser!.id;
    final personal=(await db.from('files').select().eq('user_id',uid).order('created_at',ascending:false)).cast<Map<String,dynamic>>();
    final shared=widget.batchId==null?<Map<String,dynamic>>[]:(await db.from('files').select().eq('batch_id',widget.batchId!).order('created_at',ascending:false)).cast<Map<String,dynamic>>();
    final publicRows=(await db.from('files').select().eq('is_public',true).order('created_at',ascending:false)).cast<Map<String,dynamic>>();
    final rows=<String,Map<String,dynamic>>{};
    for(final r in [...personal,...shared,...publicRows]){rows[r['id'].toString()]=r;}
    return rows.values.toList()..sort((a,b)=>b['created_at'].toString().compareTo(a['created_at'].toString()));
  }
  Future<void> upload()async{
    bool share=widget.canManage&&widget.batchId!=null;
    bool publishPublic=widget.canPublishPublic;
    String selectedCategory='lecture';
    final course=TextEditingController(),subject=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(c,u)=>AlertDialog(
      title:const Text('إضافة محتوى للمكتبة'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(widget.canManage&&widget.batchId!=null)SwitchListTile(value:share,title:const Text('النشر في مكتبة المساحة'),subtitle:const Text('سيظهر المحتوى لأعضاء هذه المساحة'),onChanged:(v)=>u(()=>{share=v,publishPublic=false})),
        if(widget.canPublishPublic)SwitchListTile(value:publishPublic,title:const Text('النشر في المكتبة العامة'),subtitle:const Text('متاح لجميع مستخدمي Box المسجلين'),onChanged:(v)=>u(()=>{publishPublic=v,share=false})), 
        DropdownButtonFormField<String>(value:selectedCategory,decoration:const InputDecoration(labelText:'نوع المحتوى'),items:const[
          DropdownMenuItem(value:'lecture',child:Text('محاضرة')),
          DropdownMenuItem(value:'summary',child:Text('ملخص')),
          DropdownMenuItem(value:'image',child:Text('صورة')),
          DropdownMenuItem(value:'other',child:Text('ملف آخر')),
        ],onChanged:(v)=>u(()=>selectedCategory=v??'lecture')),
        const SizedBox(height:10),
        TextField(controller:course,decoration:const InputDecoration(labelText:'اسم المقرر',hintText:'مثال: علم الأدوية')),
        const SizedBox(height:10),
        TextField(controller:subject,decoration:const InputDecoration(labelText:'عنوان المحاضرة أو وصف المحتوى')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('اختيار الملف'))],
    )));
    if(ok!=true){course.dispose();subject.dispose();return;}
    if(share&&course.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('أدخل اسم المقرر قبل النشر في مكتبة المساحة')));course.dispose();subject.dispose();return;}
    final f=await FilePicker.pickFile();
    if(f==null){course.dispose();subject.dispose();return;}
    try{
      final bytes=await f.readAsBytes();final size=f.lengthSync()??await f.length()??bytes.length;
      if(size>50*1024*1024)throw Exception('الحد الأقصى 50 ميجابايت');
      final uid=StudyBoxAuthService.currentUser!.id;
      final path=uid+'/'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'),'_');
      final mimeType=_mimeTypeForName(f.name);
      await StudyBoxBackend.client.storage.from('study-box-files').uploadBinary(path,bytes,fileOptions:FileOptions(contentType:mimeType));
      await StudyBoxBackend.client.from('files').insert({
        'user_id':uid,'file_name':f.name,'object_path':path,'mime_type':mimeType,'size_bytes':size,
        'batch_id':share&&!publishPublic?widget.batchId:null,'is_public':publishPublic,'subject':subject.text.trim().isEmpty?null:subject.text.trim(), 
        'library_category':selectedCategory,'course_name':course.text.trim().isEmpty?null:course.text.trim(),
      });
      if(mounted){setState(()=>{});ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمت إضافة المحتوى إلى المكتبة')));}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('فشل رفع الملف: '+e.toString())));}
    finally{course.dispose();subject.dispose();}
  }
  Future<void> open(Map<String,dynamic> row)async{
    try{final url=await StudyBoxBackend.client.storage.from('study-box-files').createSignedUrl(row['object_path'].toString(),300);final opened=await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication);if(!opened&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح الملف على هذا الجهاز')));}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر فتح الملف: '+e.toString())));}
  }
  Future<void> remove(Map<String,dynamic> row)async{
    try{await StudyBoxBackend.client.storage.from('study-box-files').remove([row['object_path'].toString()]);await StudyBoxBackend.client.from('files').delete().eq('id',row['id'].toString());if(mounted)setState((){});}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر حذف الملف: '+e.toString())));}
  }
  String categoryLabel(String value)=>switch(value){'lecture'=>'المحاضرات','summary'=>'الملخصات','image'=>'الصور','other'=>'ملفات أخرى',_=>'الكل'};
  IconData categoryIcon(String value)=>switch(value){'lecture'=>Icons.menu_book_rounded,'summary'=>Icons.notes_rounded,'image'=>Icons.image_rounded,'other'=>Icons.insert_drive_file_rounded,_=>Icons.folder_rounded};
  @override Widget build(BuildContext context)=>Scaffold(body:FutureBuilder<List<Map<String,dynamic>>>(future:load(),builder:(c,s){
    if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    if(s.hasError)return Center(child:Text('تعذر تحميل المكتبة: '+s.error.toString()));
    final all=s.data??[];
    final courses=<String>{'الكل',...all.map((r)=>r['course_name']?.toString()??'').where((x)=>x.isNotEmpty)};
    final rows=all.where((r)=>(category=='all'||r['library_category']==category)&&(courseFilter=='الكل'||r['course_name']==courseFilter)).toList();
    return Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),child:Row(children:[Expanded(child:Text(widget.batchName==null?'المكتبة العامة':'مكتبة '+widget.batchName!,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18))),if(widget.canManage)TextButton.icon(onPressed:upload,icon:const Icon(Icons.add),label:const Text('إضافة محتوى'))])),
      SizedBox(height:50,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),children:[
        for(final item in [('all','الكل'),('lecture','المحاضرات'),('summary','الملخصات'),('image','الصور'),('other','أخرى')])
          Padding(padding:const EdgeInsetsDirectional.only(end:7),child:ChoiceChip(label:Text(item.$2),selected:category==item.$1,onSelected:(_)=>setState(()=>category=item.$1))),
      ])),
      if(courses.length>1)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:DropdownButtonFormField<String>(value:courses.contains(courseFilter)?courseFilter:'الكل',decoration:const InputDecoration(labelText:'تصفية حسب المقرر',isDense:true),items:courses.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>courseFilter=v??'الكل'))),
      Expanded(child:rows.isEmpty?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.library_books_outlined,size:52,color:Theme.of(context).colorScheme.primary),const SizedBox(height:10),const Text('لا يوجد محتوى في هذا القسم بعد'),if(widget.canManage)TextButton.icon(onPressed:upload,icon:const Icon(Icons.upload_file),label:const Text('رفع محتوى للمكتبة'))])):ListView(padding:const EdgeInsets.all(12),children:[
        if(courseFilter=='الكل')for(final courseName in rows.map((r)=>r['course_name']?.toString()??'ملفات عامة').toSet())...[
          Padding(padding:const EdgeInsets.fromLTRB(4,12,4,6),child:Text(courseName,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15))),
          ...rows.where((r)=>(r['course_name']?.toString()??'ملفات عامة')==courseName).map((r)=>itemTile(r)),
        ] else ...rows.map(itemTile),
      ])),
    ]);
  }),floatingActionButton:widget.canManage?FloatingActionButton.extended(onPressed:upload,icon:const Icon(Icons.upload_file),label:const Text('رفع للمكتبة')):null);
  Widget itemTile(Map<String,dynamic> r){final kind=r['library_category']?.toString()??'lecture';final shared=r['batch_id']!=null;return Card(elevation:0,child:ListTile(leading:CircleAvatar(child:Icon(categoryIcon(kind))),title:Text(r['subject']?.toString().isNotEmpty==true?r['subject'].toString():r['file_name'].toString(),maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text(r['file_name'].toString()+' • '+(((r['size_bytes'] as num?)??0)/1024).toStringAsFixed(0)+' KB'+(r['is_public']==true?' • المكتبة العامة':shared?' • مكتبة المساحة':' • شخصي')),onTap:()=>open(r),trailing:r['user_id']==StudyBoxAuthService.currentUser!.id?IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>remove(r)):null));}
}

/// Lightweight first-phase landing page. The full modules remain available
/// in normal builds; CI enables this page only with BOX_PHASE_ONE_PREVIEW=true.
class _PhaseOneHomePage extends StatefulWidget {
  const _PhaseOneHomePage();

  @override
  State<_PhaseOneHomePage> createState() => _PhaseOneHomePageState();
}

class _PhaseOneHomePageState extends State<_PhaseOneHomePage> {
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>?> _loadProfile() async {
    final user = StudyBoxAuthService.currentUser;
    if (user == null) return null;
    return StudyBoxBackend.client
        .from('profiles')
        .select('display_name, locale')
        .eq('user_id', user.id)
        .maybeSingle();
  }

  Future<void> _signOut() async {
    try {
      await StudyBoxAuthService.signOut();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تسجيل الخروج: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = StudyBoxAuthService.currentUser;
    if (user == null) return const _SignInPage();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Box'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FutureBuilder<Map<String, dynamic>?>(
                future: _profileFuture,
                builder: (context, snapshot) {
                  final profile = snapshot.data ?? const <String, dynamic>{};
                  final profileName = profile['display_name']?.toString().trim();
                  final metadataName = user.userMetadata?['name']?.toString().trim();
                  final displayName = (profileName?.isNotEmpty == true)
                      ? profileName!
                      : (metadataName?.isNotEmpty == true ? metadataName! : 'مرحباً بك في Box');

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified_user_rounded,
                          color: Color(0xFF075BFF), size: 34),
                      const SizedBox(height: 14),
                      Text(displayName,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              )),
                      const SizedBox(height: 8),
                      Text(user.email ?? '',
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 16),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const LinearProgressIndicator()
                      else if (snapshot.hasError)
                        Row(
                          children: [
                            const Expanded(
                              child: Text('تم تسجيل الدخول، لكن تعذر تحميل ملف الحساب.'),
                            ),
                            IconButton(
                              tooltip: 'إعادة المحاولة',
                              onPressed: () => setState(() {
                                _profileFuture = _loadProfile();
                              }),
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        )
                      else
                        const Text('تم التحقق من الحساب والاتصال بقاعدة البيانات.'),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.rocket_launch_rounded,
                      color: Color(0xFF08BCEB), size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'هذه معاينة المرحلة الأولى. ستظهر بقية أقسام Box في المرحلة التالية.',
                    ),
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
