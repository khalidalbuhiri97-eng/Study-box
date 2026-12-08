import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'backend.dart';
import 'auth_service.dart';
import 'chat.dart';

const _blue = Color(0xFF315C9B);
enum _Tab { home, chat, schedule, files, alerts }

class StudentPlatformPage extends StatefulWidget {
  const StudentPlatformPage({super.key});
  @override State<StudentPlatformPage> createState() => _StudentPlatformPageState();
}
class _StudentPlatformPageState extends State<StudentPlatformPage> {
  _Tab tab = _Tab.home;
  Map<String,dynamic> profile = {};
  List<Map<String,dynamic>> roles = [], memberships = [], notices = [], lessons = [], exams = [];
  bool loading = true, admin = false, rep = false;
  int unread = 0;
  String? batchId, batchName;
  String previewRole = 'auto';
  String get uid => StudyBoxBackend.client.auth.currentUser!.id;
  String get userName => profile['display_name']?.toString().isNotEmpty == true ? profile['display_name'].toString() : 'طالب';
  @override void initState() { super.initState(); refresh(); }

  Future<void> refresh() async {
    setState(() => loading = true);
    try {
      final db = StudyBoxBackend.client;
      profile = await db.from('profiles').select().eq('user_id',uid).maybeSingle() ?? {};
      roles = (await db.from('user_roles').select('role').eq('user_id',uid) as List).cast<Map<String,dynamic>>();
      memberships = (await db.from('student_batch_members').select('batch_id,member_role,student_batches(name)').eq('user_id',uid) as List).cast<Map<String,dynamic>>();
      admin = roles.any((r) => r['role'] == 'admin');
      rep = memberships.any((r) => r['member_role'] == 'representative');
      final alertRows = await db.from('alerts').select('id,status').eq('user_id',uid);
      unread = (alertRows as List).where((r) => r['status'] != 'read' && r['status'] != 'completed').length;
      if (memberships.isNotEmpty) {
        final m = memberships.first;
        batchId = m['batch_id'].toString();
        batchName = (m['batches'] as Map?)?['name']?.toString();
        final result = await Future.wait([
          db.from('batch_announcements').select().eq('batch_id',batchId!).order('created_at',ascending:false).limit(6),
          db.from('batch_schedule_items').select().eq('batch_id',batchId!).order('weekday').order('starts_at'),
          db.from('batch_exams').select().eq('batch_id',batchId!).gte('starts_at',DateTime.now().toUtc().toIso8601String()).order('starts_at').limit(6),
        ]);
        notices = (result[0] as List).cast<Map<String,dynamic>>();
        lessons = (result[1] as List).cast<Map<String,dynamic>>();
        exams = (result[2] as List).cast<Map<String,dynamic>>();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تحديث البيانات: ' + e.toString())));
    }
    if (mounted) setState(() => loading = false);
  }

  String get title => ['لوحة الدفعة','القنوات والمجموعات','الجداول والاختبارات','الملفات','التنبيهات'][tab.index];
  @override Widget build(BuildContext context) => Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    backgroundColor:const Color(0xFFF3F7FC),
    appBar:AppBar(backgroundColor:Colors.white,foregroundColor:const Color(0xFF20324D),elevation:0,
      title:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(title,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
        Text(batchName ?? 'المساحة الطلابية',style:const TextStyle(fontSize:11,color:Colors.blueGrey)),
      ]),
      actions:[
        IconButton(onPressed:notifications,tooltip:'التنبيهات',icon:Badge(isLabelVisible:unread>0,label:Text(unread.toString()),child:const Icon(Icons.notifications_none))),
        IconButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_SettingsPage(profile:profile,onSaved:refresh))),tooltip:'الإعدادات',icon:const Icon(Icons.settings_outlined)),
      ]),
    drawer:drawer(),
    body:loading?const Center(child:CircularProgressIndicator()):switch(tab){
      _Tab.home=>dashboard(),_Tab.chat=>const _ChannelsPage(),_Tab.schedule=>schedulePage(),_Tab.files=>const _FilesPage(),_Tab.alerts=>_AlertsPage(onChanged:refresh),
    },
    bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,indicatorColor:const Color(0xFFDCE9FA),selectedIndex:tab.index,
      onDestinationSelected:(i)=>setState(()=>tab=_Tab.values[i]),destinations:const[
        NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'الرئيسية'),
        NavigationDestination(icon:Icon(Icons.forum_outlined),label:'المحادثات'),
        NavigationDestination(icon:Icon(Icons.calendar_month_outlined),label:'الجداول'),
        NavigationDestination(icon:Icon(Icons.folder_outlined),label:'الملفات'),
        NavigationDestination(icon:Icon(Icons.notifications_none),label:'التنبيهات'),
      ]),
  ));

  Widget drawer()=>Drawer(child:SafeArea(child:Column(children:[
    Container(width:double.infinity,padding:const EdgeInsets.all(20),color:_blue,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const CircleAvatar(backgroundColor:Colors.white,child:Icon(Icons.school,color:_blue)),
      const SizedBox(height:10),Text(userName,style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.bold)),
      Text(StudyBoxBackend.client.auth.currentUser?.email ?? '',style:const TextStyle(color:Colors.white70)),
      Text(admin?'مدير':rep?'مندوب دفعة':'طالب',style:const TextStyle(color:Colors.white)),
      if(batchName!=null)Text(batchName!,style:const TextStyle(color:Colors.white70)),
    ])),
    Expanded(child:ListView(children:[
      tile(Icons.dashboard,'لوحة الدفعة',_Tab.home),tile(Icons.campaign,'القنوات والمجموعات',_Tab.chat),tile(Icons.folder,'الملفات',_Tab.files),
      ListTile(leading:const Icon(Icons.settings),title:const Text('الإعدادات'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_SettingsPage(profile:profile,onSaved:refresh)))),
      if(admin)ListTile(leading:const Icon(Icons.admin_panel_settings,color:_blue),title:const Text('لوحة المدير'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_AdminPage(onSaved:refresh)))),
      if(kDebugMode)ExpansionTile(title:const Text('معاينة الأدوار - تطوير فقط'),leading:const Icon(Icons.developer_mode),subtitle:const Text('لا تغيّر صلاحيات الخادم'),children:[
        for(final r in ['auto','student','representative','admin'])RadioListTile(value:r,groupValue:previewRole,title:Text(r),onChanged:(v)=>setState(()=>previewRole=v!)),
      ]),
    ])),
    ListTile(leading:const Icon(Icons.logout,color:Colors.red),title:const Text('تسجيل الخروج'),onTap:()async{Navigator.pop(context);await StudyBoxAuthService.signOut();}),
  ])));
  Widget tile(IconData icon,String text,_Tab target)=>ListTile(leading:Icon(icon,color:_blue),title:Text(text),onTap:(){Navigator.pop(context);setState(()=>tab=target);});
  Future<void> notifications()async{
    final rows=await StudyBoxBackend.client.from('alerts').select().eq('user_id',uid).order('created_at',ascending:false).limit(25);
    if(!mounted)return;
    showModalBottomSheet(context:context,isScrollControlled:true,showDragHandle:true,builder:(c)=>SizedBox(height:MediaQuery.of(c).size.height*.65,child:ListView(children:[
      const ListTile(title:Text('التنبيهات الأخيرة')),
      for(final r in rows)ListTile(leading:const Icon(Icons.notifications_active_outlined,color:_blue),title:Text(r['title']??''),subtitle:Text(r['body']??''),onTap:()async{await StudyBoxBackend.client.from('alerts').update({'status':'read'}).eq('id',r['id']);}),
    ])));
    refresh();
  }

  Widget dashboard()=>RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF315C9B),Color(0xFF638CC1)]),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('مرحباً، ' + userName + ' 👋',style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)),
      Text(batchName ?? 'مساحتك الدراسية في مكان واحد',style:const TextStyle(color:Colors.white70)),
      const SizedBox(height:15),Text('' + exams.length.toString() + ' اختبارات قادمة     •     ' + notices.length.toString() + ' إعلانات',style:const TextStyle(color:Colors.white)),
    ])),
    const SizedBox(height:18),const Text('الوصول السريع',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
    GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:2.7,children:[
      quick(Icons.forum,'القنوات والمجموعات',()=>setState(()=>tab=_Tab.chat)),
      quick(Icons.calendar_month,'الجداول والاختبارات',()=>setState(()=>tab=_Tab.schedule)),
      quick(Icons.folder,'ملفات المواد',()=>setState(()=>tab=_Tab.files)),
      quick(Icons.notifications,'التنبيهات',()=>setState(()=>tab=_Tab.alerts)),
    ]),
    const SizedBox(height:15),const Text('إعلانات الدفعة',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
    if(batchId==null)empty('لم يتم ربط حسابك بدفعة','اطلب من المدير إضافتك إلى الدفعة.'),
    if(batchId!=null&&notices.isEmpty)empty('لا توجد إعلانات حالياً','ستظهر هنا إعلانات الدفعة الرسمية.'),
    for(final n in notices)Card(child:ListTile(leading:Icon(n['is_urgent']==true?Icons.priority_high:Icons.campaign,color:n['is_urgent']==true?Colors.red:_blue),title:Text(n['title']??''),subtitle:Text(n['body']??''))),
    const SizedBox(height:12),const Text('الاختبارات القادمة',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
    if(exams.isEmpty)empty('لا توجد اختبارات مجدولة','ستظهر المواعيد هنا عند إضافتها.'),
    for(final e in exams)Card(child:ListTile(leading:const Icon(Icons.quiz,color:_blue),title:Text(e['subject']??e['title']??''),subtitle:Text((e['title']??'')+' • '+date(e['starts_at'])))),
    const SizedBox(height:12),const Text('الجدول الأسبوعي',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
    if(lessons.isEmpty)empty('الجدول لم يضاف بعد','سيظهر هنا جدول محاضرات الدفعة.'),
    for(final l in lessons)Card(child:ListTile(leading:const Icon(Icons.schedule,color:_blue),title:Text(l['subject']??''),subtitle:Text(weekday(l['weekday'])+' • '+l['starts_at'].toString()+' – '+l['ends_at'].toString()+' • '+(l['room']??'')))),
    if(rep||admin)Card(color:const Color(0xFFEAF2FC),child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('أدوات مندوب الدفعة',style:TextStyle(fontWeight:FontWeight.bold)),
      Wrap(spacing:6,children:[
        TextButton.icon(onPressed:addNotice,icon:const Icon(Icons.campaign),label:const Text('إعلان')),
        TextButton.icon(onPressed:addLesson,icon:const Icon(Icons.schedule),label:const Text('محاضرة')),
        TextButton.icon(onPressed:addExam,icon:const Icon(Icons.quiz),label:const Text('اختبار')),
      ]),
    ]))),
  ]));
  Widget quick(IconData i,String s,VoidCallback f)=>Card(child:InkWell(onTap:f,borderRadius:BorderRadius.circular(14),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Icon(i,color:_blue),const SizedBox(width:8),Expanded(child:Text(s,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600)))]))));
  Widget empty(String a,String b)=>Card(child:ListTile(leading:const Icon(Icons.info_outline,color:_blue),title:Text(a),subtitle:Text(b)));
  Widget schedulePage()=>ListView(padding:const EdgeInsets.all(14),children:[
    const Text('الجدول الأسبوعي',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
    if(lessons.isEmpty)empty('لا يوجد جدول','يمكن لمندوب الدفعة إضافته.'),
    for(final l in lessons)Card(child:ListTile(title:Text(l['subject']??''),subtitle:Text(weekday(l['weekday'])+' • '+l['starts_at'].toString()+' – '+l['ends_at'].toString()))),
    const SizedBox(height:12),const Text('الاختبارات',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
    if(exams.isEmpty)empty('لا توجد اختبارات','ستظهر هنا الاختبارات القادمة.'),
    for(final e in exams)Card(child:ListTile(title:Text(e['title']??''),subtitle:Text((e['subject']??'')+' • '+date(e['starts_at'])))),
  ]);
  String weekday(dynamic n)=>['الأحد','الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت'][((n as num?)?.toInt()??0).clamp(0,6)];
  String date(dynamic raw){final d=DateTime.tryParse(raw?.toString()??'')?.toLocal();return d==null?'غير محدد':d.year.toString()+'/'+d.month.toString().padLeft(2,'0')+'/'+d.day.toString().padLeft(2,'0');}

  Future<void> addNotice()async{
    final t=TextEditingController(),b=TextEditingController();bool urgent=false;
    final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,setD)=>AlertDialog(title:const Text('إعلان الدفعة'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:t,decoration:const InputDecoration(labelText:'العنوان')),TextField(controller:b,decoration:const InputDecoration(labelText:'التفاصيل'),maxLines:3),
      SwitchListTile(value:urgent,title:const Text('عاجل'),onChanged:(v)=>setD(()=>urgent=v)),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('نشر'))])));
    if(ok==true&&t.text.trim().isNotEmpty)await StudyBoxBackend.client.from('batch_announcements').insert({'batch_id':batchId,'created_by':uid,'title':t.text.trim(),'body':b.text.trim(),'is_urgent':urgent});
    t.dispose();b.dispose();refresh();
  }
  Future<void> addLesson()async{
    final s=TextEditingController(),room=TextEditingController();int day=0;TimeOfDay from=const TimeOfDay(hour:8,minute:0),to=const TimeOfDay(hour:9,minute:0);
    final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,setD)=>AlertDialog(title:const Text('إضافة محاضرة'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:s,decoration:const InputDecoration(labelText:'المادة')),TextField(controller:room,decoration:const InputDecoration(labelText:'القاعة')),
      DropdownButtonFormField<int>(value:day,items:List.generate(7,(i)=>DropdownMenuItem(value:i,child:Text(weekday(i)))),onChanged:(v)=>setD(()=>day=v??0)),
      TextButton(onPressed:()async{final v=await showTimePicker(context:c,initialTime:from);if(v!=null)setD(()=>from=v);},child:Text('من '+from.format(c))),
      TextButton(onPressed:()async{final v=await showTimePicker(context:c,initialTime:to);if(v!=null)setD(()=>to=v);},child:Text('إلى '+to.format(c))),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حفظ'))])));
    String tm(TimeOfDay v)=>v.hour.toString().padLeft(2,'0')+':'+v.minute.toString().padLeft(2,'0')+':00';
    if(ok==true&&s.text.trim().isNotEmpty)await StudyBoxBackend.client.from('batch_schedule_items').insert({'batch_id':batchId,'subject':s.text.trim(),'room':room.text.trim(),'weekday':day,'starts_at':tm(from),'ends_at':tm(to),'created_by':uid});
    s.dispose();room.dispose();refresh();
  }
  Future<void> addExam()async{
    final s=TextEditingController(),t=TextEditingController();DateTime d=DateTime.now().add(const Duration(days:7));
    final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,setD)=>AlertDialog(title:const Text('جدولة اختبار'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:s,decoration:const InputDecoration(labelText:'المادة')),TextField(controller:t,decoration:const InputDecoration(labelText:'عنوان الاختبار')),
      TextButton(onPressed:()async{final v=await showDatePicker(context:c,initialDate:d,firstDate:DateTime.now(),lastDate:DateTime(2100));if(v!=null)setD(()=>d=v);},child:Text(date(d.toIso8601String()))),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حفظ'))])));
    if(ok==true&&s.text.trim().isNotEmpty)await StudyBoxBackend.client.from('batch_exams').insert({'batch_id':batchId,'subject':s.text.trim(),'title':t.text.trim().isEmpty?s.text.trim():t.text.trim(),'starts_at':DateTime(d.year,d.month,d.day,9).toUtc().toIso8601String(),'created_by':uid});
    s.dispose();t.dispose();refresh();
  }
}

