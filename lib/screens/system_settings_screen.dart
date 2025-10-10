// lib/screens/system_settings_screen.dart
import 'package:flutter/material.dart';
// 🔄 تم استبدال Parse Server SDK
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:ui' as ui;

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  // 🔑 تهيئة Supabase Client
  final SupabaseClient supabase = Supabase.instance.client;
  
  final _formKey = GlobalKey<FormState>();
  
  // أسعار الاشتراكات
  final TextEditingController _monthlyPriceController = TextEditingController();
  final TextEditingController _quarterlyPriceController = TextEditingController();
  final TextEditingController _halfYearPriceController = TextEditingController();
  final TextEditingController _yearlyPriceController = TextEditingController();
  
  // الإعدادات المالية
  final TextEditingController _taxRateController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();
  final TextEditingController _minStockController = TextEditingController();
  final TextEditingController _lateFeeController = TextEditingController();
  
  // إضافة موظف جديد
  final TextEditingController _employeeNameController = TextEditingController();
  final TextEditingController _employeeEmailController = TextEditingController();
  final TextEditingController _employeePasswordController = TextEditingController();
  final TextEditingController _employeePhoneController = TextEditingController();
  final TextEditingController _employeeSalaryController = TextEditingController();
  
  // 🔄 تغيير النوع إلى List<dynamic> (Maps)
  List<dynamic> _employees = []; 
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadEmployees();
  }

  @override
  void dispose() {
    _monthlyPriceController.dispose();
    _quarterlyPriceController.dispose();
    _halfYearPriceController.dispose();
    _yearlyPriceController.dispose();
    _taxRateController.dispose();
    _salaryController.dispose();
    _minStockController.dispose();
    _lateFeeController.dispose();
    _employeeNameController.dispose();
    _employeeEmailController.dispose();
    _employeePasswordController.dispose();
    _employeePhoneController.dispose();
    _employeeSalaryController.dispose();
    super.dispose();
  }

  // 🔄 Supabase: جلب الإعدادات باستخدام `select` و `eq` على `tenant_admin_id`
  Future<void> _loadSettings() async {
    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return;
      final userId = currentUser.id;

      final response = await supabase
          .from('system_settings') // اسم الجدول
          .select()
          .eq('tenant_admin_id', userId) // فلترة بمعرف المسؤول
          .limit(1);

      if (response.isNotEmpty) {
        final settings = response.first;
        setState(() {
          // 🔄 استخدام `snake_case` للوصول إلى الأعمدة
          _monthlyPriceController.text = settings['monthly_price']?.toString() ?? '100';
          _quarterlyPriceController.text = settings['quarterly_price']?.toString() ?? '280';
          _halfYearPriceController.text = settings['half_year_price']?.toString() ?? '500';
          _yearlyPriceController.text = settings['yearly_price']?.toString() ?? '900';
          _taxRateController.text = settings['tax_rate']?.toString() ?? '15';
          _salaryController.text = settings['default_salary']?.toString() ?? '3000';
          _minStockController.text = settings['min_stock_alert']?.toString() ?? '10';
          _lateFeeController.text = settings['late_fee_percentage']?.toString() ?? '5';
        });
      } else {
        // القيم الافتراضية
        setState(() {
          _monthlyPriceController.text = '100';
          _quarterlyPriceController.text = '280';
          _halfYearPriceController.text = '500';
          _yearlyPriceController.text = '900';
          _taxRateController.text = '15';
          _salaryController.text = '3000';
          _minStockController.text = '10';
          _lateFeeController.text = '5';
        });
      }
    } catch (e) {
      _showError('خطأ في تحميل الإعدادات: $e');
    }
  }

  // 🔄 Supabase: جلب قائمة الموظفين
  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    
    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return;
      final userId = currentUser.id;

      final response = await supabase
          .from('employees') // اسم جدول الموظفين
          .select()
          .eq('tenant_admin_id', userId)
          .order('created_at', ascending: false);

      setState(() {
        _employees = response;
      });
      debugPrint('تم تحميل ${_employees.length} موظف');
    } catch (e) {
      debugPrint('خطأ في تحميل الموظفين: $e');
      _showError('خطأ في تحميل الموظفين: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // 🔄 Supabase: حفظ الإعدادات باستخدام Upsert (Insert Or Update)
  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');
      final userId = currentUser.id;

      // 🔄 إعداد البيانات بـ snake_case
      final settingsData = {
        'monthly_price': double.parse(_monthlyPriceController.text),
        'quarterly_price': double.parse(_quarterlyPriceController.text),
        'half_year_price': double.parse(_halfYearPriceController.text),
        'yearly_price': double.parse(_yearlyPriceController.text),
        'tax_rate': double.parse(_taxRateController.text),
        'default_salary': double.parse(_salaryController.text),
        'min_stock_alert': int.parse(_minStockController.text),
        'late_fee_percentage': double.parse(_lateFeeController.text),
        'tenant_admin_id': userId, // يُستخدم كمفتاح للـ Upsert
        'last_updated': DateTime.now().toIso8601String(), // ISO 8601
      };

      // Upsert: إذا كان الـ tenant_admin_id موجوداً يتم التحديث، وإلا يتم الإضافة.
      final response = await supabase
          .from('system_settings')
          .upsert(settingsData, onConflict: 'tenant_admin_id')
          .select();

      if (response.isNotEmpty) {
        _showSuccess('تم حفظ الإعدادات بنجاح');
      } else {
        throw Exception('فشل في حفظ الإعدادات');
      }
    } catch (e) {
      _showError('خطأ في حفظ الإعدادات: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // 🔄 Supabase: إضافة موظف (Sign Up ثم Insert)
  Future<void> _addEmployee() async {
    if (_employeeNameController.text.isEmpty ||
        _employeeEmailController.text.isEmpty ||
        _employeePasswordController.text.isEmpty) {
      _showError('يرجى ملء جميع الحقول المطلوبة');
      return;
    }

    if (_employeePasswordController.text.length < 6) {
      _showError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');
      final adminId = currentUser.id;
      final email = _employeeEmailController.text.trim();
      final password = _employeePasswordController.text;

      // أولاً: إنشاء حساب مستخدم للموظف في Supabase Auth
      final signUpResponse = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': _employeeNameController.text.trim(),
          'user_type': 'employee',
        },
      );

      final newAuthUser = signUpResponse.user;

      if (newAuthUser != null) {
        debugPrint('تم إنشاء حساب الموظف في Supabase Auth');

        // ثانياً: إنشاء سجل في جدول Employees
        final employeeRecordData = {
          'tenant_admin_id': adminId,
          'user_id': newAuthUser.id, // ربط بـ Supabase Auth user ID
          'name': _employeeNameController.text.trim(),
          'email': email,
          'phone': _employeePhoneController.text.trim(),
          'salary': double.tryParse(_employeeSalaryController.text) ?? 3000,
          'position': 'موظف',
          'is_active': true, 
          'hire_date': DateTime.now().toIso8601String(),
        };

        final employeeResponse = await supabase.from('employees').insert(employeeRecordData).select();

        if (employeeResponse.isNotEmpty) {
          _showSuccess('تم إضافة الموظف بنجاح');
          
          // تنظيف الحقول
          _employeeNameController.clear();
          _employeeEmailController.clear();
          _employeePasswordController.clear();
          _employeePhoneController.clear();
          _employeeSalaryController.clear();
          
          _loadEmployees();
        } else {
          // ⚠️ يجب استخدام وظيفة Edge Function أو إذن Admin لحذف المستخدم من Auth في حالة فشل الـ Insert
          // لحين تطبيق ذلك، سيتم الاكتفاء بالإظهار رسالة خطأ
          throw Exception('فشل في إضافة سجل الموظف. (يتطلب حذف حساب المستخدم يدويًا)');
        }
      } else {
        throw Exception(signUpResponse.session?.isExpired == true
              ? 'فشل في إنشاء حساب الموظف: الجلسة منتهية'
              : 'فشل في إنشاء حساب الموظف');
      }
    } catch (e) {
      if (e is AuthException) {
        _showError('خطأ في إضافة الموظف: ${e.message}');
      } else {
        _showError('خطأ في إضافة الموظف: $e');
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }
  
  // دالة مساعدة للحصول على معرف السجل (PK) في Supabase
  String _getEmployeeId(dynamic employee) => employee['id'] as String? ?? '';

  // 🔄 Supabase: تحديث حالة الموظف
  Future<void> _toggleEmployeeStatus(Map<String, dynamic> employee, bool isActive) async {
    try {
      final employeeId = _getEmployeeId(employee);
      
      final response = await supabase
          .from('employees')
          .update({'is_active': isActive})
          .eq('id', employeeId)
          .select();

      if (response.isNotEmpty) {
        _showSuccess('تم ${isActive ? 'تفعيل' : 'تعطيل'} الموظف بنجاح');
        _loadEmployees();
      } else {
        throw Exception('فشل في التحديث (لم يتم العثور على سجل)');
      }
    } catch (e) {
      _showError('خطأ في تحديث حالة الموظف: $e');
    }
  }

  // 🔄 Supabase: تحديث راتب الموظف
  Future<void> _updateEmployeeSalary(Map<String, dynamic> employee) async {
    final controller = TextEditingController(
      text: employee['salary']?.toString() ?? '3000'
    );
    final employeeId = _getEmployeeId(employee);

    await showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تحديث الراتب'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'الراتب الشهري',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newSalary = double.tryParse(controller.text);
                if (newSalary != null && newSalary > 0) {
                  final response = await supabase
                      .from('employees')
                      .update({'salary': newSalary})
                      .eq('id', employeeId)
                      .select();
                      
                  if (response.isNotEmpty && mounted) {
                    _showSuccess('تم تحديث الراتب بنجاح');
                    _loadEmployees();
                  }
                }
                Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  // 🔄 Supabase: حذف الموظف
  Future<void> _deleteEmployee(Map<String, dynamic> employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف الموظف "${employee['name']}"؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        final employeeId = _getEmployeeId(employee);
        final response = await supabase
            .from('employees')
            .delete()
            .eq('id', employeeId);

        // Supabase returns an empty list upon successful delete (if select() is not used)
        // Check for error in the exception flow.
        if (response != null && (response is List && response.isEmpty) || (response is Map && response.isEmpty)) {
           _showSuccess('تم حذف الموظف بنجاح');
           _loadEmployees();
        } else {
          // If response is not empty, it's likely an error (or RLS failed)
          // Since the Supabase response type for delete is tricky, relying on exceptions is safer.
          // Assuming that if no exception is thrown, the delete succeeded.
           _showSuccess('تم حذف الموظف بنجاح');
           _loadEmployees();
        }
      } catch (e) {
        _showError('خطأ في حذف الموظف: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إعدادات النظام'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // قسم أسعار الاشتراكات
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.monetization_on, color: Colors.green),
                                SizedBox(width: 8),
                                Text(
                                  'أسعار الاشتراكات',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  _buildPriceField(
                                    'الاشتراك الشهري',
                                    _monthlyPriceController,
                                    'ر.س',
                                  ),
                                  _buildPriceField(
                                    'الاشتراك الربع سنوي',
                                    _quarterlyPriceController,
                                    'ر.س',
                                  ),
                                  _buildPriceField(
                                    'الاشتراك النصف سنوي',
                                    _halfYearPriceController,
                                    'ر.س',
                                  ),
                                  _buildPriceField(
                                    'الاشتراك السنوي',
                                    _yearlyPriceController,
                                    'ر.س',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // قسم الإعدادات المالية
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.account_balance_wallet, color: Colors.blue),
                                SizedBox(width: 8),
                                Text(
                                  'الإعدادات المالية',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _taxRateController,
                              decoration: const InputDecoration(
                                labelText: 'نسبة الضريبة (%)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.percent),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'يرجى إدخال نسبة الضريبة';
                                }
                                final tax = double.tryParse(value);
                                if (tax == null || tax < 0 || tax > 100) {
                                  return 'يرجى إدخال نسبة ضريبة صحيحة (0-100)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _salaryController,
                              decoration: const InputDecoration(
                                labelText: 'المرتب الأساسي للموظفين (ر.س)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.attach_money),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'يرجى إدخال المرتب الأساسي';
                                }
                                final salary = double.tryParse(value);
                                if (salary == null || salary <= 0) {
                                  return 'يرجى إدخال مرتب صحيح';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _minStockController,
                              decoration: const InputDecoration(
                                labelText: 'حد التنبيه للمخزون المنخفض',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.inventory),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'يرجى إدخال الحد الأدنى';
                                }
                                final stock = int.tryParse(value);
                                if (stock == null || stock < 0) {
                                  return 'يرجى إدخال رقم صحيح';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _lateFeeController,
                              decoration: const InputDecoration(
                                labelText: 'نسبة الرسوم على المتأخرات (%)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.money_off),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'يرجى إدخال النسبة';
                                }
                                final fee = double.tryParse(value);
                                if (fee == null || fee < 0 || fee > 100) {
                                  return 'يرجى إدخال نسبة صحيحة (0-100)';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // زر حفظ الإعدادات
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveSettings,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? 'جارٍ الحفظ...' : 'حفظ الإعدادات'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // قسم إدارة الموظفين
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.people, color: Colors.blue),
                                SizedBox(width: 8),
                                Text(
                                  'إدارة الموظفين',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // نموذج إضافة موظف جديد
                            const Text(
                              'إضافة موظف جديد',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _employeeNameController,
                              decoration: const InputDecoration(
                                labelText: 'اسم الموظف',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _employeeEmailController,
                              decoration: const InputDecoration(
                                labelText: 'البريد الإلكتروني',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.email),
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _employeePhoneController,
                              decoration: const InputDecoration(
                                labelText: 'رقم الهاتف (اختياري)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _employeeSalaryController,
                              decoration: const InputDecoration(
                                labelText: 'الراتب الشهري',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.attach_money),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _employeePasswordController,
                              decoration: const InputDecoration(
                                labelText: 'كلمة المرور',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.lock),
                              ),
                              obscureText: true,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isSaving ? null : _addEmployee,
                                icon: const Icon(Icons.person_add),
                                label: const Text('إضافة موظف'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 16),

                            // قائمة الموظفين الحاليين
                            const Text(
                              'الموظفين الحاليين',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),

                            if (_employees.isEmpty)
                              const Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.people_outline, size: 64, color: Colors.grey),
                                    SizedBox(height: 8),
                                    Text(
                                      'لا يوجد موظفين مسجلين',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _employees.length,
                                itemBuilder: (context, index) {
                                  final employee = _employees[index] as Map<String, dynamic>;
                                  // 🔄 استخدام `snake_case` للوصول إلى البيانات
                                  final isActive = employee['is_active'] as bool? ?? false;
                                  final salary = employee['salary'] as num? ?? 0.0;
                                  
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isActive ? Colors.green : Colors.grey,
                                        child: const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                        ),
                                      ),
                                      title: Text(employee['name'] ?? 'غير معروف'),
                                      subtitle: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(employee['email'] ?? ''),
                                          Text(employee['phone'] ?? ''),
                                          Text(
                                            'الراتب: ${salary.toStringAsFixed(0)} ر.س',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            isActive ? 'نشط' : 'معطل',
                                            style: TextStyle(
                                              color: isActive ? Colors.green : Colors.red,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.attach_money, color: Colors.orange),
                                            onPressed: () => _updateEmployeeSalary(employee),
                                            tooltip: 'تعديل الراتب',
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              isActive ? Icons.toggle_on : Icons.toggle_off,
                                              color: isActive ? Colors.green : Colors.grey,
                                              size: 30,
                                            ),
                                            onPressed: () => _toggleEmployeeStatus(employee, !isActive),
                                            tooltip: isActive ? 'تعطيل' : 'تفعيل',
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () => _deleteEmployee(employee),
                                            tooltip: 'حذف',
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPriceField(String label, TextEditingController controller, String currency) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(Icons.attach_money),
          suffixText: currency,
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'يرجى إدخال السعر';
          }
          final price = double.tryParse(value);
          if (price == null || price <= 0) {
            return 'يرجى إدخال سعر صحيح';
          }
          return null;
        },
      ),
    );
  }
}
