import 'package:file_picker/file_picker.dart';
import 'package:mime/mime.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'backend.dart';

class BoxChatPage extends StatefulWidget {
  const BoxChatPage({super.key});
  @override State<BoxChatPage> createState()=>_BoxChatPageState();
}
class _BoxChatPageState extends State<BoxChatPage>{
  final db=StudyBoxBackend.client,search=TextEditingController();
  List<Map<String,dynamic>> rows=[];
  bool loading=true;String? error;RealtimeChannel? channel;
  @override void initState(){super.initState();load();channel=db.channel('box-conversation-list-'+db.auth.currentUser!.id).onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'box_conversations',callback:(_)=>load()).subscribe();}
  @override void dispose(){channel?.unsubscribe();search.dispose();super.dispose();}
  Future<void> load()async{
    setState(()=>loading=true);
    try{
      final links=await db.from('box_conversation_members').select('conversation_id').eq('user_id',db.auth.currentUser!.id);
      final ids=(links as List).map((e)=>e['conversation_id'].toString()).toList();
      final data=ids.isEmpty?<Map<String,dynamic>>[]:(await db.from('box_conversations').select().inFilter('id',ids).eq('is_archived',false).order('last_message_at',ascending:false)).cast<Map<String,dynamic>>();
      if(mounted)setState(()=>rows=data);
    }catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> newConversation()async{
    final title=TextEditingController(),query=TextEditingController();
    String kind='group';List<Map<String,dynamic>> matches=[];final selected=<String>{};
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:const Text('إنشاء محادثة أو قناة'),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:kind,decoration:const InputDecoration(labelText:'النوع'),items:const[
          DropdownMenuItem(value:'group',child:Text('مجموعة طلابية')),
          DropdownMenuItem(value:'channel',child:Text('قناة إعلانات')),
          DropdownMenuItem(value:'direct',child:Text('محادثة خاصة')),
        ],onChanged:(v)=>update(()=>kind=v??'group')),
        if(kind!='direct')TextField(controller:title,onChanged:(_)=>update((){}),decoration:const InputDecoration(labelText:'اسم المجموعة أو القناة')),
        const SizedBox(height:10),
        TextField(controller:query,decoration:const InputDecoration(labelText:'ابحث عن أعضاء باسم المستخدم',hintText:'@username')),
        Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{
          final q=query.text.trim().toLowerCase();if(q.length<2)return;
          try{final r=await db.rpc('search_profiles_by_username',params:{'search_prefix':q});update(()=>matches=(r as List).cast<Map<String,dynamic>>());}catch(_){update(()=>matches=[]);}
        },icon:const Icon(Icons.search),label:const Text('بحث عن مستخدم'))),
        ...matches.map((m){final id=m['user_id'].toString();return CheckboxListTile(value:selected.contains(id),title:Text(m['display_name']?.toString().isNotEmpty==true?m['display_name'].toString():m['username'].toString()),subtitle:Text(m['username'].toString()),onChanged:(v)=>update(()=>v==true?selected.add(id):selected.remove(id)));}),
        Text('الأعضاء المحددون: '+selected.length.toString(),style:Theme.of(ctx).textTheme.bodySmall),
      ]))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        FilledButton(onPressed:(kind=='direct'&&selected.length!=1)||(kind!='direct'&&title.text.trim().isEmpty)?null:()async{
          try{
            final id=await db.rpc('box_create_conversation',params:{'p_kind':kind,'p_title':kind=='direct'?null:title.text.trim(),'p_member_ids':selected.toList()});
            if(!ctx.mounted)return;Navigator.pop(ctx);await load();
            final row=rows.firstWhere((r)=>r['id'].toString()==id.toString(),orElse:()=>{'id':id.toString(),'kind':kind,'title':title.text.trim()});
            if(mounted)open(row);
          }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('تعذر إنشاء المحادثة: '+e.toString())));}
        },child:const Text('إنشاء وفتح')),
      ],
    )));
    title.dispose();query.dispose();
  }
  void open(Map<String,dynamic> row){Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>BoxConversationPage(conversation:row))).then((_)=>load());}
  String label(Map<String,dynamic> r)=>r['title']?.toString().isNotEmpty==true?r['title'].toString():r['kind']=='direct'?'محادثة خاصة':'محادثة طلابية';
  @override Widget build(BuildContext context){
    final filtered=rows.where((r)=>label(r).toLowerCase().contains(search.text.trim().toLowerCase())).toList();
    return Directionality(textDirection:TextDirection.rtl,child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(14,8,14,12),child:Row(children:[
        Expanded(child:TextField(controller:search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'ابحث في القنوات والمجموعات',isDense:true))),
        const SizedBox(width:8),IconButton.filledTonal(tooltip:'إنشاء محادثة أو قناة',onPressed:newConversation,icon:const Icon(Icons.add_comment_outlined)),
      ])),
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Text('تعذر تحميل المحادثات: '+error!)):filtered.isEmpty?Center(child:FilledButton.icon(onPressed:newConversation,icon:const Icon(Icons.add),label:const Text('إنشاء أول مجموعة أو قناة'))):RefreshIndicator(onRefresh:load,child:ListView.separated(itemCount:filtered.length,separatorBuilder:(_,__)=>const Divider(height:1),itemBuilder:(_,i){final r=filtered[i];final kind=r['kind'];return ListTile(leading:CircleAvatar(backgroundColor:Theme.of(context).colorScheme.primaryContainer,child:Icon(kind=='channel'?Icons.campaign_outlined:kind=='group'?Icons.groups_2_outlined:Icons.person_outline)),title:Text(label(r),style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(kind=='channel'?'قناة إعلانات رسمية':kind=='group'?'مجموعة طلابية':'محادثة خاصة'),trailing:const Icon(Icons.chevron_left),onTap:()=>open(r));}))),
    ]));
  }
}

