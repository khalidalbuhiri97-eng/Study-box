import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'backend.dart';
import 'auth_service.dart';
import 'chat.dart';
import 'student_platform.dart';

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
        ? const _SignInPage() : const StudentPlatformPage());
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
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Box')),
    body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:ListView(
      shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
        Image.asset('assets/images/1796727569911.png',width:92,height:92,fit:BoxFit.contain,semanticLabel:'شعار Box'),const SizedBox(height:16),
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