class _ChannelsPage extends StatefulWidget {const _ChannelsPage();@override State<_ChannelsPage> createState()=>_ChannelsPageState();}
class _ChannelsPageState extends State<_ChannelsPage>{
  final search=TextEditingController();String filter='all';bool loading=true;List<Map<String,dynamic>> rows=[];
  @override void initState(){super.initState();load();}
  Future<void> load()async{try{final db=StudyBoxBackend.client;final links=await db.from('box_conversation_members').select('conversation_id').eq('user_id',db.auth.currentUser!.id);final ids=(links as List).map((r)=>r['conversation_id'].toString()).toList();rows=ids.isEmpty?[]:(await db.from('box_conversations').select().inFilter('id',ids).order('last_message_at',ascending:false)).cast<Map<String,dynamic>>();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>loading=false);}
  Future<void> create(String kind)async{final t=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(kind=='channel'?'قناة جديدة':'مجموعة جديدة'),content:TextField(controller:t,decoration:const InputDecoration(labelText:'الاسم')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('إنشاء'))]));if(ok==true&&t.text.trim().isNotEmpty){try{await StudyBoxBackend.client.rpc('box_create_conversation',params:{'p_kind':kind,'p_title':t.text.trim(),'p_member_ids':[]});await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}t.dispose();}
  @override Widget build(BuildContext context){final shown=rows.where((r)=>(filter=='all'||r['kind']==filter)&&((r['title']??'').toString().toLowerCase().contains(search.text.toLowerCase()))).toList();return Column(children:[
    Padding(padding:const EdgeInsets.all(14),child:Column(children:[
      TextField(controller:search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'بحث في القنوات والمجموعات')),
      Wrap(spacing:6,children:[for(final v in [('all','الكل'),('channel','القنوات'),('group','المجموعات'),('direct','المحادثات')])ChoiceChip(label:Text(v.$2),selected:filter==v.$1,onSelected:(_)=>setState(()=>filter=v.$1))]),
    ])),
    Expanded(child:loading?const Center(child:CircularProgressIndicator()):ListView(children:[for(final r in shown)ListTile(leading:const Icon(Icons.forum,color:_blue),title:Text(r['title']??'محادثة'),subtitle:Text(r['kind']=='channel'?'قناة':'مجموعة'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BoxConversationPage(conversation:r))).then((_)=>load()))])),
    Wrap(spacing:8,children:[OutlinedButton.icon(onPressed:()=>create('channel'),icon:const Icon(Icons.campaign),label:const Text('قناة')),FilledButton.icon(onPressed:()=>create('group'),icon:const Icon(Icons.group_add),label:const Text('مجموعة')),IconButton(onPressed:load,icon:const Icon(Icons.refresh))]),
  ]);}
}

