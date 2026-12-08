import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'backend.dart';

class BoxChatPage extends StatefulWidget {
  const BoxChatPage({super.key});
  @override State<BoxChatPage> createState() => _BoxChatPageState();
}
class _BoxChatPageState extends State<BoxChatPage> {
  final db = StudyBoxBackend.client;
  List<Map<String,dynamic>> rows = [];
  bool loading = true;
  String? error;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading=true; error=null; });
    try {
      final uid=db.auth.currentUser!.id;
      final links=await db.from('box_conversation_members').select('conversation_id').eq('user_id',uid);
      final ids=(links as List).map((e)=>e['conversation_id'].toString()).toList();
      final data=ids.isEmpty ? <Map<String,dynamic>>[] :
        (await db.from('box_conversations').select().inFilter('id',ids).order('last_message_at',ascending:false)).cast<Map<String,dynamic>>();
      if(mounted)setState((){rows=data;loading=false;});
    } catch(e) { if(mounted)setState((){error=e.toString();loading=false;}); }
  }
  Future<void> newDirect() async {
    final username=TextEditingController(text:'@');
    List<Map<String,dynamic>> matches=[];
    String? selected;
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      title:const Text('محادثة جديدة'),
      content:SizedBox(width:400,child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:username,decoration:const InputDecoration(labelText:'اسم المستخدم',hintText:'@username')),
        Align(alignment:Alignment.centerLeft,child:TextButton.icon(
          onPressed:()async{final q=username.text.trim().toLowerCase();if(q.length<2)return;
            try{final r=await db.rpc('search_profiles_by_username',params:{'search_prefix':q});setDialog(()=>matches=(r as List).cast<Map<String,dynamic>>());}catch(_){setDialog(()=>matches=[]);}},
          icon:const Icon(Icons.search),label:const Text('بحث'))),
        ...matches.map((m)=>ListTile(title:Text(m['display_name']?.toString().isNotEmpty==true?m['display_name'].toString():m['username'].toString()),
          subtitle:Text(m['username'].toString()),selected:selected==m['user_id'].toString(),
          onTap:()=>setDialog(()=>selected=m['user_id'].toString()))),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        FilledButton(onPressed:selected==null?null:()async{
          try{final id=await db.rpc('box_create_conversation',params:{'p_kind':'direct','p_title':null,'p_member_ids':[selected]});
            if(!ctx.mounted)return;Navigator.pop(ctx);await load();
            final conv=rows.firstWhere((r)=>r['id'].toString()==id.toString(),orElse:()=>{'id':id.toString(),'kind':'direct'});
            if(mounted)open(conv);
          }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('تعذر إنشاء المحادثة: '+e.toString())));}
        },child:const Text('فتح المحادثة')),
      ],
    )));
    username.dispose();
  }
  void open(Map<String,dynamic> row){Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>BoxConversationPage(conversation:row))).then((_)=>load());}
  String label(Map<String,dynamic> r)=>r['title']?.toString().isNotEmpty==true?r['title'].toString():r['kind']=='direct'?'محادثة مباشرة':'مجموعة';
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('المحادثات'),actions:[IconButton(onPressed:newDirect,icon:const Icon(Icons.edit_square),tooltip:'محادثة جديدة')]),
    body:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Text('تعذر تحميل المحادثات: '+error!)):
      rows.isEmpty?Center(child:FilledButton.icon(onPressed:newDirect,icon:const Icon(Icons.add),label:const Text('بدء محادثة'))):
      RefreshIndicator(onRefresh:load,child:ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const Divider(height:1),
        itemBuilder:(_,i){final r=rows[i];return ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),
          title:Text(label(r)),subtitle:Text(r['kind']=='direct'?'محادثة خاصة':r['kind']=='channel'?'قناة':'مجموعة'),
          trailing:const Icon(Icons.chevron_right),onTap:()=>open(r));})),
    floatingActionButton:FloatingActionButton(onPressed:newDirect,child:const Icon(Icons.add)));
}

