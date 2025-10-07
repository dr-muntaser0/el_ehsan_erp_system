// lib/screens/signup_screen.dart
import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

import 'admin_dashboard.dart';
import 'login_screen.dart';

<<<<<<< HEAD
=======
// 💡 يجب استيراد الامتدادات إذا كانت موجودة في parse_extensions.dart
// import '../utils/parse_extensions.dart'; 

>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
<<<<<<< HEAD
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
=======
  final _formKey = GlobalKey<FormState>();
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _activationCodeController = TextEditingController();

  bool _isLoading = false;
<<<<<<< HEAD
  bool _verifyingCode = false;
  String _selectedPlan = 'starter'; 
  int _currentStep = 0;
  String _codeVerificationMessage = '';
  bool _isCodeValid = false;

  // متغيرات لنموذج شراء الكود
  bool _showPurchaseForm = false;
  final _purchaseNameController = TextEditingController();
  final _purchaseEmailController = TextEditingController();
  final _purchasePhoneController = TextEditingController();
  final _purchaseWhatsappController = TextEditingController();
  final _purchaseTelegramController = TextEditingController();
  String _selectedContactMethod = 'whatsapp';
  bool _isSubmittingPurchase = false;

=======
  // 💡 سيتم تحديد الخطة تلقائياً من الكود، ولكن يمكن استخدام هذا كخيار افتراضي/مبدئي
  String _selectedPlan = 'starter'; 
  int _currentStep = 0;

  // الخطط الحقيقية مع الأسعار وحدود الميزات
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'name': 'Starter',
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'currency': 'USD',
<<<<<<< HEAD
      'durationDays': 30,
=======
      'durationDays': 30, // مدة الاشتراك الافتراضية
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'color': Colors.green,
      'features': [
        'إدارة حتى 50 مشترك', 
        'نظام نقاط البيع الأساسي', 
        '3 مستخدمين كحد أقصى'
      ],
    },
    'premium': {
      'name': 'Premium',
      'nameAr': 'الممتاز',
      'price': 199.0,
      'currency': 'USD',
<<<<<<< HEAD
      'durationDays': 365,
=======
      'durationDays': 365, // مدة الاشتراك الافتراضية
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      'maxUsers': 50,
      'maxSubscribers': 5000,
      'maxProducts': 5000,
      'storage': 'Unlimited',
      'color': Colors.blue,
      'features': [
        'عدد غير محدود من المشتركين', 
        'تقارير مالية متقدمة', 
        'تعديل الصلاحيات'
      ],
    },
<<<<<<< HEAD
    'enterprise': {
      'name': 'Enterprise',
      'nameAr': 'المؤسسة',
      'price': 399.0,
      'currency': 'USD',
      'durationDays': 365,
      'maxUsers': 100,
      'maxSubscribers': 10000,
      'maxProducts': 10000,
      'storage': 'Unlimited',
      'color': Colors.purple,
      'features': [
        'جميع مميزات البريميوم',
        'دعم فني مخصص 24/7',
        'تكامل مع أنظمة أخرى',
        'نسخ احتياطي يومي'
      ],
    },
  };

=======
  };

  // ✅ دالة لعرض رسائل الخطأ
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