class _FilesPage extends StatefulWidget {const _FilesPage();@override State<_FilesPage> createState()=>_FilesPageState();}
class _FilesPageState extends State<_FilesPage>{
  Future<List<Map<String,dynamic>>> load()async{final r=await StudyBoxBackend.client.from('files').select().eq('user_id',StudyBoxBackend.client.auth.currentUser!.id).order('created_at',ascending:false);return (r as List).cast<Map<String,dynamic>>();}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:load(),builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text(s.error.toString()));final rows=s.data??[];return ListView(children:[for(final r in rows)ListTile(leading:const Icon(Icons.insert_drive_file,color:_blue),title:Text(r['file_name']??''),subtitle:Text(r['mime_type']??''))]);});
}

class _AlertsPage extends StatefulWidget {const _AlertsPage({required this.onChanged});final VoidCallback onChanged;@override State<_AlertsPage> createState()=>_AlertsPageState();}
class _AlertsPageState extends State<_AlertsPage>{
  Future<List<Map<String,dynamic>>> load()async{final r=await StudyBoxBackend.client.from('alerts').select().eq('user_id',StudyBoxBackend.client.auth.currentUser!.id).order('created_at',ascending:false);return (r as List).cast<Map<String,dynamic>>();}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:load(),builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text(s.error.toString()));final rows=s.data??[];return ListView(children:[for(final r in rows)ListTile(leading:const Icon(Icons.notifications,color:_blue),title:Text(r['title']??''),subtitle:Text(r['body']??''),trailing:r['status']=='read'?const Icon(Icons.done):TextButton(onPressed:()async{await StudyBoxBackend.client.from('alerts').update({'status':'read'}).eq('id',r['id']);widget.onChanged();setState((){});},child:const Text('قراءة')))]);});
}

