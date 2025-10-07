import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

// 🔑 إضافة استيراد حزم Hive
import 'package:hive_flutter/hive_flutter.dart';

// Import screens
import 'screens/login_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/employee_dashboard.dart';
import 'screens/super_admin_dashboard.dart';
import 'dart:ui' as ui;

// 🔑 استيراد مدير الحالة المالية
import 'state/financial_state_manager.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🟢 الخطوة 1: تهيئة Hive للتخزين المحلي (لتمكين الـ Caching)
  await Hive.initFlutter();
  // 🟢 الخطوة 2: افتح Box للتخزين المحلي (بنفس الاسم المُستخدم في DataService)
  await Hive.openBox('cacheBox');
    
  // تم تحديث قيم التهيئة بمفاتيح التطبيق الصحيحة من Back4App
  await Parse().initialize(
    'hkVolgUWhcLQxNka0GTCz5WDIefy4sfWPdtRykAS', // Application ID
    'https://parseapi.back4app.com',
    clientKey: 'Q5ULRbGLckHmHiCfJhnevAkkN0wvY6nwXpMhy7YX', // Client Key
    debug: true,
    liveQueryUrl: 'wss://hkVolgUWhcLQxNka0GTCz5WWhcLQxNka0GTCz5WDIefy4sfWPdtRykAS.back4app.io',
    autoSendSessionId: true,
  );

  // 🔑 ربط مدير الحالة بالتطبيق قبل تشغيله
  runApp(
    ChangeNotifierProvider(
      // إنشاء نسخة واحدة من مدير الحالة المالية
      create: (context) => FinancialStateManager(), 
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نظام إدارة المكتبة',
      debugShowCheckedModeBanner: false,
        
      // تحسين الثيم
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        primaryColor: Colors.indigo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        cardTheme: CardTheme.of(context).copyWith( // تصحيح بسيط لاستخدام CardTheme بشكل أفضل
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
        
      // الثيم المظلم
      darkTheme: ThemeData(
        primarySwatch: Colors.indigo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        cardTheme: CardTheme.of(context).copyWith( // تصحيح بسيط لاستخدام CardTheme بشكل أفضل
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
        
      themeMode: ThemeMode.system,
        
      // دعم اللغة العربية
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar', 'SA'), // العربية
        Locale('en', 'US'), // الإنجليزية
      ],
      locale: const Locale('ar', 'SA'),
        
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> 
    with SingleTickerProviderStateMixin {
      
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    ));
    
    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ));

    _controller.forward();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    // انتظار 3 ثواني للسبلاش
    await Future.delayed(const Duration(seconds: 3));
    
    final currentUser = await ParseUser.currentUser() as ParseUser?;
    
    if (mounted) {
      if (currentUser != null && currentUser.get('sessionToken') != null) {
        // المستخدم مسجل دخول
        _navigateToAppropriateScreen(currentUser);
      } else {
        // المستخدم غير مسجل دخول
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  void _navigateToAppropriateScreen(ParseUser user) {
    final String role = user.get<String>('role') ?? 'employee';
    Widget nextScreen;

    switch (role.toLowerCase()) {
      case 'superadmin':
        nextScreen = const SuperAdminDashboard();
        break;
      case 'admin':
        nextScreen = const AdminDashboard();
        break;
      case 'employee':
      default:
        nextScreen = const EmployeeDashboard();
        break;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.indigo,
        body: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.library_books,
                          size: 60,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'نظام إدارة المكتبة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'إدارة شاملة للمشتركين والمنتجات',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 40),
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}