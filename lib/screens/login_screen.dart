// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin_dashboard.dart';
import 'employee_dashboard.dart';
import 'super_admin_dashboard.dart';
import 'dart:ui' as ui;

import 'signup_screen.dart';
<<<<<<< HEAD
import 'subscription_plans_screen.dart';
=======
import 'subscription_plans_screen.dart'; // ✅ جديد: شاشة خطط الاشتراك
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _checkingActivation = true;
  bool _isAppActivated = false;
  String _activationMessage = 'جاري التحقق من حالة الاشتراك...';
<<<<<<< HEAD
=======
  Map<String, dynamic>? _userSubscription; // ✅ جديد: بيانات اشتراك المستخدم
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

  @override
  void initState() {
    super.initState();
    _checkUserActivation();
  }

<<<<<<< HEAD
  // ✅ التحقق من تفعيل المستخدم - تم التبسيط
  Future<void> _checkUserActivation() async {
    try {
      await _loadSavedCredentials();
      
=======
  // ✅ التحقق من تفعيل المستخدم بناءً على الاشتراك أو الكود
  Future<void> _checkUserActivation() async {
    try {
      // أولاً: تحميل البيانات المحفوظة
      await _loadSavedCredentials();
      
      // ثانياً: إذا كان هناك مستخدم محفوظ، نتحقق من اشتراكه
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString('saved_username');
      
      if (savedUsername != null && savedUsername.isNotEmpty) {
<<<<<<< HEAD
        // إذا كان هناك مستخدم محفوظ، نعرض حالة الاشتراك
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true;
          _activationMessage = 'مرحباً بعودتك، يمكنك تسجيل الدخول';
        });
      } else {
        // لا يوجد مستخدم محفوظ، نعرض شاشة الدخول العادية
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true;
          _activationMessage = 'مرحباً بك، يمكنك تسجيل الدخول أو إنشاء حساب جديد';
        });
      }
    } catch (e) {
      print('خطأ في التحقق من التفعيل: $e');
      setState(() {
        _checkingActivation = false;
        _isAppActivated = true;
        _activationMessage = 'يمكنك متابعة استخدام التطبيق';
      });
    }
  }