<<<<<<< HEAD
  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ✅ التحقق من صحة الخطوة الأولى
  bool _validateStep1() {
    bool isValid = true;
    
    if (_usernameController.text.trim().isEmpty || _usernameController.text.trim().length < 3) {
      isValid = false;
    }
    
    if (_passwordController.text.isEmpty || _passwordController.text.length < 6) {
      isValid = false;
    }
    
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      isValid = false;
    }
    
    if (_companyNameController.text.trim().isEmpty || _companyNameController.text.trim().length < 2) {
      isValid = false;
    }
    
    return isValid;
  }

  // ✅ التحقق من كود التفعيل مع السيرفر
  Future<void> _verifyActivationCode() async {
    if (_activationCodeController.text.trim().length < 8) {
      setState(() {
        _codeVerificationMessage = 'كود التفعيل يجب أن يكون 8 أحرف على الأقل';
        _isCodeValid = false;
      });
      return;
    }

    setState(() {
      _verifyingCode = true;
      _codeVerificationMessage = 'جاري التحقق من كود التفعيل...';
      _isCodeValid = false;
    });

    try {
      final activationCode = _activationCodeController.text.trim();
      
      // الاستعلام عن كود التفعيل في السيرفر
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan);

      final codeResponse = await codeQuery.query();

      if (codeResponse.success && codeResponse.results != null && codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;
        
        // التحقق من تاريخ انتهاء الصلاحية
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          setState(() {
            _codeVerificationMessage = 'كود التفعيل منتهي الصلاحية';
            _isCodeValid = false;
          });
          return;
        }

        // الكود صالح
        setState(() {
          _codeVerificationMessage = '✅ كود التفعيل صالح ومطابق للخطة المختارة';
          _isCodeValid = true;
        });
        
        _showSuccessMessage('تم التحقق من كود التفعيل بنجاح');
      } else {
        setState(() {
          _codeVerificationMessage = '❌ كود التفعيل غير صحيح أو مستخدم بالفعل';
          _isCodeValid = false;
        });
      }
    } catch (e) {
      setState(() {
        _codeVerificationMessage = '❌ خطأ في التحقق من الكود: $e';
        _isCodeValid = false;
      });
    } finally {
      setState(() {
        _verifyingCode = false;
      });
    }
  }

  // ✅ إرسال طلب شراء كود جديد
  Future<void> _submitPurchaseRequest() async {
    if (_purchaseNameController.text.trim().isEmpty ||
        _purchaseEmailController.text.trim().isEmpty ||
        _purchasePhoneController.text.trim().isEmpty) {
      _showErrorMessage('يرجى ملء البيانات الأساسية (الاسم، البريد الإلكتروني، الهاتف)');
      return;
    }

    setState(() => _isSubmittingPurchase = true);

    try {
      final purchaseRequest = ParseObject('PurchaseRequests')
        ..set('customerName', _purchaseNameController.text.trim())
        ..set('customerEmail', _purchaseEmailController.text.trim())
        ..set('customerPhone', _purchasePhoneController.text.trim())
        ..set('whatsapp', _purchaseWhatsappController.text.trim())
        ..set('telegram', _purchaseTelegramController.text.trim())
        ..set('preferredContactMethod', _selectedContactMethod)
        ..set('requestedPlan', _selectedPlan)
        ..set('planName', plans[_selectedPlan]!['nameAr'])
        ..set('planPrice', plans[_selectedPlan]!['price'])
        ..set('status', 'pending') // pending, contacted, completed, cancelled
        ..set('requestedAt', DateTime.now());

      final response = await purchaseRequest.save();

      if (response.success) {
        _showSuccessMessage('تم إرسال طلب الشراء بنجاح! سنتواصل معك خلال 24 ساعة.');
        setState(() {
          _showPurchaseForm = false;
          // تنظيف الحقول
          _purchaseNameController.clear();
          _purchaseEmailController.clear();
          _purchasePhoneController.clear();
          _purchaseWhatsappController.clear();
          _purchaseTelegramController.clear();
        });
      } else {
        throw Exception('فشل في إرسال طلب الشراء: ${response.error?.message}');
      }
    } catch (e) {
      _showErrorMessage('خطأ في إرسال الطلب: $e');
    } finally {
      setState(() => _isSubmittingPurchase = false);
    }
  }

  // ✅ نموذج شراء الكود
  Widget _buildPurchaseForm() {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.shopping_cart, color: Colors.blue),
          SizedBox(width: 8),
          Text('طلب شراء كود تفعيل'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'خطة ${plans[_selectedPlan]!['nameAr']} - \$${plans[_selectedPlan]!['price']}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 16),
            const Text(
              'سيتم التواصل معك خلال 24 ساعة لتأكيد الطلب وإرسال كود التفعيل',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _purchaseNameController,
              decoration: const InputDecoration(
                labelText: 'الاسم بالكامل *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchaseEmailController,
              decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchasePhoneController,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchaseWhatsappController,
              decoration: const InputDecoration(
                labelText: 'رقم الواتساب (اختياري)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.chat),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchaseTelegramController,
              decoration: const InputDecoration(
                labelText: 'اسم المستخدم في التلغرام (اختياري)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.send),
              ),
            ),
            const SizedBox(height: 12),
            const Text('طريقة التواصل المفضلة:'),
            Row(
              children: [
                Radio<String>(
                  value: 'whatsapp',
                  groupValue: _selectedContactMethod,
                  onChanged: (value) {
                    setState(() {
                      _selectedContactMethod = value!;
                    });
                  },
                ),
                const Text('واتساب'),
                Radio<String>(
                  value: 'telegram',
                  groupValue: _selectedContactMethod,
                  onChanged: (value) {
                    setState(() {
                      _selectedContactMethod = value!;
                    });
                  },
                ),
                const Text('تلغرام'),
                Radio<String>(
                  value: 'email',
                  groupValue: _selectedContactMethod,
                  onChanged: (value) {
                    setState(() {
                      _selectedContactMethod = value!;
                    });
                  },
                ),
                const Text('بريد إلكتروني'),
                Radio<String>(
                  value: 'phone',
                  groupValue: _selectedContactMethod,
                  onChanged: (value) {
                    setState(() {
                      _selectedContactMethod = value!;
                    });
                  },
                ),
                const Text('مكالمة'),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            setState(() {
              _showPurchaseForm = false;
            });
          },
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: _isSubmittingPurchase ? null : _submitPurchaseRequest,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          child: _isSubmittingPurchase
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('إرسال الطلب'),
        ),
      ],
    );
  }

  Future<void> _validateAndSignup() async {
    if (!_isCodeValid) {
      _showErrorMessage('يرجى التحقق من كود التفعيل أولاً');
      return;
    }
=======

  // 🔑 دالة التسجيل والتحقق من كود التفعيل (تم التعديل عليها)
  Future<void> _validateAndSignup() async {
    if (!_formKey.currentState!.validate()) return;
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

    setState(() => _isLoading = true);

    try {
      final activationCode = _activationCodeController.text.trim();
      
<<<<<<< HEAD
      // إعادة التحقق من الكود قبل التسجيل
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan);
=======
      // 1. التحقق من كود التفعيل في كلاس 'ActivationCodes'
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan); // التأكد من تطابق الكود مع الخطة المختارة
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

      final codeResponse = await codeQuery.query();

      if (codeResponse.success && codeResponse.results != null && codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;
        
<<<<<<< HEAD
=======
        // التحقق من صلاحية الكود (التاريخ)
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          throw Exception('كود التفعيل منتهي الصلاحية');
        }

<<<<<<< HEAD
=======
        // بيانات المستخدم والشركة
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        final username = _usernameController.text.trim();
        final password = _passwordController.text.trim();
        final email = _emailController.text.trim();
        final companyName = _companyNameController.text.trim();

<<<<<<< HEAD
        // إنشاء المستخدم
=======
        // 2. إنشاء المستخدم أولاً
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        final newUser = ParseUser(username, password, email);
        final userResponse = await newUser.signUp();

        if (userResponse.success) {
          final createdUser = userResponse.result as ParseUser;
          final planDetails = plans[_selectedPlan]!;
          
          final subscriptionEndsAt = DateTime.now().add(
<<<<<<< HEAD
            Duration(days: planDetails['durationDays'] as int)
          );

          // إنشاء الشركة
          final company = ParseObject('TenantCompany')
            ..set('tenantName', companyName)
            ..set('companyAdmin', createdUser.toPointer())
=======
            Duration(days: planDetails['durationDays'])
          );

          // 3. إنشاء الشركة (TenantCompany)
          final company = ParseObject('TenantCompany')
            ..set('tenantName', companyName)
            ..set('companyAdmin', createdUser)
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
            ..set('subscriptionPlan', _selectedPlan)
            ..set('subscriptionExpiresAt', subscriptionEndsAt)
            ..set('isActive', true)
            ..set('maxUsers', planDetails['maxUsers'])
            ..set('maxSubscribers', planDetails['maxSubscribers'])
            ..set('maxProducts', planDetails['maxProducts'])
            ..set('storageLimit', planDetails['storage'])
<<<<<<< HEAD
            ..set('activationCodeObject', codeObj.toPointer());
=======
            
            // ربط كائن ActivationCodes بالشركة باستخدام Pointer
            ..set('activationCodeObject', codeObj);
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

          final companyResponse = await company.save();

          if (companyResponse.success) {
            final savedCompany = companyResponse.result as ParseObject;

<<<<<<< HEAD
            // تحديث بيانات المستخدم
            createdUser
              ..set('tenantCompany', savedCompany.toPointer())
              ..set('role', 'admin')
              ..set('plan', _selectedPlan);
            await createdUser.save();

            // تحديث كود التفعيل ليكون مستخدم
            codeObj
              ..set('isUsed', true)
              ..set('usedBy', savedCompany.toPointer())
=======
            // 4. تحديث المستخدم: ربطه بالشركة وحفظ الخطة
            createdUser
              ..set('tenantCompany', savedCompany) // Pointer
              ..set('role', 'admin')
              ..set('plan', _selectedPlan); // 💡 حفظ الخطة في كائن _User
            await createdUser.save();

            // 5. تحديث كود التفعيل: جعله مستخدماً وربطه بالشركة
            codeObj
              ..set('isUsed', true)
              ..set('usedBy', savedCompany) // Pointer
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              ..set('usedAt', DateTime.now());
            await codeObj.save();

            if (mounted) {
<<<<<<< HEAD
              _showSuccessMessage('تم إنشاء الحساب والشركة بنجاح!');
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AdminDashboard()),
                (route) => false,
              );
            }
          } else {
<<<<<<< HEAD
            // حذف المستخدم إذا فشل إنشاء الشركة
=======
            // فشل إنشاء الشركة: يجب حذف المستخدم الذي تم إنشاؤه مسبقاً
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
            await createdUser.delete();
            throw Exception('فشل في إنشاء الشركة: ${companyResponse.error?.message}');
          }
        } else {
          throw Exception(userResponse.error?.message ?? 'فشل في إنشاء الحساب');
        }
      } else {
        throw Exception('كود التفعيل غير صحيح، مستخدم بالفعل، أو لا يتطابق مع الخطة المختارة.');
      }
    } catch (e) {
      _showErrorMessage(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
<<<<<<< HEAD

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إنشاء حساب جديد'),
          centerTitle: true,
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Form(
                    key: _formKey,
                    child: Stepper(
                      currentStep: _currentStep,
                      onStepContinue: () {
                        if (_currentStep == 0) {
                          if (_validateStep1()) {
                            setState(() => _currentStep = 1);
                            _showSuccessMessage('تم التحقق من البيانات بنجاح');
                          } else {
                            _showErrorMessage('يرجى ملء جميع الحقول بشكل صحيح');
                          }
                        } else if (_currentStep == 1) {
                          if (_isCodeValid) {
                            _validateAndSignup();
                          } else {
                            _showErrorMessage('يرجى التحقق من كود التفعيل أولاً');
                          }
                        }
                      },
                      onStepCancel: () {
                        if (_currentStep > 0) {
                          setState(() => _currentStep--);
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      controlsBuilder: (context, details) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 24.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              TextButton(
                                onPressed: details.onStepCancel,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                ),
                                child: Text(
                                  _currentStep == 0 ? 'إلغاء' : 'السابق',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              
                              ElevatedButton(
                                onPressed: details.onStepContinue,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _currentStep == 0 ? Colors.indigo : 
                                                _isCodeValid ? Colors.green : Colors.grey,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                                ),
                                child: _currentStep == 0
                                    ? const Text('التالي', style: TextStyle(fontSize: 16))
                                    : _isLoading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                            ),
                                          )
                                        : const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check_circle),
                                              SizedBox(width: 8),
                                              Text('تسجيل وتفعيل', style: TextStyle(fontSize: 16)),
                                            ],
                                          ),
                              ),
                            ],
                          ),
                        );
                      },
                      steps: [
                        _buildStep1(),
                        _buildStep2(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            // عرض نموذج شراء الكود
            if (_showPurchaseForm) _buildPurchaseForm(),
          ],
=======
  // ----------------------------------------------------------------------


  @override
  Widget build(BuildContext context) {
    // ... الكود الباقي لمكونات الـ UI ...
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء حساب جديد'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: Stepper(
                currentStep: _currentStep,
                onStepContinue: () {
                  if (_currentStep == 0) {
                    if (_formKey.currentState!.validate()) {
                      setState(() => _currentStep++);
                    }
                  } else if (_currentStep == 1) {
                    // سيتم تشغيل منطق التسجيل عند الضغط على "تسجيل"
                    if (_formKey.currentState!.validate()) {
                      _validateAndSignup();
                    }
                  }
                },
                onStepCancel: () {
                  if (_currentStep > 0) {
                    setState(() => _currentStep--);
                  } else {
                    Navigator.pop(context);
                  }
                },
                controlsBuilder: (context, details) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Row(
                      children: <Widget>[
                        if (_currentStep < 1)
                          ElevatedButton(
                            onPressed: details.onStepContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                            child: const Text('التالي'),
                          ),
                        if (_currentStep == 1)
                          _isLoading
                              ? const CircularProgressIndicator()
                              : ElevatedButton.icon(
                                  onPressed: details.onStepContinue,
                                  icon: const Icon(Icons.check),
                                  label: const Text('تسجيل وتفعيل'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  ),
                                ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: details.onStepCancel,
                          child: Text(_currentStep == 0 ? 'العودة' : 'السابق'),
                        ),
                      ],
                    ),
                  );
                },
                steps: [
                  _buildStep1(),
                  _buildStep2(),
                ],
              ),
            ),
          ),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        ),
      ),
    );
  }

