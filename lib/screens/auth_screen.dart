import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/box_backend.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
      _success = false;
    });
    try {
      if (_signUp) {
        final username = _username.text.trim().toLowerCase();
        final response = await BoxBackend.client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {
            'name': _name.text.trim(),
            'username': username.startsWith('@') ? username : '@' + username,
          },
        );
        _message = response.session == null
            ? 'تم إنشاء الحساب. إذا طُلب تأكيد البريد، تحقق من صندوق الوارد.'
            : 'تم إنشاء حسابك بنجاح.';
      } else {
        await BoxBackend.client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      _success = true;
    } on AuthException catch (error) {
      _message = error.message;
    } catch (_) {
      _message = 'تعذر إكمال العملية. تحقق من الاتصال وحاول مجدداً.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _message = 'أدخل بريدك الإلكتروني أولاً.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _success = false;
    });
    try {
      await BoxBackend.client.auth.resetPasswordForEmail(_email.text.trim());
      _message = 'إذا كان البريد مسجلاً، فسيصلك رابط إعادة تعيين كلمة المرور.';
      _success = true;
    } catch (_) {
      _message = 'تعذر إرسال رابط الاستعادة. حاول لاحقاً.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF062D92), Color(0xFF075BFF), Color(0xFF12B9F4), Color(0xFF5639D8)],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              color: const Color(0xFF071A4B),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF075BFF).withValues(alpha: .28),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/file_0000000082dc8211bb593306c1aecced.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text('Box', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
                          const SizedBox(height: 5),
                          const Text('مساحتك للتواصل والتنظيم في مكان واحد',
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .9))),
                          const SizedBox(height: 22),
                          Card(
                            color: Colors.white,
                            elevation: 16,
                            shadowColor: const Color(0x33075BFF),
                            child: Padding(
                              padding: const EdgeInsets.all(22),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(_signUp ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 5),
                                    Text(_signUp ? 'أنشئ حسابك وابدأ باستخدام Box' : 'سجّل الدخول للمتابعة إلى حسابك',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(color: Color(0xFF66718F))),
                                    const SizedBox(height: 20),
                                    if (_signUp) ...[
                                      TextFormField(
                                        controller: _name,
                                        textDirection: TextDirection.rtl,
                                        decoration: const InputDecoration(
                                          labelText: 'الاسم',
                                          prefixIcon: Icon(Icons.person_outline),
                                        ),
                                        validator: (value) =>
                                            value == null || value.trim().isEmpty ? 'أدخل اسمك' : null,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _username,
                                        textDirection: TextDirection.ltr,
                                        autocorrect: false,
                                        decoration: const InputDecoration(
                                          labelText: 'اسم المستخدم',
                                          hintText: '@username',
                                          prefixIcon: Icon(Icons.alternate_email),
                                        ),
                                        validator: (value) {
                                          final normalized = (value ?? '').trim().toLowerCase();
                                          if (!RegExp(r'^@?[a-z][a-z0-9_]{2,29}$').hasMatch(normalized)) {
                                            return 'استخدم 3 إلى 30 حرفاً إنجليزياً أو رقماً أو _';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    TextFormField(
                                      controller: _email,
                                      keyboardType: TextInputType.emailAddress,
                                      textDirection: TextDirection.ltr,
                                      autocorrect: false,
                                      decoration: const InputDecoration(
                                        labelText: 'البريد الإلكتروني',
                                        prefixIcon: Icon(Icons.mail_outline),
                                      ),
                                      validator: (value) {
                                        final email = (value ?? '').trim();
                                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                                          return 'أدخل بريداً إلكترونياً صحيحاً';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _password,
                                      textDirection: TextDirection.ltr,
                                      obscureText: _hidePassword,
                                      decoration: InputDecoration(
                                        labelText: 'كلمة المرور',
                                        prefixIcon: const Icon(Icons.lock_outline),
                                        suffixIcon: IconButton(
                                          tooltip: _hidePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                                          onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                          icon: Icon(_hidePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined),
                                        ),
                                      ),
                                      validator: (value) => (value ?? '').length < 6
                                          ? 'كلمة المرور يجب ألا تقل عن 6 أحرف'
                                          : null,
                                    ),
                                    if (!_signUp)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton(
                                          onPressed: _busy ? null : _resetPassword,
                                          child: const Text('نسيت كلمة المرور؟'),
                                        ),
                                      ),
                                    if (_message != null) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _success ? const Color(0xFFE7F7EF) : const Color(0xFFFFEEEE),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(_message!, textAlign: TextAlign.right,
                                            style: TextStyle(color: _success
                                                ? const Color(0xFF176B43)
                                                : const Color(0xFF9D2727))),
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    Container(
                                      height: 56,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFF173BFF), Color(0xFF00BDF2)],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF075BFF).withValues(alpha: .25),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          disabledBackgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(18),
                                          ),
                                        ),
                                        onPressed: _busy ? null : _submit,
                                        child: _busy
                                            ? const SizedBox(
                                                width: 22, height: 22,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                            : Text(_signUp ? 'إنشاء الحساب' : 'تسجيل الدخول',
                                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _busy ? null : () => setState(() {
                                        _signUp = !_signUp;
                                        _message = null;
                                        _success = false;
                                      }),
                                      child: Text(_signUp
                                          ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                                          : 'ليس لديك حساب؟ إنشاء حساب جديد'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text('Box • تواصل • مجموعات • ملفات',
                              style: TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