class BoxConversationPage extends StatefulWidget {
  const BoxConversationPage({super.key,required this.conversation});
  final Map<String,dynamic> conversation;
  @override State<BoxConversationPage> createState()=>_BoxConversationPageState();
}
class _BoxConversationPageState extends State<BoxConversationPage>{
  final db=StudyBoxBackend.client,text=TextEditingController(),scroll=ScrollController();
  List<Map<String,dynamic>> messages=[];
  RealtimeChannel? channel;bool loading=true,sending=false;
  String? replyId,replyBody;
  String get id=>widget.conversation['id'].toString();
  String get uid=>db.auth.currentUser!.id;
  @override void initState(){super.initState();load();channel=db.channel('box-chat-'+id).onPostgresChanges(event:PostgresChangeEvent.insert,schema:'public',table:'box_messages',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'conversation_id',value:id),callback:(p){final r=Map<String,dynamic>.from(p.newRecord);if(!mounted||messages.any((m)=>m['id']==r['id']))return;setState(()=>messages.add(r));bottom();}).subscribe();}
  @override void dispose(){channel?.unsubscribe();text.dispose();scroll.dispose();super.dispose();}
  Future<void> load()async{try{final r=await db.from('box_messages').select().eq('conversation_id',id).isFilter('deleted_at',null).order('created_at').limit(300);if(mounted)setState((){messages=(r as List).cast<Map<String,dynamic>>();loading=false;});await db.from('box_conversation_members').update({'last_read_at':DateTime.now().toUtc().toIso8601String()}).eq('conversation_id',id).eq('user_id',uid);WidgetsBinding.instance.addPostFrameCallback((_)=>bottom());}catch(e){if(mounted)setState(()=>loading=false);if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تحميل الرسائل: '+e.toString())));}}
  void bottom(){if(scroll.hasClients)scroll.animateTo(scroll.position.maxScrollExtent,duration:const Duration(milliseconds:180),curve:Curves.easeOut);}
  Future<void> send()async{final body=text.text.trim();if(body.isEmpty||sending)return;setState(()=>sending=true);text.clear();try{final payload=<String,dynamic>{'conversation_id':id,'sender_id':uid,'body':body};if(replyId!=null)payload['reply_to_id']=replyId;final r=await db.from('box_messages').insert(payload).select().single();if(mounted&&!messages.any((m)=>m['id']==r['id']))setState(()=>messages.add(r));setState(() { replyId=null; replyBody=null; });bottom();}catch(e){text.text=body;if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('فشل إرسال الرسالة: '+e.toString())));}finally{if(mounted)setState(()=>sending=false);}}
  Future<void> attach()async{
    final f=await FilePicker.pickFile();if(f==null)return;
    try{
      final bytes=await f.readAsBytes(),uid= db.auth.currentUser!.id;
      if(bytes.length>50*1024*1024)throw Exception('الحد الأقصى للمرفق 50 ميجابايت');
      final safe=f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'),'_');
      final path=id+'/'+uid+'/'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+safe;
      await db.storage.from('box-chat-files').uploadBinary(path,bytes,fileOptions:FileOptions(contentType:lookupMimeType(f.name)??'application/octet-stream'));
      final msg=await db.from('box_messages').insert({'conversation_id':id,'sender_id':uid,'body':f.name,'message_type':'file'}).select().single();
      await db.from('box_message_attachments').insert({'message_id':msg['id'],'conversation_id':id,'uploaded_by':uid,'file_name':f.name,'object_path':path,'size_bytes':bytes.length});
      if(mounted){setState(()=>messages.add(msg));bottom();}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('فشل إرفاق الملف: '+e.toString())));}
  }
  Future<void> react(String messageId,String emoji)async{
    try{
      final exists=await db.from('box_message_reactions').select('message_id').eq('message_id',messageId).eq('user_id',uid).eq('emoji',emoji).maybeSingle();
      if(exists==null){await db.from('box_message_reactions').insert({'message_id':messageId,'user_id':uid,'emoji':emoji});}
      else{await db.from('box_message_reactions').delete().eq('message_id',messageId).eq('user_id',uid).eq('emoji',emoji);}
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تم تحديث التفاعل '+emoji),duration:const Duration(milliseconds:900)));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر إضافة التفاعل: '+e.toString())));}
  }
  Future<void> openAttachment(String messageId)async{
    try{final r=await db.from('box_message_attachments').select().eq('message_id',messageId).maybeSingle();if(r==null)return;final url=await db.storage.from('box-chat-files').createSignedUrl(r['object_path'].toString(),300);await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر فتح المرفق: '+e.toString())));}
  }
  void messageActions(Map<String,dynamic> m){
    showModalBottomSheet<void>(context:context,builder:(c)=>SafeArea(child:Wrap(children:[
      ListTile(leading:const Icon(Icons.reply),title:const Text('الرد على الرسالة'),onTap:(){Navigator.pop(c);setState(() { replyId=m['id'].toString(); replyBody=m['body'].toString(); });}),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Wrap(spacing:10,children:['👍','❤️','😂','👏','🎓','🔥'].map((e)=>ActionChip(label:Text(e),onPressed:(){Navigator.pop(c);react(m['id'].toString(),e);})).toList())),
      if(m['sender_id']==uid)ListTile(leading:const Icon(Icons.delete_outline),title:const Text('حذف الرسالة'),onTap:()async{Navigator.pop(c);await db.from('box_messages').update({'deleted_at':DateTime.now().toUtc().toIso8601String(),'body':'','message_type':'system'}).eq('id',m['id'].toString());load();}),
    ])));
  }
  String time(dynamic raw){final d=DateTime.tryParse(raw?.toString()??'')?.toLocal();if(d==null)return '';return d.hour.toString().padLeft(2,'0')+':'+d.minute.toString().padLeft(2,'0');}
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    appBar:AppBar(title:Text(widget.conversation['title']?.toString().isNotEmpty==true?widget.conversation['title'].toString():'محادثة Box')),
    body:Column(children:[
      Expanded(child:loading?const Center(child:CircularProgressIndicator()):messages.isEmpty?const Center(child:Text('ابدأ المحادثة برسالة جديدة')):ListView.builder(controller:scroll,padding:const EdgeInsets.all(12),itemCount:messages.length,itemBuilder:(_,i){
        final m=messages[i],mine=m['sender_id']==uid,deleted=m['deleted_at']!=null,isFile=m['message_type']=='file';
        return GestureDetector(onLongPress:()=>messageActions(m),child:Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.symmetric(vertical:4),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),constraints:BoxConstraints(maxWidth:MediaQuery.of(context).size.width*.82),decoration:BoxDecoration(color:mine?Theme.of(context).colorScheme.primaryContainer:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
          if(m['reply_to_id']!=null)const Text('رد على رسالة سابقة',style:TextStyle(fontSize:10,color:Colors.blueGrey)),
          if(isFile&&!deleted)InkWell(onTap:()=>openAttachment(m['id'].toString()),child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.attach_file),Flexible(child:Text(m['body'].toString(),overflow:TextOverflow.ellipsis))]))else Text(deleted?'تم حذف الرسالة':m['body']?.toString()??''),
          Row(mainAxisSize:MainAxisSize.min,children:[Text(time(m['created_at']),style:Theme.of(context).textTheme.labelSmall),const SizedBox(width:8),IconButton(visualDensity:VisualDensity.compact,constraints:const BoxConstraints(),tooltip:'رد أو تفاعل',onPressed:()=>messageActions(m),icon:const Icon(Icons.add_reaction_outlined,size:17))]),
        ]))));
      })),
      if(replyId!=null)Container(color:Theme.of(context).colorScheme.secondaryContainer,padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Row(children:[const Icon(Icons.reply,size:18),const SizedBox(width:8),Expanded(child:Text('الرد على: '+(replyBody??''),maxLines:1,overflow:TextOverflow.ellipsis)),IconButton(onPressed:()=>setState(() { replyId=null; replyBody=null; }),icon:const Icon(Icons.close))])),
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
        IconButton(tooltip:'إرفاق ملف',onPressed:attach,icon:const Icon(Icons.attach_file)),
        Expanded(child:TextField(controller:text,minLines:1,maxLines:5,textInputAction:TextInputAction.send,onSubmitted:(_)=>send(),decoration:const InputDecoration(hintText:'اكتب رسالة...',border:OutlineInputBorder(),isDense:true))),
        const SizedBox(width:8),IconButton.filled(onPressed:sending?null:send,icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.send)),
      ]))),
    ]),
  ));
}
