# Box

تطبيق Box للمراسلة والتنظيم، بواجهة أصلية مكتوبة بالكامل بـ Flutter وDart، مع خدمات Supabase للمصادقة والبيانات والتخزين والمحادثات. لا يعتمد التطبيق على React أو Node.js.

## التقنيات

- Flutter وDart فقط لواجهة التطبيق ومنطق الهاتف؛ لا React ولا Node.js ضمن تشغيل التطبيق.
- Supabase Auth وقاعدة PostgreSQL الحالية.
- Supabase Storage للملفات.
- محادثات Box الفورية عبر Supabase Realtime.
- Shorebird لتوزيع تحديثات Dart بعد إصدار Android أساسي متوافق.

## الحفاظ على بيانات المستخدمين

إعادة البناء لا تنشئ مشروع Supabase جديداً ولا تنفذ أي ترحيل أو حذف للبيانات. يحتفظ التطبيق بعنوان مشروع Supabase الحالي ومعرّف الحزمة `com.box.app` ومعرّف Shorebird المسجل.

## تشغيل التطبيق

يتطلب Flutter 3.50.2 وJava 17:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## بناء APK

```bash
flutter build apk --release
```

## Shorebird

بعد تثبيت إصدار Android أساسي مبني من هذه النسخة، يمكن نشر تغييرات Dart المتوافقة باستخدام Shorebird. التغييرات الأصلية في Android أو الإضافات أو إعدادات Gradle تتطلب إصدار APK جديداً، ولا يمكن تمريرها كتحديث Dart فقط.

## الأمان

- مفاتيح Supabase العامة فقط موجودة في تطبيق الهاتف.
- لا يوضع مفتاح Service Role داخل التطبيق.
- صلاحيات الوصول إلى البيانات والملفات يفرضها Supabase RLS وسياسات Storage.