<<<<<<< HEAD
=======
  // ----------------------------------------------------------------------
  // ------------------------- مكونات الـ UI -------------------------------
  // ----------------------------------------------------------------------

>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  Step _buildStep1() {
    return Step(
      title: const Text('بيانات الحساب'),
      subtitle: const Text('المدير والشركة'),
      content: Column(
        children: <Widget>[
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم (للمدير)',
<<<<<<< HEAD
              hintText: 'أدخل اسم المستخدم',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
=======
              prefixIcon: Icon(Icons.person),
            ),
            validator: (val) => val!.isEmpty ? 'اسم المستخدم مطلوب' : null,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور',
<<<<<<< HEAD
              hintText: 'أدخل كلمة المرور',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
=======
              prefixIcon: Icon(Icons.lock),
            ),
            validator: (val) => val!.length < 6 ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : null,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني (للمدير)',
<<<<<<< HEAD
              hintText: 'example@company.com',
              prefixIcon: Icon(Icons.email),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
=======
              prefixIcon: Icon(Icons.email),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (val) => val!.isEmpty || !val.contains('@') ? 'بريد إلكتروني صالح مطلوب' : null,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyNameController,
            decoration: const InputDecoration(
              labelText: 'اسم الشركة',
<<<<<<< HEAD
              hintText: 'أدخل اسم الشركة',
              prefixIcon: Icon(Icons.business),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onFieldSubmitted: (_) {
              if (_validateStep1()) {
                setState(() => _currentStep = 1);
              }
            },
=======
              prefixIcon: Icon(Icons.business),
            ),
            validator: (val) => val!.isEmpty ? 'اسم الشركة مطلوب' : null,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          ),
        ],
      ),
      isActive: _currentStep >= 0,
      state: _currentStep > 0 ? StepState.complete : StepState.editing,
    );
  }

  Step _buildStep2() {
    final plan = plans[_selectedPlan]!;
    return Step(
      title: const Text('الخطة والتفعيل'),
      subtitle: const Text('اختر الخطة وأدخل الكود'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'اختر خطة الاشتراك:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
<<<<<<< HEAD
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<String>(
              value: _selectedPlan,
              isExpanded: true,
              underline: const SizedBox(),
              items: plans.entries.map((entry) {
                final planData = entry.value;
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    '${planData['nameAr']} - \$${planData['price']}/${planData['durationDays'] == 365 ? 'سنة' : 'شهر'}',
                    style: const TextStyle(fontSize: 14),
                  ),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedPlan = newValue;
                    _isCodeValid = false; // إعادة تعيين حالة التحقق عند تغيير الخطة
                    _codeVerificationMessage = '';
                  });
                }
              },
            ),
          ),
          const SizedBox(height: 20),
          _buildPlanSummary(plan),
          const SizedBox(height: 24),
          
          // قسم كود التفعيل مع زر الشراء
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'كود التفعيل:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _activationCodeController,
                            decoration: InputDecoration(
                              labelText: 'أدخل كود التفعيل',
                              hintText: 'XXXX-XXXX-XXXX-XXXX',
                              prefixIcon: const Icon(Icons.vpn_key),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                            onChanged: (_) {
                              setState(() {
                                _isCodeValid = false; // إعادة تعيين عند تغيير الكود
                                _codeVerificationMessage = '';
                              });
                            },
                            onFieldSubmitted: (_) {
                              _verifyActivationCode();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        _verifyingCode
                            ? const CircularProgressIndicator()
                            : ElevatedButton(
                                onPressed: _verifyActivationCode,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                ),
                                child: const Text('تحقق'),
                              ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // زر شراء كود جديد
              Column(
                children: [
                  const Text(
                    'لا تملك كود؟',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _showPurchaseForm = true;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text('شراء كود'),
                  ),
                ],
              ),
            ],
          ),
          
          // رسالة نتيجة التحقق
          if (_codeVerificationMessage.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isCodeValid ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isCodeValid ? Colors.green : Colors.red,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isCodeValid ? Icons.check_circle : Icons.error,
                    color: _isCodeValid ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _codeVerificationMessage,
                      style: TextStyle(
                        color: _isCodeValid ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue),
            ),
            child: const Text(
              'إذا كان لديك كود تفعيل، أدخله فوق واضغط على "تحقق". '
              'إذا لم يكن لديك كود، اضغط على "شراء كود" وسنتواصل معك خلال 24 ساعة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.blue),
            ),