class BoxConversationPage extends StatefulWidget {
  const BoxConversationPage({super.key,required this.conversation});
  final Map<String,dynamic> conversation;
  @override State<BoxConversationPage> createState()=>_BoxConversationPageState();
}
class _BoxConversationPageState extends State<BoxConversationPage> {
  final db=StudyBoxBackend.client, text=TextEditingController(), scroll=ScrollController();
  List<Map<String,dynamic>> messages=[];
  RealtimeChannel? channel;
  bool loading=true,sending=false;
  String get id=>widget.conversation['id'].toString();
  String get uid=>db.auth.currentUser!.id;
  @override void initState(){super.initState();load();channel=db.channel('box-chat-'+id)
    .onPostgresChanges(event:PostgresChangeEvent.insert,schema:'public',table:'box_messages',
      filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'conversation_id',value:id),
      callback:(p){final r=Map<String,dynamic>.from(p.newRecord);if(!mounted||messages.any((m)=>m['id']==r['id']))return;setState(()=>messages.add(r));bottom();})
    .subscribe();}
  @override void dispose(){channel?.unsubscribe();text.dispose();scroll.dispose();super.dispose();}
  Future<void> load()async{try{final r=await db.from('box_messages').select().eq('conversation_id',id).isFilter('deleted_at',null).order('created_at').limit(300);
    if(mounted)setState((){messages=(r as List).cast<Map<String,dynamic>>();loading=false;});
    await db.from('box_conversation_members').update({'last_read_at':DateTime.now().toUtc().toIso8601String()}).eq('conversation_id',id).eq('user_id',uid);
    WidgetsBinding.instance.addPostFrameCallback((_)=>bottom());
  }catch(e){if(mounted)setState(()=>loading=false);if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تحميل الرسائل: '+e.toString())));}}
  void bottom(){if(scroll.hasClients)scroll.animateTo(scroll.position.maxScrollExtent,duration:const Duration(milliseconds:180),curve:Curves.easeOut);}
  Future<void> send()async{final body=text.text.trim();if(body.isEmpty||sending)return;setState(()=>sending=true);text.clear();
    try{final r=await db.from('box_messages').insert({'conversation_id':id,'sender_id':uid,'body':body}).select().single();
      if(mounted&&!messages.any((m)=>m['id']==r['id']))setState(()=>messages.add(r));bottom();
    }catch(e){text.text=body;if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('فشل إرسال الرسالة: '+e.toString())));}
    finally{if(mounted)setState(()=>sending=false);}}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.conversation['title']?.toString().isNotEmpty==true?widget.conversation['title'].toString():'محادثة Box')),
    body:Column(children:[
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):messages.isEmpty?const Center(child:Text('ابدأ المحادثة برسالة جديدة')):
        ListView.builder(controller:scroll,padding:const EdgeInsets.all(12),itemCount:messages.length,itemBuilder:(_,i){
          final m=messages[i],mine=m['sender_id']==uid,deleted=m['deleted_at']!=null;
          return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(
            margin:const EdgeInsets.symmetric(vertical:4),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),
            constraints:BoxConstraints(maxWidth:MediaQuery.of(context).size.width*.78),
            decoration:BoxDecoration(color:mine?Theme.of(context).colorScheme.primaryContainer:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
              Text(deleted?'تم حذف الرسالة':m['body']?.toString()??''),
              Text(_time(m['created_at']),style:Theme.of(context).textTheme.labelSmall),
            ])));
        })),
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
        Expanded(child:TextField(controller:text,minLines:1,maxLines:5,textInputAction:TextInputAction.send,onSubmitted:(_)=>send(),
          decoration:const InputDecoration(hintText:'اكتب رسالة...',border:OutlineInputBorder(),isDense:true))),
        const SizedBox(width:8),IconButton.filled(onPressed:sending?null:send,icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.send)),
      ]))),
    ]));
  String _time(dynamic raw){final d=DateTime.tryParse(raw?.toString()??'')?.toLocal();if(d==null)return '';return d.hour.toString().padLeft(2,'0')+':'+d.minute.toString().padLeft(2,'0');}
}