=======
        await _verifyUserSubscription(savedUsername);
      } else {
        // لا يوجد مستخدم محفوظ، نعرض شاشة الدخول العادية
        if (mounted) {
          setState(() {
            _checkingActivation = false;
            _isAppActivated = true; // السماح بالتسجيل للعملاء الجدد
            _activationMessage = 'مرحباً بك، يمكنك تسجيل الدخول أو إنشاء حساب جديد';
          });
        }
      }
    } catch (e) {
      print('خطأ في التحقق من التفعيل: $e');
      if (mounted) {
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true; // في حالة الخطأ، نسمح بالدخول
          _activationMessage = 'يمكنك متابعة استخدام التطبيق';
        });
      }
    }
  }

  // ✅ التحقق من اشتراك المستخدم
  Future<void> _verifyUserSubscription(String username) async {
    try {
      // البحث عن المستخدم في قاعدة البيانات
      final userQuery = QueryBuilder<ParseUser>(ParseUser.forQuery())
        ..whereEqualTo('username', username);

      final userResponse = await userQuery.query();

      if (userResponse.success && userResponse.results != null && userResponse.results!.isNotEmpty) {
        final user = userResponse.results!.first;
        await _checkSubscriptionStatus(user);
      } else {
        // المستخدم غير موجود، نسمح له بالتسجيل
        if (mounted) {
          setState(() {
            _checkingActivation = false;
            _isAppActivated = true;
            _activationMessage = 'يمكنك إنشاء حساب جديد';
          });
        }
      }
    } catch (e) {
      print('خطأ في التحقق من المستخدم: $e');
      if (mounted) {
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true;
          _activationMessage = 'يمكنك متابعة استخدام التطبيق';
        });
      }
    }
  }

  // ✅ التحقق من حالة الاشتراك
  Future<void> _checkSubscriptionStatus(ParseUser user) async {
    try {
      // التحقق من اشتراكات المستخدم
      final subscriptionQuery = QueryBuilder<ParseObject>(ParseObject('UserSubscriptions'))
        ..whereEqualTo('user', user.toPointer())
        ..whereEqualTo('isActive', true)
        ..whereGreaterThan('expiryDate', DateTime.now())
        ..includeObject(['plan']);

      final subscriptionResponse = await subscriptionQuery.query();

      if (subscriptionResponse.success && subscriptionResponse.results != null && subscriptionResponse.results!.isNotEmpty) {
        // يوجد اشتراك فعال
        final subscription = subscriptionResponse.results!.first;
        final plan = subscription.get<ParseObject>('plan');
        final planName = plan?.get<String>('name') ?? 'الاشتراك الأساسي';
        final expiryDate = subscription.get<DateTime>('expiryDate');

        if (mounted) {
          setState(() {
            _checkingActivation = false;
            _isAppActivated = true;
            _userSubscription = {
              'planName': planName,
              'expiryDate': expiryDate,
              'features': plan?.get<List<dynamic>>('features') ?? []
            };
            _activationMessage = 'اشتراكك ($planName) ساري حتى: ${_formatDate(expiryDate!)}';
          });
        }
      } else {
        // التحقق من رموز التفعيل إذا لم يكن هناك اشتراك
        await _checkActivationCodes(user);
      }
    } catch (e) {
      print('خطأ في التحقق من الاشتراك: $e');
      await _checkActivationCodes(user);
    }
  }

  // ✅ التحقق من رموز التفعيل
  Future<void> _checkActivationCodes(ParseUser user) async {
    try {
      final activationQuery = QueryBuilder<ParseObject>(ParseObject('UserActivationCodes'))
        ..whereEqualTo('user', user.toPointer())
        ..whereEqualTo('isActive', true)
        ..whereGreaterThan('expiryDate', DateTime.now());

      final activationResponse = await activationQuery.query();

      if (activationResponse.success && activationResponse.results != null && activationResponse.results!.isNotEmpty) {
        // يوجد كود تفعيل فعال
        final activationCode = activationResponse.results!.first;
        final expiryDate = activationCode.get<DateTime>('expiryDate');
        final codeType = activationCode.get<String>('type') ?? 'تجريبي';

        if (mounted) {
          setState(() {
            _checkingActivation = false;
            _isAppActivated = true;
            _activationMessage = 'كود التفعيل ($codeType) ساري حتى: ${_formatDate(expiryDate!)}';
          });
        }
      } else {
        // لا يوجد اشتراك أو كود تفعيل
        if (mounted) {
          setState(() {
            _checkingActivation = false;
            _isAppActivated = false;
            _activationMessage = 'اشتراكك منتهي، يرجى تجديد الاشتراك';
          });
        }
      }
    } catch (e) {
      print('خطأ في التحقق من رموز التفعيل: $e');
      if (mounted) {
        setState(() {
          _checkingActivation = false;
          _isAppActivated = false;
          _activationMessage = 'خطأ في التحقق من حالة التفعيل';
        });
      }
    }
  }

  // ✅ تنسيق التاريخ
  String _formatDate(DateTime date) {
    return '${date.year}/${date.month}/${date.day}';
  }

>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  // ✅ تحميل البيانات المحفوظة
  Future<void> _loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString('saved_username');
      final savedPassword = prefs.getString('saved_password');
      final rememberMe = prefs.getBool('remember_me') ?? true;

<<<<<<< HEAD
      setState(() {
        _rememberMe = rememberMe;
        if (_rememberMe && savedUsername != null) {
          _usernameController.text = savedUsername;
        }
        if (_rememberMe && savedPassword != null) {
          _passwordController.text = savedPassword;
        }
      });
=======
      if (mounted) {
        setState(() {
          _rememberMe = rememberMe;
          if (_rememberMe && savedUsername != null) {
            _usernameController.text = savedUsername;
          }
          if (_rememberMe && savedPassword != null) {
            _passwordController.text = savedPassword;
          }
        });
      }
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    } catch (e) {
      print('خطأ في تحميل البيانات المحفوظة: $e');
    }
  }

  // ✅ حفظ بيانات الدخول
  Future<void> _saveCredentials(String username, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setString('saved_username', username);
        await prefs.setString('saved_password', password);
        await prefs.setBool('remember_me', true);
      } else {
        await prefs.remove('saved_username');
        await prefs.remove('saved_password');
        await prefs.setBool('remember_me', false);
      }
    } catch (e) {
      print('خطأ في حفظ البيانات: $e');
    }
  }

  // ✅ حفظ بيانات الجلسة
  Future<void> _saveSessionData(ParseUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_object_id', user.objectId!);
      await prefs.setString('user_username', user.username!);
      await prefs.setString('user_email', user.get('email') ?? '');
      await prefs.setString('user_role', user.get<String>('role') ?? 'employee');
      await prefs.setString('last_login', DateTime.now().toIso8601String());
<<<<<<< HEAD
=======
      
      // حفظ بيانات الاشتراك
      if (_userSubscription != null) {
        await prefs.setString('user_plan', _userSubscription!['planName'] ?? '');
        await prefs.setString('subscription_expiry', _userSubscription!['expiryDate'].toIso8601String());
      }
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    } catch (e) {
      print('خطأ في حفظ بيانات الجلسة: $e');
    }
  }

  // ✅ رسائل نجاح
  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ❌ رسائل خطأ
  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

