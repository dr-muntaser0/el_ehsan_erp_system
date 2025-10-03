// lib/screens/signup_screen.dart
import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

import 'admin_dashboard.dart';
import 'login_screen.dart';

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
  String _selectedPlan = 'starter';
  int _currentStep = 0;

  // الخطط الحقيقية مع الأسعار
  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'name': 'Starter',
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'currency': 'USD',
      'durationDays': 30,
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'features': [
        'إدارة حتى 50 مشترك',
        '3 حسابات موظفين',
        '100 منتج',
        'مساحة تخزين 2GB',
        'دعم فني عبر البريد',
        'تقارير أساسية',
      ],
      'color': Colors.blue,
      'recommended': false,
    },
    'professional': {
      'name': 'Professional',
      'nameAr': 'الاحترافي',
      'price': 249.0,
      'currency': 'USD',
      'durationDays': 30,
      'maxUsers': 10,
      'maxSubscribers': 200,
      'maxProducts': 500,
      'storage': '10GB',
      'features': [
        'إدارة حتى 200 مشترك',
        '10 حسابات موظفين',
        '500 منتج',
        'مساحة تخزين 10GB',
        'دعم فني على مدار الساعة',
        'تقارير متقدمة + تصدير Excel',
        'نظام نقاط البيع POS',
        'إدارة الديون والمدفوعات',
      ],
      'color': Colors.purple,
      'recommended': true,
    },
    'enterprise': {
      'name': 'Enterprise',
      'nameAr': 'المؤسسات',
      'price': 599.0,
      'currency': 'USD',
      'durationDays': 30,
      'maxUsers': -1, // غير محدود
      'maxSubscribers': -1,
      'maxProducts': -1,
      'storage': '100GB',
      'features': [
        'مشتركين غير محدودين',
        'موظفين غير محدودين',
        'منتجات غير محدودة',
        'مساحة تخزين 100GB',
        'دعم فني مخصص',
        'تقارير مالية شاملة',
        'API للتكامل مع الأنظمة الخارجية',
        'نسخ احتياطي تلقائي يومي',
        'تدريب مجاني للفريق',
        'أولوية في الدعم الفني',
      ],
      'color': Colors.amber,
      'recommended': false,
    },
  };

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    _companyNameController.dispose();
    _activationCodeController.dispose();
    super.dispose();
  }

  Future<void> _validateAndSignup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // التحقق من كود التفعيل
      final activationCode = _activationCodeController.text.trim();
      
      final codeQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('code', activationCode)
        ..whereEqualTo('isUsed', false)
        ..whereEqualTo('plan', _selectedPlan);

      final codeResponse = await codeQuery.query();

      if (codeResponse.success && codeResponse.results != null && codeResponse.results!.isNotEmpty) {
        final codeObj = codeResponse.results!.first as ParseObject;
        
        // التحقق من صلاحية الكود
        final expiresAt = codeObj.get<DateTime>('expiresAt');
        if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
          throw Exception('كود التفعيل منتهي الصلاحية');
        }

        // إنشاء المستخدم
        final username = _usernameController.text.trim();
        final password = _passwordController.text.trim();
        final email = _emailController.text.trim();
        final companyName = _companyNameController.text.trim();

        final newUser = ParseUser(username, password, email);
        final userResponse = await newUser.signUp();

        if (userResponse.success) {
          final createdUser = userResponse.result as ParseUser;
          final planDetails = plans[_selectedPlan]!;
          
          final subscriptionEndsAt = DateTime.now().add(
            Duration(days: planDetails['durationDays'])
          );

          // إنشاء الشركة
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
            ..set('activationCode', activationCode);

          final companyResponse = await company.save();

          if (companyResponse.success) {
            final savedCompany = companyResponse.result as ParseObject;

            // ربط المستخدم بالشركة
            createdUser
              ..set('tenantCompany', savedCompany)
              ..set('role', 'admin');
            await createdUser.save();

            // تحديث كود التفعيل
            codeObj
              ..set('isUsed', true)
              ..set('usedBy', savedCompany)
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
            await createdUser.delete();
            throw Exception('فشل في إنشاء الشركة');
          }
        } else {
          throw Exception(userResponse.error?.message ?? 'فشل في إنشاء الحساب');
        }
      } else {
        throw Exception('كود التفعيل غير صحيح أو مستخدم بالفعل');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        body: Container(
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
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : Stepper(
                    currentStep: _currentStep,
                    onStepContinue: () {
                      if (_currentStep < 2) {
                        setState(() => _currentStep++);
                      } else {
                        _validateAndSignup();
                      }
                    },
                    onStepCancel: () {
                      if (_currentStep > 0) {
                        setState(() => _currentStep--);
                      } else {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      }
                    },
                    controlsBuilder: (context, details) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Row(
                          children: [
                            ElevatedButton(
                              onPressed: details.onStepContinue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                              ),
                              child: Text(
                                _currentStep == 2 ? 'إنشاء الحساب' : 'التالي',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            TextButton(
                              onPressed: details.onStepCancel,
                              child: Text(_currentStep == 0 ? 'تسجيل الدخول' : 'السابق'),
                            ),
                          ],
                        ),
                      );
                    },
                    steps: [
                      Step(
                        title: const Text('اختر الخطة'),
                        content: _buildPlanSelection(),
                        isActive: _currentStep >= 0,
                        state: _currentStep > 0 ? StepState.complete : StepState.indexed,
                      ),
                      Step(
                        title: const Text('معلومات الشركة'),
                        content: _buildCompanyInfo(),
                        isActive: _currentStep >= 1,
                        state: _currentStep > 1 ? StepState.complete : StepState.indexed,
                      ),
                      Step(
                        title: const Text('كود التفعيل'),
                        content: _buildActivationCode(),
                        isActive: _currentStep >= 2,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanSelection() {
    return Column(
      children: plans.entries.map((entry) {
        final planKey = entry.key;
        final plan = entry.value;
        final isSelected = _selectedPlan == planKey;

        return GestureDetector(
          onTap: () => setState(() => _selectedPlan = planKey),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isSelected ? plan['color'].withOpacity(0.1) : Colors.white,
              border: Border.all(
                color: isSelected ? plan['color'] : Colors.grey.shade300,
                width: isSelected ? 3 : 1,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: isSelected
                  ? [BoxShadow(color: plan['color'].withOpacity(0.3), blurRadius: 10)]
                  : [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan['nameAr'],
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: plan['color'],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${plan['price']}/شهر',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    if (plan['recommended'])
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'موصى به',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const Divider(height: 24),
                ...List<Widget>.from(
                  (plan['features'] as List).map(
                    (feature) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: plan['color'], size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(feature)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCompanyInfo() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _companyNameController,
            decoration: InputDecoration(
              labelText: 'اسم الشركة',
              prefixIcon: const Icon(Icons.business),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (val) => val!.isEmpty ? 'مطلوب' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _usernameController,
            decoration: InputDecoration(
              labelText: 'اسم المستخدم',
              prefixIcon: const Icon(Icons.person),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (val) => val!.isEmpty ? 'مطلوب' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'البريد الإلكتروني',
              prefixIcon: const Icon(Icons.email),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (val) => val!.isEmpty || !val.contains('@') ? 'بريد غير صحيح' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'كلمة المرور',
              prefixIcon: const Icon(Icons.lock),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (val) => val!.length < 6 ? 'كلمة المرور قصيرة' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildActivationCode() {
    final plan = plans[_selectedPlan]!;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: plan['color'].withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                'الخطة المختارة: ${plan['nameAr']}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: plan['color'],
                ),
              ),
              const SizedBox(height: 8),
              Text('\$${plan['price']}/شهر'),
            ],
          ),
        ),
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
          'يرجى إدخال كود التفعيل الذي حصلت عليه من فريق المبيعات',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}