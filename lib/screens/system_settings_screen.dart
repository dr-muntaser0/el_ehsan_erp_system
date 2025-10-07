// lib/screens/system_settings_screen.dart
import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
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
  
  List<ParseObject> _employees = [];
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

  Future<void> _loadSettings() async {
    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) return;

      final query = QueryBuilder<ParseObject>(ParseObject('SystemSettings'))
        ..whereEqualTo('tenantAdmin', currentUser.toPointer());

      final response = await query.query();

      if (response.success && response.results != null && response.results!.isNotEmpty) {
        final settings = response.results!.first as ParseObject;
        setState(() {
          _monthlyPriceController.text = settings.get<num>('monthlyPrice')?.toString() ?? '100';
          _quarterlyPriceController.text = settings.get<num>('quarterlyPrice')?.toString() ?? '280';
          _halfYearPriceController.text = settings.get<num>('halfYearPrice')?.toString() ?? '500';
          _yearlyPriceController.text = settings.get<num>('yearlyPrice')?.toString() ?? '900';
          _taxRateController.text = settings.get<num>('taxRate')?.toString() ?? '15';
          _salaryController.text = settings.get<num>('defaultSalary')?.toString() ?? '3000';
          _minStockController.text = settings.get<num>('minStockAlert')?.toString() ?? '10';
          _lateFeeController.text = settings.get<num>('lateFeePercentage')?.toString() ?? '5';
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

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    
    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) return;

      // استخدام جدول Employees بدلاً من _User
      final query = QueryBuilder<ParseObject>(ParseObject('Employees'))
        ..whereEqualTo('tenantAdmin', currentUser.toPointer())
        ..orderByDescending('createdAt');

      final response = await query.query();

      if (response.success && response.results != null) {
        setState(() {
          _employees = response.results!.cast<ParseObject>();
        });
        print('تم تحميل ${_employees.length} موظف');
      } else {
        print('فشل في تحميل الموظفين: ${response.error?.message}');
      }
    } catch (e) {
      print('خطأ في تحميل الموظفين: $e');
      _showError('خطأ في تحميل الموظفين: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');

      // البحث عن الإعدادات الحالية أو إنشاء جديدة
      final query = QueryBuilder<ParseObject>(ParseObject('SystemSettings'))
        ..whereEqualTo('tenantAdmin', currentUser.toPointer());

      final response = await query.query();
      ParseObject settings;

      if (response.success && response.results != null && response.results!.isNotEmpty) {
        settings = response.results!.first as ParseObject;
      } else {
        settings = ParseObject('SystemSettings')
          ..set('tenantAdmin', currentUser.toPointer());
      }

      // تحديث الإعدادات
      settings
        ..set('monthlyPrice', double.parse(_monthlyPriceController.text))
        ..set('quarterlyPrice', double.parse(_quarterlyPriceController.text))
        ..set('halfYearPrice', double.parse(_halfYearPriceController.text))
        ..set('yearlyPrice', double.parse(_yearlyPriceController.text))
        ..set('taxRate', double.parse(_taxRateController.text))
        ..set('defaultSalary', double.parse(_salaryController.text))
        ..set('minStockAlert', int.parse(_minStockController.text))
        ..set('lateFeePercentage', double.parse(_lateFeeController.text))
        ..set('lastUpdated', DateTime.now());

      final saveResponse = await settings.save();

      if (saveResponse.success) {
        _showSuccess('تم حفظ الإعدادات بنجاح');
      } else {
        throw Exception(saveResponse.error?.message ?? 'فشل في الحفظ');
      }
    } catch (e) {
      _showError('خطأ في حفظ الإعدادات: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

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
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');

      // أولاً: إنشاء حساب مستخدم للموظف في Back4App
      final employeeUser = ParseUser(
        _employeeEmailController.text.trim(),
        _employeePasswordController.text,
        _employeeEmailController.text.trim(),
      )
        ..set('username', _employeeEmailController.text.trim())
        ..set('email', _employeeEmailController.text.trim())
        ..set('userType', 'employee');

      final signUpResponse = await employeeUser.signUp();

      if (signUpResponse.success) {
        print('تم إنشاء حساب الموظف في Back4App');

        // ثانياً: إنشاء سجل في جدول Employees
        final employeeRecord = ParseObject('Employees')
          ..set('tenantAdmin', currentUser.toPointer())
          ..set('user', employeeUser.toPointer()) // ربط بحساب المستخدم
          ..set('name', _employeeNameController.text.trim())
          ..set('email', _employeeEmailController.text.trim())
          ..set('phone', _employeePhoneController.text.trim())
          ..set('salary', double.tryParse(_employeeSalaryController.text) ?? 3000)
          ..set('position', 'موظف')
          ..set('isActive', true)
          ..set('hireDate', DateTime.now());

        final employeeResponse = await employeeRecord.save();

        if (employeeResponse.success) {
          _showSuccess('تم إضافة الموظف بنجاح');
          
          // تنظيف الحقول
          _employeeNameController.clear();
          _employeeEmailController.clear();
          _employeePasswordController.clear();
          _employeePhoneController.clear();
          _employeeSalaryController.clear();
          
          // إعادة تحميل قائمة الموظفين
          _loadEmployees();
        } else {
          // إذا فشل حفظ سجل الموظف، نقوم بحذف حساب المستخدم
          await employeeUser.delete();
          throw Exception(employeeResponse.error?.message ?? 'فشل في إضافة سجل الموظف');
        }
      } else {
        throw Exception(signUpResponse.error?.message ?? 'فشل في إنشاء حساب الموظف');
      }
    } catch (e) {
      print('خطأ تفصيلي في إضافة الموظف: $e');
      _showError('خطأ في إضافة الموظف: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleEmployeeStatus(ParseObject employee, bool isActive) async {
    try {
      employee.set('isActive', isActive);
      final response = await employee.save();

      if (response.success) {
        _showSuccess('تم ${isActive ? 'تفعيل' : 'تعطيل'} الموظف بنجاح');
        _loadEmployees();
      } else {
        throw Exception(response.error?.message ?? 'فشل في التحديث');
      }
    } catch (e) {
      _showError('خطأ في تحديث حالة الموظف: $e');
    }
  }

  Future<void> _updateEmployeeSalary(ParseObject employee) async {
    final controller = TextEditingController(
      text: employee.get<num>('salary')?.toString() ?? '3000'
    );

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
                  employee.set('salary', newSalary);
                  final response = await employee.save();
                  if (response.success && mounted) {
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

  Future<void> _deleteEmployee(ParseObject employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف الموظف "${employee.get<String>('name')}"؟'),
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
        final response = await employee.delete();
        if (response.success) {
          _showSuccess('تم حذف الموظف بنجاح');
          _loadEmployees();
        } else {
          throw Exception(response.error?.message ?? 'فشل في الحذف');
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
                                  final employee = _employees[index];
                                  final isActive = employee.get<bool>('isActive') ?? false;
                                  final salary = employee.get<num>('salary')?.toDouble() ?? 0.0;
                                  
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: isActive ? Colors.green : Colors.grey,
                                        child: Icon(
                                          Icons.person,
                                          color: Colors.white,
                                        ),
                                      ),
                                      title: Text(employee.get<String>('name') ?? 'غير معروف'),
                                      subtitle: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(employee.get<String>('email') ?? ''),
                                          Text(employee.get<String>('phone') ?? ''),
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