<<<<<<< HEAD
  // ✅ تسجيل الدخول - تم التبسيط
  Future<void> _login() async {
=======
  // ✅ تسجيل الدخول
  Future<void> _login() async {
    // ✅ التحقق من تفعيل التطبيق أولاً
    if (!_isAppActivated) {
      _showSubscriptionDialog();
      return;
    }

>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = ParseUser(
        _usernameController.text.trim(),
        _passwordController.text.trim(),
        '',
      );
      final response = await user.login();

      if (response.success && response.result != null) {
        final loggedInUser = response.result as ParseUser;
<<<<<<< HEAD
        
        // ✅ التحقق من دور المستخدم
        final role = loggedInUser.get<String>('role') ?? 'employee';
        
        // ✅ إذا كان سوبر أدمن، نسمح بالدخول مباشرة دون تحقق من الاشتراك
        if (role.toLowerCase() == 'superadmin') {
          await _handleSuperAdminLogin(loggedInUser);
        } else {
          // ✅ للمستخدمين العاديين، نتحقق من وجود شركة مرتبطة
          await _handleRegularUserLogin(loggedInUser, role);
        }

      } else {
        _showErrorMessage(
          'خطأ في تسجيل الدخول: ${response.error?.message ?? "معلومات غير صحيحة"}',
        );
      }
    } catch (e) {
      _showErrorMessage('حدث خطأ: $e');
=======

        // ✅ التحقق من اشتراك المستخدم بعد التسجيل
        await _verifyUserSubscriptionAfterLogin(loggedInUser);

      } else {
        if (mounted) {
          _showErrorMessage(
            'خطأ في تسجيل الدخول: ${response.error?.message ?? "معلومات غير صحيحة"}',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('حدث خطأ: $e');
      }
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

<<<<<<< HEAD
  // ✅ معالجة دخول السوبر أدمن
  Future<void> _handleSuperAdminLogin(ParseUser user) async {
    // حفظ بيانات الدخول
    await _saveCredentials(
      _usernameController.text.trim(),
      _passwordController.text.trim(),
    );

    // حفظ بيانات الجلسة
    await _saveSessionData(user);

    _showSuccessMessage('مرحباً بك أيها المسؤول العام!');

    // التوجيه لشاشة السوبر أدمن
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const SuperAdminDashboard()),
      (route) => false,
    );
  }

  // ✅ معالجة دخول المستخدمين العاديين
  Future<void> _handleRegularUserLogin(ParseUser user, String role) async {
    try {
      // التحقق من وجود شركة مرتبطة بالمستخدم
      final tenantCompany = user.get<ParseObject>('tenantCompany');
      
      if (tenantCompany == null) {
        _showErrorMessage('لا توجد شركة مرتبطة بهذا الحساب');
        return;
      }

      // التحقق من حالة الشركة
      final companyQuery = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..whereEqualTo('objectId', tenantCompany.objectId);

      final companyResponse = await companyQuery.query();

      if (companyResponse.success && companyResponse.results != null && companyResponse.results!.isNotEmpty) {
        final company = companyResponse.results!.first;
        final isActive = company.get<bool>('isActive') ?? false;
        final subscriptionExpiresAt = company.get<DateTime>('subscriptionExpiresAt');

        if (!isActive) {
          _showErrorMessage('شركتك غير مفعلة، يرجى التواصل مع المسؤول');
          return;
        }

        if (subscriptionExpiresAt != null && subscriptionExpiresAt.isBefore(DateTime.now())) {
          _showSubscriptionDialog();
          return;
        }

        // ✅ كل شيء جيد، متابعة الدخول
=======
  // ✅ التحقق من الاشتراك بعد تسجيل الدخول
  Future<void> _verifyUserSubscriptionAfterLogin(ParseUser user) async {
    try {
      // إعادة التحقق من الاشتراك بعد تسجيل الدخول
      await _checkSubscriptionStatus(user);
      
      if (_isAppActivated) {
        // حفظ بيانات الدخول
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        await _saveCredentials(
          _usernameController.text.trim(),
          _passwordController.text.trim(),
        );

<<<<<<< HEAD
        await _saveSessionData(user);

        _showSuccessMessage('تم تسجيل الدخول بنجاح!');

        // التوجيه للشاشة المناسبة
        _navigateToAppropriateScreen(role);
      } else {
        _showErrorMessage('لم يتم العثور على بيانات الشركة');
      }
    } catch (e) {
      _showErrorMessage('خطأ في التحقق من بيانات الشركة: $e');
    }
  }

  // ✅ نافذة تجديد الاشتراك (للمستخدمين العاديين فقط)
  void _showSubscriptionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
=======
        // حفظ بيانات الجلسة
        await _saveSessionData(user);

        // التوجيه للشاشة المناسبة
        final role = user.get<String>('role') ?? 'employee';
        if (mounted) {
          _navigateToAppropriateScreen(role);
        }
      } else {
        // الاشتراك منتهي بعد تسجيل الدخول
        if (mounted) {
          _showSubscriptionDialog();
        }
      }
    } catch (e) {
      print('خطأ في التحقق من الاشتراك بعد الدخول: $e');
      if (mounted) {
        _showErrorMessage('خطأ في التحقق من الاشتراك');
      }
    }
  }

  // ✅ نافذة تجديد الاشتراك
  void _showSubscriptionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // المستخدم لا يمكنه الخروج بالنقر خارج النافذة
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تجديد الاشتراك'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber, size: 64, color: Colors.orange),
              SizedBox(height: 16),
              Text(
<<<<<<< HEAD
                'اشتراك شركتك منتهي الصلاحية',
=======
                'اشتراكك الحالي منتهي الصلاحية',
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
<<<<<<< HEAD
                'للاستمرار في استخدام التطبيق، يرجى تجديد اشتراك شركتك',
=======
                'للاستمرار في استخدام التطبيق، يرجى تجديد اشتراكك أو استخدام كود تفعيل جديد',
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
<<<<<<< HEAD
              onPressed: () => Navigator.pop(context),
=======
              onPressed: () {
                Navigator.pop(context);
                // إغلاق التطبيق أو العودة للشاشة الرئيسية
                Navigator.pop(context);
              },
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              child: const Text('خروج'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _navigateToSubscriptionPlans();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
              child: const Text('عروض الاشتراك'),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ التوجيه لشاشة خطط الاشتراك
  void _navigateToSubscriptionPlans() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SubscriptionPlansScreen()),
    );
  }

  // ✅ التوجيه حسب الدور
  void _navigateToAppropriateScreen(String role) {
    Widget nextScreen;

    switch (role.toLowerCase()) {
      case 'superadmin':
        nextScreen = const SuperAdminDashboard();
        break;
      case 'admin':
        nextScreen = const AdminDashboard();
        break;
      default:
        nextScreen = const EmployeeDashboard();
        break;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
      (route) => false,
    );
  }

  // 💡 نافذة نسيت كلمة المرور
  void _showForgotPasswordDialog() {
    final emailController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('استعادة كلمة المرور'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('للاستفسار عن استعادة كلمة المرور، يرجى التواصل مع مدير النظام'),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني (للتسجيل)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final email = emailController.text.trim();
                if (email.isNotEmpty) {
                  _showSuccessMessage('سيتم التواصل معك قريباً لاستعادة كلمة المرور');
                  Navigator.pop(context);
                } else {
                  _showErrorMessage('يرجى إدخال البريد الإلكتروني');
                }
              },
              child: const Text('إرسال طلب'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 🎯 دالة لبناء شاشة الدخول العادية
  Widget _buildLoginScreen() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.indigo.shade700,
            Colors.purple.shade500,
          ],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 📘 الشعار
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.library_books,
                      size: 60,
                      color: Colors.indigo,
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // العنوان
                  const Text(
                    'نظام إدارة المكتبة',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // ✅ حالة الاشتراك
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _isAppActivated ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _isAppActivated ? Colors.green : Colors.orange,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _checkingActivation
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Icon(
                                _isAppActivated ? Icons.check_circle : Icons.warning,
                                size: 16,
                                color: _isAppActivated ? Colors.green : Colors.orange,
                              ),
                        const SizedBox(width: 8),
                        Text(
                          _activationMessage,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

<<<<<<< HEAD
=======
                  // ✅ زر عروض الاشتراك (يظهر فقط إذا كان الاشتراك منتهي)
                  if (!_isAppActivated && !_checkingActivation) ...[
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _navigateToSubscriptionPlans,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.workspace_premium),
                          SizedBox(width: 8),
                          Text('عروض الاشتراك المتاحة'),
                        ],
                      ),
                    ),
                  ],
                  
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                  const SizedBox(height: 32),
                  
                  // بطاقة تسجيل الدخول
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 📝 اسم المستخدم
                          TextFormField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'اسم المستخدم',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'الرجاء إدخال اسم المستخدم';
                              }
                              return null;
                            },
                            enabled: !_isLoading && _isAppActivated,
                          ),
                          
                          const SizedBox(height: 20),
                          
                          // 🔒 كلمة المرور
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword 
                                    ? Icons.visibility_off 
                                    : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'الرجاء إدخال كلمة المرور';
                              }
                              if (value.length < 6) {
                                return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                              }
                              return null;
                            },
                            enabled: !_isLoading && _isAppActivated,
                            onFieldSubmitted: (_) => _login(),
                          ),

                          const SizedBox(height: 16),

                          // تذكرني
                          Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: _isAppActivated ? (value) {
                                  setState(() {
                                    _rememberMe = value ?? false;
                                  });
                                } : null,
                              ),
                              const Text('تذكر بيانات الدخول'),
                              const Spacer(),
                              TextButton(
                                onPressed: (_isLoading || !_isAppActivated) ? null : () {
                                  _showForgotPasswordDialog();
                                },
                                child: const Text(
                                  'نسيت كلمة المرور؟',
                                  style: TextStyle(
                                    color: Colors.indigo,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // زر تسجيل الدخول
                          ElevatedButton(
                            onPressed: (_isLoading || !_isAppActivated) ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isAppActivated ? Colors.indigo : Colors.grey,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isLoading 
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Text('جاري تسجيل الدخول...'),
                                    ],
                                  )
                                : Text(
                                    _isAppActivated ? 'تسجيل الدخول' : 'اشتراكك منتهي',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),

                          const SizedBox(height: 16),

                          // زر التسجيل
                          TextButton(
                            onPressed: (_isLoading || !_isAppActivated)
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const SignupScreen(),
                                      ),
                                    );
                                  },
                            child: const Text(
                              'للتسجيل لأول مرة، اضغط هنا',
                              style: TextStyle(
                                color: Colors.indigo,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // ℹ️ معلومات إضافية
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white70),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Center(
                          child: Text(
                            'مميزات نظام إدارة المكتبة (TMS):',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.indigo,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildFeatureRow('إدارة شاملة للمشاريع.', Icons.book, Colors.indigo),
                        _buildFeatureRow('نظام نقاط بيع (POS) سريع للمبيعات.', Icons.point_of_sale, Colors.green),
                        _buildFeatureRow('تتبع دقيق للمشتركين والاشتراكات.', Icons.group, Colors.orange),
                        _buildFeatureRow('تقارير مالية مفصلة وإدارة للديون.', Icons.analytics, Colors.purple),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            _isAppActivated 
<<<<<<< HEAD
                                ? 'يمكنك استخدام جميع المميزات'
=======
                                ? 'اشتراكك ساري - يمكنك استخدام جميع المميزات'
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                                : 'اشتراكك منتهي - يرجى التجديد لاستخدام المميزات',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: _isAppActivated ? Colors.green.shade700 : Colors.orange.shade700,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        body: _buildLoginScreen(),
      ),
    );
  }

  // 💡 دالة مساعدة لبناء صف من المميزات
  Widget _buildFeatureRow(String text, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: _isAppActivated ? Colors.black87 : Colors.grey,
                decoration: _isAppActivated ? TextDecoration.none : TextDecoration.lineThrough,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