class _SettingsPage extends StatefulWidget {const _SettingsPage({required this.profile,required this.onSaved});final Map<String,dynamic> profile;final VoidCallback onSaved;@override State<_SettingsPage> createState()=>_SettingsPageState();}
class _SettingsPageState extends State<_SettingsPage>{
  late final name=TextEditingController(text:widget.profile['display_name']?.toString()??'');bool a=true,r=true,c=true,dark=false,busy=false;
  @override void initState(){super.initState();final p=widget.profile['notification_preferences'];if(p is Map){a=p['announcements']??true;r=p['reminders']??true;c=p['chat']??true;}dark=widget.profile['theme_mode']=='dark';}
  @override void dispose(){name.dispose();super.dispose();}
  Future<void> save()async{setState(()=>busy=true);try{await StudyBoxBackend.client.from('profiles').update({'display_name':name.text.trim(),'theme_mode':dark?'dark':'light','notification_preferences':{'announcements':a,'reminders':r,'chat':c}}).eq('user_id',StudyBoxBackend.client.auth.currentUser!.id);widget.onSaved();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ الإعدادات')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>busy=false);}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('الإعدادات')),body:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('الملف الشخصي',style:TextStyle(fontWeight:FontWeight.bold)),TextField(controller:name,decoration:const InputDecoration(labelText:'الاسم الظاهر')),
    const SizedBox(height:16),const Text('التنبيهات',style:TextStyle(fontWeight:FontWeight.bold)),
    SwitchListTile(value:a,title:const Text('إعلانات الدفعة'),onChanged:(v)=>setState(()=>a=v)),SwitchListTile(value:r,title:const Text('تذكير الاختبارات'),onChanged:(v)=>setState(()=>r=v)),SwitchListTile(value:c,title:const Text('رسائل المجموعات'),onChanged:(v)=>setState(()=>c=v)),
    const Text('المظهر',style:TextStyle(fontWeight:FontWeight.bold)),SwitchListTile(value:dark,title:const Text('الوضع الداكن'),subtitle:const Text('يُحفظ الاختيار؛ تطبيق الثيم العام يحتاج استكمالاً.'),onChanged:(v)=>setState(()=>dark=v)),
    FilledButton(onPressed:busy?null:save,child:Text(busy?'جارٍ الحفظ':'حفظ')),
  ]));
}
class _AdminPage extends StatefulWidget {const _AdminPage({required this.onSaved});final VoidCallback onSaved;@override State<_AdminPage> createState()=>_AdminPageState();}
class _AdminPageState extends State<_AdminPage>{
  final name=TextEditingController(),dept=TextEditingController(),year=TextEditingController();bool busy=false;
  Future<void> create()async{if(name.text.trim().isEmpty)return;setState(()=>busy=true);try{final row=await StudyBoxBackend.client.from('batches').insert({'name':name.text.trim(),'department':dept.text.trim(),'cohort':year.text.trim(),'created_by':StudyBoxBackend.client.auth.currentUser!.id}).select().single();await StudyBoxBackend.client.from('student_batch_members').insert({'batch_id':row['id'],'user_id':StudyBoxBackend.client.auth.currentUser!.id,'member_role':'representative'});widget.onSaved();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم إنشاء الدفعة')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>busy=false);}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('لوحة المدير')),body:ListView(padding:const EdgeInsets.all(16),children:[
    const ListTile(leading:Icon(Icons.admin_panel_settings,color:_blue),title:Text('إدارة المنصة'),subtitle:Text('إنشاء الدفعات الدراسية')),
    TextField(controller:name,decoration:const InputDecoration(labelText:'اسم الدفعة')),TextField(controller:dept,decoration:const InputDecoration(labelText:'التخصص')),TextField(controller:year,decoration:const InputDecoration(labelText:'السنة أو المستوى')),
    const SizedBox(height:12),FilledButton(onPressed:busy?null:create,child:const Text('إنشاء الدفعة')),
  ]));
}
