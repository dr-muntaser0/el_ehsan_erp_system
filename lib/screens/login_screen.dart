// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // ✅ Supabase
import 'package:shared_preferences/shared_preferences.dart';

import 'admin_dashboard.dart';
import 'employee_dashboard.dart';
import 'super_admin_dashboard.dart';
import 'dart:ui' as ui;

import 'signup_screen.dart';
import 'subscription_plans_screen.dart'; 

// الوصول إلى عميل Supabase (نفترض أنه تم تهيئته في main.dart)
final supabase = Supabase.instance.client;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(); // سنستخدمه كـ 'email' في Supabase Auth
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _checkingActivation = true;
  bool _isAppActivated = false;
  String _activationMessage = 'جاري التحقق من حالة الاشتراك...';
  Map<String, dynamic>? _userSubscription; // ✅ بيانات اشتراك المستخدم

  @override
  void initState() {
    super.initState();
    _checkUserActivation();
  }

  // ✅ التحقق من التفعيل - تم تبسيطه لعدم إمكانية التحقق من الاشتراك قبل تسجيل الدخول في Supabase
  Future<void> _checkUserActivation() async {
    try {
      await _loadSavedCredentials();
      
      // في Supabase، يتم التحقق من الاشتراك والدور بعد تسجيل الدخول بنجاح (باستثناء SuperAdmin).
      // لذا، نكتفي هنا بتحميل البيانات المحفوظة والسماح بالدخول.
      if (mounted) {
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true; // السماح بإدخال بيانات الدخول
          _activationMessage = 'مرحباً بك، يرجى تسجيل الدخول.';
        });
      }
    } catch (e) {
      print('خطأ في التحقق من التفعيل: $e');
      if (mounted) {
        setState(() {
          _checkingActivation = false;
          _isAppActivated = true;
          _activationMessage = 'حدث خطأ. يمكنك المحاولة الآن.';
        });
      }
    }
  }

  // 🔴 ملاحظة: تم حذف دوال _verifyUserSubscription و _checkSubscriptionStatus و _checkActivationCodes
  // واستبدال منطقها بدالة Supabase واحدة: _checkUserRoleAndSubscription().

  // ✅ تنسيق التاريخ
  String _formatDate(DateTime date) {
    return '${date.year}/${date.month}/${date.day}';
  }

  // ✅ تحميل البيانات المحفوظة
  Future<void> _loadSavedCredentials() async {
    // ... (لا تغييرات في هذه الدالة)
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString('saved_username');
      final savedPassword = prefs.getString('saved_password');
      final rememberMe = prefs.getBool('remember_me') ?? true;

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
    } catch (e) {
      print('خطأ في تحميل البيانات المحفوظة: $e');
    }
  }

  // ✅ حفظ بيانات الدخول
  Future<void> _saveCredentials(String username, String password) async {
    // ... (لا تغييرات في هذه الدالة)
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

  // ✅ حفظ بيانات الجلسة (معدلة لاستقبال Supabase User)
  Future<void> _saveSessionData(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // بيانات المستخدم الأساسية من Supabase Auth
      await prefs.setString('user_object_id', user.id); // Supabase UID
      await prefs.setString('user_username', _usernameController.text.trim()); 
      await prefs.setString('user_email', user.email ?? '');
      // 'user_role' تم حفظها بالفعل في _checkUserRoleAndSubscription()
      await prefs.setString('last_login', DateTime.now().toIso8601String());
      
      // حفظ بيانات الاشتراك
      if (_userSubscription != null) {
        await prefs.setString('user_plan', _userSubscription!['planName'] ?? '');
        await prefs.setString('subscription_expiry', _userSubscription!['expiryDate'].toIso8601String());
      }
    } catch (e) {
      print('خطأ في حفظ بيانات الجلسة: $e');
    }
  }

  // ... (دوال _showSuccessMessage و _showErrorMessage لا تغييرات)

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ✅ دالة تسجيل الدخول الجديدة لـ Supabase
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // 1. استخدام مصادقة Supabase: نستخدم الحقل كـ 'email'
      final AuthResponse response = await supabase.auth.signInWithPassword(
        email: _usernameController.text.trim(), 
        password: _passwordController.text.trim(),
      );

      if (response.session != null && response.user != null) {
        final loggedInUser = response.user!;
        
        // 2. التحقق من دور المستخدم وحالة الاشتراك
        await _checkUserRoleAndSubscription(loggedInUser.id);
        
        // 3. التحقق من حالة التفعيل
        if (_isAppActivated) {
          await _saveCredentials(_usernameController.text.trim(), _passwordController.text.trim());
          await _saveSessionData(loggedInUser); 
          
          final prefs = await SharedPreferences.getInstance();
          final role = prefs.getString('user_role') ?? 'employee'; 
          
          if (mounted) {
            _showSuccessMessage('تم تسجيل الدخول بنجاح!');
            _navigateToAppropriateScreen(role);
          }
        } else {
          // ❌ الاشتراك منتهي بعد تسجيل الدخول
          if (mounted) {
            await supabase.auth.signOut(); // تسجيل الخروج من Supabase Auth
            _showSubscriptionDialog();
          }
        }

      } else {
        if (mounted) {
          _showErrorMessage('خطأ في تسجيل الدخول: البريد الإلكتروني أو كلمة المرور غير صحيحة.');
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        _showErrorMessage('خطأ في المصادقة: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('حدث خطأ غير متوقع: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ✅ دالة جديدة: التحقق من الدور والاشتراك باستخدام Supabase (RPC)
  Future<void> _checkUserRoleAndSubscription(String userId) async {
    try {
      // ⚠️ ملاحظة: هذه الدالة تعتمد على إنشاء دالة Postgres (RPC) في Supabase
      // باسم 'get_user_status' تقوم بـ JOIN لجداول المستخدمين والشركات والاشتراكات.
      final result = await supabase.rpc(
        'get_user_status', 
        params: {'user_id': userId},
      ) as List<dynamic>; 

      if (result.isEmpty) {
        _showErrorMessage('لا توجد بيانات مستخدم كاملة. يرجى مراجعة المسؤول.');
        if (mounted) setState(() => _isAppActivated = false);
        return;
      }

      final status = result.first as Map<String, dynamic>;
      final role = status['user_role'] as String? ?? 'employee';
      final isActive = status['is_active'] as bool? ?? false;
      final expiryDateString = status['expiry_date'] as String?;
      final planName = status['plan_name'] as String? ?? 'غير محدد';

      if (mounted) {
        // حفظ الدور في الجلسة أولاً ليتم استخدامه لاحقاً
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_role', role);
        
        // 1. إذا كان سوبر أدمن، يتم تفعيله دائماً 
        if (role.toLowerCase() == 'superadmin') {
          setState(() {
            _isAppActivated = true;
            _activationMessage = 'مرحباً بك أيها المسؤول العام!';
          });
          return;
        }
        
        // 2. للمستخدمين العاديين، التحقق من التفعيل وتاريخ الانتهاء
        if (!isActive) {
          setState(() {
            _isAppActivated = false;
            _activationMessage = 'شركتك غير مفعلة، يرجى التواصل مع المسؤول.';
          });
          return;
        }

        // 3. التحقق من انتهاء الاشتراك
        DateTime? expiryDate = expiryDateString != null ? DateTime.parse(expiryDateString).toLocal() : null;
        final isExpired = expiryDate == null || expiryDate.isBefore(DateTime.now());

        if (isExpired) {
          setState(() {
            _isAppActivated = false;
            _activationMessage = 'اشتراك شركتك منتهي، يرجى تجديد الاشتراك.';
          });
        } else {
          // ✅ كل شيء جيد
          setState(() {
            _isAppActivated = true;
            _activationMessage = 'اشتراكك ($planName) ساري حتى: ${_formatDate(expiryDate!)}';
            _userSubscription = {
              'planName': planName,
              'expiryDate': expiryDate,
            };
          });
        }
      }
    } catch (e) {
      print('خطأ في التحقق من دور المستخدم والاشتراك: $e');
      if (mounted) {
        setState(() {
          _isAppActivated = false;
          _activationMessage = 'خطأ في التحقق من حالة الاشتراك.';
        });
      }
    }
  }


  // ... (بقية دوال العرض والـ dispose لا تحتاج تغييرات جوهرية)
  
  // ✅ نافذة تجديد الاشتراك
  void _showSubscriptionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, 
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
                'اشتراك شركتك منتهي الصلاحية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'للاستمرار في استخدام التطبيق، يرجى تجديد اشتراك شركتك',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // إغلاق التطبيق أو العودة للشاشة الرئيسية
                Navigator.pop(context);
              },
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

  // ... (بقية الدوال)

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ... (دالة _buildLoginScreen لبناء الواجهة لا تغييرات)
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
                              labelText: 'البريد الإلكتروني / اسم المستخدم',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'الرجاء إدخال اسم المستخدم/البريد الإلكتروني';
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
                                    _isAppActivated ? 'تسجيل الدخول' : 'تفعيل الاشتراك للمتابعة',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                          ),

                          const SizedBox(height: 16),

                          // زر إنشاء حساب
                          TextButton(
                            onPressed: (_isLoading || !_isAppActivated) ? null : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const SignupScreen()),
                              );
                            },
                            child: const Text(
                              'إنشاء حساب جديد',
                              style: TextStyle(color: Colors.indigo),
                            ),
                          ),
                        ],
                      ),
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

  // 🎯 بناء الواجهة
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        body: _buildLoginScreen(),
      ),
    );
  }
}