=======
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedPlan,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            ),
            items: plans.keys.map((String key) {
              return DropdownMenuItem<String>(
                value: key,
                child: Text('${plans[key]!['nameAr']} - \$${plans[key]!['price']}/شهر'),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedPlan = newValue!;
              });
            },
          ),
          const SizedBox(height: 16),
          _buildPlanSummary(plan),
          const SizedBox(height: 24),
          TextFormField(
            controller: _activationCodeController,
            decoration: InputDecoration(
              labelText: 'كود التفعيل',
              hintText: 'XXXX-XXXX-XXXX-XXXX',
              prefixIcon: const Icon(Icons.vpn_key),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (val) => val!.isEmpty ? 'الكود مطلوب' : null,
          ),
          const SizedBox(height: 16),
          const Text(
            'يرجى إدخال كود التفعيل الذي حصلت عليه من فريق المبيعات.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          ),
        ],
      ),
      isActive: _currentStep >= 1,
      state: _currentStep > 1 ? StepState.complete : StepState.editing,
    );
  }

  Widget _buildPlanSummary(Map<String, dynamic> plan) {
<<<<<<< HEAD
    final features = plan['features'] as List<String>;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: plan['color'].withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: plan['color'], width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الخطة المختارة: ${plan['nameAr']}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: plan['color'],
                ),
              ),
              Text(
                '\$${plan['price']}/${plan['durationDays'] == 365 ? 'سنة' : 'شهر'}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: features.map((feature) => Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: plan['color'], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature,
                      style: const TextStyle(fontSize: 14),
=======
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: plan['color'].withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: plan['color'], width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الخطة المختارة: ${plan['nameAr']}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: plan['color'],
                    ),
                  ),
                  Text(
                    '\$${plan['price']}/${plan['durationDays'] == 365 ? 'سنة' : 'شهر'}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                    ),
                  ),
                ],
              ),
<<<<<<< HEAD
            )).toList(),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    _companyNameController.dispose();
    _activationCodeController.dispose();
    _purchaseNameController.dispose();
    _purchaseEmailController.dispose();
    _purchasePhoneController.dispose();
    _purchaseWhatsappController.dispose();
    _purchaseTelegramController.dispose();
    super.dispose();
  }
=======
              const SizedBox(height: 10),
              ...((plan['features'] as List<String>).map((feature) => Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline, color: plan['color'], size: 18),
                        const SizedBox(width: 8),
                        Text(feature),
                      ],
                    ),
                  )).toList()),
            ],
          ),
        ),
      ],
    );
  }
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
}