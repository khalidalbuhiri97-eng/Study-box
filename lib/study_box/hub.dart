import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'backend.dart';
import 'auth_service.dart';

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

class StudyBoxHubPage extends StatefulWidget {
  const StudyBoxHubPage({super.key});
  @override State<StudyBoxHubPage> createState() => _StudyBoxHubPageState();
}
class _StudyBoxHubPageState extends State<StudyBoxHubPage> {
  @override Widget build(BuildContext context) {
    if (!StudyBoxBackend.isInitialized) return const Scaffold(body: Center(child: Text('تعذر الاتصال بخدمات Box')));
    return StreamBuilder<AuthState>(
      stream: StudyBoxAuthService.authChanges,
      builder: (_, __) => StudyBoxAuthService.currentUser == null
        ? const _SignInPage() : const _ModulesPage());
  }
}
class _SignInPage extends StatefulWidget {
  const _SignInPage();
  @override State<_SignInPage> createState() => _SignInPageState();
}
class _SignInPageState extends State<_SignInPage> {
  final email=TextEditingController(), password=TextEditingController(), name=TextEditingController(), username=TextEditingController();
  bool signup=false, busy=false; String? message;
  @override void dispose(){email.dispose();password.dispose();name.dispose();username.dispose();super.dispose();}
  Future<void> submit() async {
    if (signup && !RegExp(r'^@[a-z][a-z0-9_]{2,29}
      if(signup){
        final r=await StudyBoxAuthService.signUp(email:email.text,password:password.text,displayName:name.text,username:username.text);
        if(r.session==null) message='تم إنشاء الحساب. تحقق من بريدك ثم سجّل الدخول.';
      } else { await StudyBoxAuthService.signIn(email:email.text,password:password.text); }
    } on AuthException catch(e){message=e.message;} catch(e){message='تعذر إكمال العملية: $e';}
    if(mounted)setState(()=>busy=false);
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Box')),
    body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:ListView(
      shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
        const Icon(Icons.school_outlined,size:64),const SizedBox(height:16),
        Text(signup?'إنشاء حساب':'تسجيل الدخول',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
        if(signup) TextField(controller:name,decoration:const InputDecoration(labelText:'الاسم')),
        if(signup) TextField(controller:username,autocorrect:false,decoration:const InputDecoration(labelText:'اسم المستخدم الفريد',hintText:'@username',helperText:'يبدأ بـ @، أحرف إنجليزية وأرقام وشرطة سفلية')),
        TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'البريد الإلكتروني')),
        TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'كلمة المرور')),
        if(message!=null) Text(message!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        const SizedBox(height:16),FilledButton(onPressed:busy?null:submit,child:Text(signup?'إنشاء الحساب':'دخول')),
        TextButton(onPressed:()=>setState(()=>signup=!signup),child:Text(signup?'لدي حساب':'إنشاء حساب جديد')),
      ]))));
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
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(title),actions:[if(_isAdmin) IconButton(tooltip:'إدارة الحسابات',icon:const Icon(Icons.admin_panel_settings_outlined),onPressed:_createAccount),IconButton(tooltip:'تسجيل الخروج',icon:const Icon(Icons.logout),onPressed:()async{await StudyBoxAuthService.signOut();})]),
    body:module==_Module.files?const _Files():_Records(module:module),
    bottomNavigationBar:NavigationBar(selectedIndex:module.index,onDestinationSelected:(i)=>setState(()=>module=_Module.values[i]),destinations:const[
      NavigationDestination(icon:Icon(Icons.checklist),label:'المهام'),
      NavigationDestination(icon:Icon(Icons.calendar_month),label:'التقويم'),
      NavigationDestination(icon:Icon(Icons.quiz_outlined),label:'الاختبارات'),
      NavigationDestination(icon:Icon(Icons.notifications_outlined),label:'التنبيهات'),
      NavigationDestination(icon:Icon(Icons.folder_outlined),label:'الملفات'),
    ]));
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
).hasMatch(username.text.trim().toLowerCase())) {
      setState(() => message = 'اسم المستخدم يجب أن يبدأ بـ @ ويتكون من 3 إلى 30 حرفاً إنجليزياً أو رقماً أو _');
      return;
    }
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => message = 'أدخل البريد الإلكتروني وكلمة المرور');
      return;
    }
    setState(()=>busy=true); message=null;
    try {
      if(signup){
        final r=await StudyBoxAuthService.signUp(email:email.text,password:password.text,displayName:name.text,username:username.text);
        if(r.session==null) message='تم إنشاء الحساب. تحقق من بريدك ثم سجّل الدخول.';
      } else { await StudyBoxAuthService.signIn(email:email.text,password:password.text); }
    } on AuthException catch(e){message=e.message;} catch(e){message='تعذر إكمال العملية: $e';}
    if(mounted)setState(()=>busy=false);
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Box')),
    body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:ListView(
      shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
        const Icon(Icons.school_outlined,size:64),const SizedBox(height:16),
        Text(signup?'إنشاء حساب':'تسجيل الدخول',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
        if(signup) TextField(controller:name,decoration:const InputDecoration(labelText:'الاسم')),
        if(signup) TextField(controller:username,autocorrect:false,decoration:const InputDecoration(labelText:'اسم المستخدم الفريد',hintText:'@username',helperText:'يبدأ بـ @، أحرف إنجليزية وأرقام وشرطة سفلية')),
        TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'البريد الإلكتروني')),
        TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'كلمة المرور')),
        if(message!=null) Text(message!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        const SizedBox(height:16),FilledButton(onPressed:busy?null:submit,child:Text(signup?'إنشاء الحساب':'دخول')),
        TextButton(onPressed:()=>setState(()=>signup=!signup),child:Text(signup?'لدي حساب':'إنشاء حساب جديد')),
      ]))));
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
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(title),actions:[if(_isAdmin) IconButton(tooltip:'إدارة الحسابات',icon:const Icon(Icons.admin_panel_settings_outlined),onPressed:_createAccount),IconButton(tooltip:'تسجيل الخروج',icon:const Icon(Icons.logout),onPressed:()=>StudyBoxAuthService.signOut())]),
    body:module==_Module.files?const _Files():_Records(module:module),
    bottomNavigationBar:NavigationBar(selectedIndex:module.index,onDestinationSelected:(i)=>setState(()=>module=_Module.values[i]),destinations:const[
      NavigationDestination(icon:Icon(Icons.checklist),label:'المهام'),
      NavigationDestination(icon:Icon(Icons.calendar_month),label:'التقويم'),
      NavigationDestination(icon:Icon(Icons.quiz_outlined),label:'الاختبارات'),
      NavigationDestination(icon:Icon(Icons.notifications_outlined),label:'التنبيهات'),
      NavigationDestination(icon:Icon(Icons.folder_outlined),label:'الملفات'),
    ]));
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
