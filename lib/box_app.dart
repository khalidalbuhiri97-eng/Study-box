import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/box_backend.dart';

class BoxApp extends StatelessWidget {
  const BoxApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Box',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: fl.GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF064BFF),
            brightness: Brightness.light,
          ).copyWith(primary: const Color(0xFF064BFF), secondary: const Color(0xFF08C5F4), tertiary: const Color(0xFF713CFF)),
          scaffoldBackgroundColor: const Color(0xFFF3F7FF),
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: Color(0xFF075BFF),
            selectionColor: Color(0x33075BFF),
            selectionHandleColor: Color(0xFF08BCEB),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF075BFF),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFDDEBFF),
            labelTextStyle: WidgetStateProperty.resolveWith((states) =>
              TextStyle(
                fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
                color: states.contains(WidgetState.selected) ? const Color(0xFF075BFF) : const Color(0xFF66718F),
              )),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF8FAFF),
            foregroundColor: Color(0xFF102044),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xFFE2E9FA)),
            ),
            margin: EdgeInsets.zero,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFDCE4F5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFDCE4F5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF075BFF), width: 1.6),
            ),
          ),
        ),
        home: const _BootstrapGate(),
      );
}

class _BootstrapGate extends StatefulWidget {
  const _BootstrapGate();

  @override
  State<_BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<_BootstrapGate> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = BoxBackend.initialize();
  }

  void _retry() => setState(() => _initialization = BoxBackend.initialize());

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('جارٍ تشغيل Box'),
                  ],
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_rounded, size: 52),
                      const SizedBox(height: 16),
                      const Text('تعذر الاتصال بخدمات Box',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      const Text('تحقق من الإنترنت ثم أعد المحاولة.', textAlign: TextAlign.center),
                      const SizedBox(height: 18),
                      FilledButton(onPressed: _retry, child: const Text('إعادة المحاولة')),
                    ],
                  ),
                ),
              ),
            );
          }
          return StreamBuilder<AuthState>(
            stream: BoxBackend.client.auth.onAuthStateChange,
            builder: (context, snapshot) => BoxBackend.client.auth.currentUser == null
                ? const AuthScreen()
                : const HomeScreen(),
          );
        },
      );
}
