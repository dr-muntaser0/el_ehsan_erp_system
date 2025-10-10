import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

import 'admin_dashboard.dart';
import 'login_screen.dart';

// 💡 يجب استيراد الامتدادات إذا كانت موجودة في parse_extensions.dart
// import '../utils/parse_extensions.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _activationCodeController = TextEditingController();

  bool _isLoading = false;
  bool _verifyingCode = false;
  String _selectedPlan = 'starter';
  int _currentStep = 0;
  String _codeVerificationMessage = '';
  bool _isCodeValid = false;
  ParseObject? _validCodeObject; // لتخزين كائن الكود الصالح

  // متغيرات لنموذج شراء الكود
  bool _showPurchaseForm = false;
  final _purchaseNameController = TextEditingController();
  final _purchaseEmailController = TextEditingController();
  final _purchasePhoneController = TextEditingController();
  final _purchaseWhatsappController = TextEditingController();
  final _purchaseTelegramController = TextEditingController();
  String _selectedContactMethod = 'whatsapp';
  bool _isSubmittingPurchase = false;

  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'name': 'Starter',
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'currency': 'USD',
      'durationDays': 30, // مدة الاشتراك الافتراضية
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
      'durationDays': 365, // مدة الاشتراك الافتراضية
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

  // ✅ التحقق من صحة الخطوة الأولى (تم تحديثها للاعتماد على الـ Validator)
  bool _validateStep1() {
    return _formKey.currentState!.validate();
  }

  // ✅ التحقق من كود التفعيل مع السيرفر
  Future<void> _verifyActivationCode() async {
    if (_activationCodeController.text.trim().length < 8) {
      setState(() {
        _codeVerificationMessage = 'كود التفعيل يجب أن يكون 8 أحرف على الأقل';
        _isCodeValid = false;
        _validCodeObject = null;
      });
      return;
    }

    setState(() {
      _verifyingCode = true;
      _codeVerificationMessage = 'جاري التحقق من كود التفعيل...';
      _isCodeValid = false;
      _validCodeObject = null;
    });

    try {
      final activationCode = _activationCodeController.text.trim();

      // الاستعلام عن كود التفعيل في السيرفر
      // ⚠️ تأكد من وجود كلاس (ActivationCodes) على سيرفر Parse
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan);

      final codeResponse = await codeQuery.query();

      if (codeResponse.success &&
          codeResponse.results != null &&
          codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;

        // التحقق من تاريخ انتهاء الصلاحية
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          setState(() {
            _codeVerificationMessage = 'كود التفعيل منتهي الصلاحية';
            _isCodeValid = false;
            _validCodeObject = null;
          });
          return;
        }

        // الكود صالح
        setState(() {
          _codeVerificationMessage = '✅ كود التفعيل صالح ومطابق للخطة المختارة';
          _isCodeValid = true;
          _validCodeObject = codeObj; // حفظ الكائن للاستخدام لاحقاً في التسجيل
        });

        _showSuccessMessage('تم التحقق من كود التفعيل بنجاح');
      } else {
        setState(() {
          _codeVerificationMessage =
              '❌ كود التفعيل غير صحيح أو مستخدم بالفعل أو لا يتطابق مع الخطة';
          _isCodeValid = false;
          _validCodeObject = null;
        });
      }
    } catch (e) {
      setState(() {
        _codeVerificationMessage = '❌ خطأ في التحقق من الكود: $e';
        _isCodeValid = false;
        _validCodeObject = null;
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
      _showErrorMessage(
          'يرجى ملء البيانات الأساسية (الاسم، البريد الإلكتروني، الهاتف)');
      return;
    }

    setState(() => _isSubmittingPurchase = true);

    try {
      // ⚠️ تأكد من وجود كلاس (PurchaseRequests) على سيرفر Parse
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
        _showSuccessMessage(
            'تم إرسال طلب الشراء بنجاح! سنتواصل معك خلال 24 ساعة.');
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
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue),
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

  // 🔑 دالة التسجيل والتحقق من كود التفعيل
  Future<void> _validateAndSignup() async {
    if (!_isCodeValid || _validCodeObject == null) {
      _showErrorMessage('يرجى التحقق من كود التفعيل أولاً');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final activationCode = _activationCodeController.text.trim();

      // **إعادة التحقق النهائية من الكود (احتياط أمني)**
      // يمكن استخدام الكائن المحفوظ مباشرة ولكن إعادة التحقق تضمن عدم استخدامه في لحظة الإرسال
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan);

      final codeResponse = await codeQuery.query();

      if (codeResponse.success &&
          codeResponse.results != null &&
          codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;

        // التحقق من تاريخ انتهاء الصلاحية
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          throw Exception('كود التفعيل منتهي الصلاحية');
        }

        // 1. بيانات المستخدم والشركة
        final username = _usernameController.text.trim();
        final password = _passwordController.text.trim();
        final email = _emailController.text.trim();
        final companyName = _companyNameController.text.trim();
        final planDetails = plans[_selectedPlan]!;

        // 2. إنشاء المستخدم
        final newUser = ParseUser(username, password, email);
        final userResponse = await newUser.signUp();

        if (userResponse.success) {
          final createdUser = userResponse.result as ParseUser;

          // حساب تاريخ انتهاء الاشتراك
          final subscriptionEndsAt = DateTime.now().add(
              Duration(days: planDetails['durationDays'] as int));

          // 3. إنشاء الشركة (TenantCompany)
          // ⚠️ تأكد من وجود كلاس (TenantCompany) على سيرفر Parse
          final company = ParseObject('TenantCompany')
            ..set('tenantName', companyName)
            ..set('companyAdmin', createdUser.toPointer())
            ..set('subscriptionPlan', _selectedPlan)
            ..set('subscriptionExpiresAt', subscriptionEndsAt)
            ..set('isActive', true)
            ..set('maxUsers', planDetails['maxUsers'])
            ..set('maxSubscribers', planDetails['maxSubscribers'])
            ..set('maxProducts', planDetails['maxProducts'])
            ..set('storageLimit', planDetails['storage'])
            // ربط الشركة بكائن كود التفعيل الذي تم استخدامه
            ..set('activationCodeObject', codeObj.toPointer()); 

          final companyResponse = await company.save();

          if (companyResponse.success) {
            final savedCompany = companyResponse.result as ParseObject;

            // 4. تحديث بيانات المستخدم بربطه بالشركة والدور
            createdUser
              ..set('tenantCompany', savedCompany.toPointer())
              ..set('role', 'admin') // تعيين أول مستخدم كمسؤول
              ..set('plan', _selectedPlan);
            await createdUser.save();

            // 5. تحديث كود التفعيل ليكون مستخدم
            codeObj
              ..set('isUsed', true)
              ..set('usedBy', savedCompany.toPointer()) // ربط الكود بالشركة
              ..set('usedAt', DateTime.now());
            await codeObj.save();

            if (mounted) {
              _showSuccessMessage('تم إنشاء الحساب والشركة بنجاح!');
              // الانتقال إلى لوحة التحكم
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AdminDashboard()),
                (route) => false,
              );
            }
          } else {
            // حذف المستخدم إذا فشل إنشاء الشركة لمنع الحسابات المعلقة
            await createdUser.delete(); 
            throw Exception(
                'فشل في إنشاء الشركة: ${companyResponse.error?.message}');
          }
        } else {
          throw Exception(
              userResponse.error?.message ?? 'فشل في إنشاء الحساب');
        }
      } else {
        throw Exception(
            'كود التفعيل غير صالح، مستخدم بالفعل، أو لا يتطابق مع الخطة المختارة. يرجى التحقق مرة أخرى.');
      }
    } catch (e) {
      _showErrorMessage(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ----------------------------------------------------------------------
  // ------------------------- مكونات الـ UI -------------------------------
  // ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // تحديد اتجاه النص RTL لكافة الـ Widgets
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إنشاء حساب جديد'),
          centerTitle: true,
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()));
              },
              child: const Text(
                'تسجيل الدخول',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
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
                            _showErrorMessage(
                                'يرجى ملء جميع الحقول بشكل صحيح');
                          }
                        } else if (_currentStep == 1) {
                          if (_isCodeValid) {
                            _validateAndSignup();
                          } else {
                            _showErrorMessage(
                                'يرجى التحقق من كود التفعيل أولاً');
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                ),
                                child: Text(
                                  _currentStep == 0 ? 'إلغاء' : 'السابق',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),

                              // زرار التالي/تسجيل
                              ElevatedButton(
                                onPressed: details.onStepContinue,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _currentStep == 0
                                      ? Colors.indigo
                                      : _isCodeValid
                                          ? Colors.green
                                          : Colors.grey,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 32, vertical: 12),
                                ),
                                child: _currentStep == 0
                                    ? const Text('التالي',
                                        style: TextStyle(fontSize: 16))
                                    : _isLoading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<
                                                  Color>(Colors.white),
                                            ),
                                          )
                                        : const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check_circle),
                                              SizedBox(width: 8),
                                              Text('تسجيل وتفعيل',
                                                  style: TextStyle(fontSize: 16)),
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

            // عرض نموذج شراء الكود كـ Overlay
            if (_showPurchaseForm)
              Positioned.fill(
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: _buildPurchaseForm(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Step _buildStep1() {
    return Step(
      title: const Text('بيانات الحساب'),
      subtitle: const Text('المدير والشركة'),
      isActive: _currentStep >= 0,
      state: _currentStep > 0 ? StepState.complete : StepState.indexed,
      content: Column(
        children: <Widget>[
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'اسم المستخدم (للمدير)',
              hintText: 'أدخل اسم المستخدم',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            validator: (val) {
              if (val!.trim().isEmpty || val.trim().length < 3) {
                return 'اسم المستخدم يجب أن يكون 3 أحرف على الأقل';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور',
              hintText: 'أدخل كلمة المرور',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            validator: (val) {
              if (val!.isEmpty || val.length < 6) {
                return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني (للمدير)',
              hintText: 'example@company.com',
              prefixIcon: Icon(Icons.email),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            validator: (val) {
              final email = val!.trim();
              if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
                return 'بريد إلكتروني صالح مطلوب';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyNameController,
            decoration: const InputDecoration(
              labelText: 'اسم الشركة',
              hintText: 'أدخل اسم الشركة',
              prefixIcon: Icon(Icons.business),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            validator: (val) {
              if (val!.trim().isEmpty || val.trim().length < 2) {
                return 'اسم الشركة يجب أن يكون حرفين على الأقل';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ✅ بناء الخطوة الثانية لاختيار الخطة وإدخال كود التفعيل
  Step _buildStep2() {
    return Step(
      title: const Text('كود التفعيل والخطة'),
      subtitle: Text('الخطة المختارة: ${plans[_selectedPlan]!['nameAr']}'),
      isActive: _currentStep >= 1,
      state: _isCodeValid ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('اختر خطة الاشتراك:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          // قائمة الخطط
          ...plans.keys.map((planKey) {
            final plan = plans[planKey]!;
            return Card(
              color: planKey == _selectedPlan
                  ? plan['color'].withOpacity(0.1)
                  : Colors.grey[50],
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  '${plan['nameAr']} (\$${plan['price']}/${plan['durationDays'] == 30 ? 'شهر' : 'سنة'})',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: plan['color']),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...List.generate(
                      (plan['features'] as List).length,
                      (index) => Text(
                        '• ${(plan['features'] as List)[index]}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                trailing: Radio<String>(
                  value: planKey,
                  groupValue: _selectedPlan,
                  onChanged: (String? value) {
                    setState(() {
                      _selectedPlan = value!;
                      _isCodeValid = false; // إعادة ضبط حالة الكود عند تغيير الخطة
                      _codeVerificationMessage = '';
                      _validCodeObject = null;
                    });
                  },
                ),
                onTap: () {
                  setState(() {
                    _selectedPlan = planKey;
                    _isCodeValid = false;
                    _codeVerificationMessage = '';
                    _validCodeObject = null;
                  });
                },
              ),
            );
          }).toList(),
          const SizedBox(height: 24),

          // حقل كود التفعيل
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _activationCodeController,
                  decoration: const InputDecoration(
                    labelText: 'كود التفعيل',
                    hintText: 'أدخل كود التفعيل',
                    prefixIcon: Icon(Icons.vpn_key),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) {
                    setState(() {
                      _isCodeValid = false; // إعادة ضبط التحقق عند الكتابة
                      _codeVerificationMessage = '';
                      _validCodeObject = null;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _verifyingCode ? null : _verifyActivationCode,
                icon: _verifyingCode
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: const Text('تحقق'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, 60),
                ),
              ),
            ],
          ),
          if (_codeVerificationMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                _codeVerificationMessage,
                style: TextStyle(
                  color: _isCodeValid ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(height: 24),

          // زر طلب شراء الكود
          Center(
            child: TextButton(
              onPressed: () {
                setState(() {
                  _showPurchaseForm = true;
                });
              },
              child: const Text(
                'ليس لديك كود؟ اطلب شراء كود تفعيل الآن!',
                style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
