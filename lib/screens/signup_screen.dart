// lib/screens/signup_screen.dart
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
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _activationCodeController = TextEditingController();

  bool _isLoading = false;
  // 💡 سيتم تحديد الخطة تلقائياً من الكود، ولكن يمكن استخدام هذا كخيار افتراضي/مبدئي
  String _selectedPlan = 'starter'; 
  int _currentStep = 0;

  // الخطط الحقيقية مع الأسعار وحدود الميزات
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
  };

  // ✅ دالة لعرض رسائل الخطأ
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


  // 🔑 دالة التسجيل والتحقق من كود التفعيل (تم التعديل عليها)
  Future<void> _validateAndSignup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final activationCode = _activationCodeController.text.trim();
      
      // 1. التحقق من كود التفعيل في كلاس 'ActivationCodes'
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan); // التأكد من تطابق الكود مع الخطة المختارة

      final codeResponse = await codeQuery.query();

      if (codeResponse.success && codeResponse.results != null && codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;
        
        // التحقق من صلاحية الكود (التاريخ)
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          throw Exception('كود التفعيل منتهي الصلاحية');
        }

        // بيانات المستخدم والشركة
        final username = _usernameController.text.trim();
        final password = _passwordController.text.trim();
        final email = _emailController.text.trim();
        final companyName = _companyNameController.text.trim();

        // 2. إنشاء المستخدم أولاً
        final newUser = ParseUser(username, password, email);
        final userResponse = await newUser.signUp();

        if (userResponse.success) {
          final createdUser = userResponse.result as ParseUser;
          final planDetails = plans[_selectedPlan]!;
          
          final subscriptionEndsAt = DateTime.now().add(
            Duration(days: planDetails['durationDays'])
          );

          // 3. إنشاء الشركة (TenantCompany)
          final company = ParseObject('TenantCompany')
            ..set('tenantName', companyName)
            ..set('companyAdmin', createdUser)
            ..set('subscriptionPlan', _selectedPlan)
            ..set('subscriptionExpiresAt', subscriptionEndsAt)
            ..set('isActive', true)
            ..set('maxUsers', planDetails['maxUsers'])
            ..set('maxSubscribers', planDetails['maxSubscribers'])
            ..set('maxProducts', planDetails['maxProducts'])
            ..set('storageLimit', planDetails['storage'])
            
            // ربط كائن ActivationCodes بالشركة باستخدام Pointer
            ..set('activationCodeObject', codeObj);

          final companyResponse = await company.save();

          if (companyResponse.success) {
            final savedCompany = companyResponse.result as ParseObject;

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
              ..set('usedAt', DateTime.now());
            await codeObj.save();

            if (mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AdminDashboard()),
                (route) => false,
              );
            }
          } else {
            // فشل إنشاء الشركة: يجب حذف المستخدم الذي تم إنشاؤه مسبقاً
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
        ),
      ),
    );
  }

  // ----------------------------------------------------------------------
  // ------------------------- مكونات الـ UI -------------------------------
  // ----------------------------------------------------------------------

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
              prefixIcon: Icon(Icons.person),
            ),
            validator: (val) => val!.isEmpty ? 'اسم المستخدم مطلوب' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور',
              prefixIcon: Icon(Icons.lock),
            ),
            validator: (val) => val!.length < 6 ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني (للمدير)',
              prefixIcon: Icon(Icons.email),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (val) => val!.isEmpty || !val.contains('@') ? 'بريد إلكتروني صالح مطلوب' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyNameController,
            decoration: const InputDecoration(
              labelText: 'اسم الشركة',
              prefixIcon: Icon(Icons.business),
            ),
            validator: (val) => val!.isEmpty ? 'اسم الشركة مطلوب' : null,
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
          ),
        ],
      ),
      isActive: _currentStep >= 1,
      state: _currentStep > 1 ? StepState.complete : StepState.editing,
    );
  }

  Widget _buildPlanSummary(Map<String, dynamic> plan) {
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
                    ),
                  ),
                ],
              ),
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
}