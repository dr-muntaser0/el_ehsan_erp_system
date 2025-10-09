// lib/screens/employees_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:ui' as ui;

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  List<ParseObject> _employees = [];
  bool _isLoading = true;
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _salaryController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);

    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) return;

      // التصحيح: استخدام QueryBuilder الصحيح
      final query = QueryBuilder<ParseObject>(ParseObject('Employees'))
        ..whereEqualTo('tenantAdmin', currentUser.toPointer())
        ..orderByDescending('createdAt');

      final response = await query.query();

      if (response.success && response.results != null) {
        setState(() {
          _employees = response.results!.cast<ParseObject>();
        });
      } else {
        _showError('فشل في تحميل الموظفين: ${response.error?.message}');
      }
    } catch (e) {
      _showError('خطأ في تحميل الموظفين: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addEmployee() async {
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      _showError('يرجى ملء جميع الحقول المطلوبة');
      return;
    }

    if (_passwordController.text.length < 6) {
      _showError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');

      // أولاً: إنشاء حساب مستخدم للموظف في Back4App
      final employeeUser = ParseUser(
        _emailController.text.trim(),
        _passwordController.text,
        _emailController.text.trim(),
      )
        ..set('username', _emailController.text.trim())
        ..set('email', _emailController.text.trim())
        ..set('userType', 'employee');

      final signUpResponse = await employeeUser.signUp();

      if (signUpResponse.success) {
        // ثانياً: إنشاء سجل في جدول Employees
        final employeeRecord = ParseObject('Employees')
          ..set('tenantAdmin', currentUser.toPointer())
          ..set('user', employeeUser.toPointer())
          ..set('name', _nameController.text.trim())
          ..set('email', _emailController.text.trim())
          ..set('phone', _phoneController.text.trim())
          ..set('salary', double.tryParse(_salaryController.text) ?? 3000)
          ..set('position', 'موظف')
          ..set('isActive', true)
          ..set('hireDate', DateTime.now());

        final employeeResponse = await employeeRecord.save();

        if (employeeResponse.success) {
          _showSuccess('تم إضافة الموظف بنجاح');
          
          // تنظيف الحقول
          _nameController.clear();
          _emailController.clear();
          _passwordController.clear();
          _phoneController.clear();
          _salaryController.clear();
          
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
          title: const Text('إدارة الموظفين'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadEmployees,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // نموذج إضافة موظف جديد
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'إضافة موظف جديد',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'اسم الموظف',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'البريد الإلكتروني',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.email),
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                labelText: 'رقم الهاتف (اختياري)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _salaryController,
                              decoration: const InputDecoration(
                                labelText: 'الراتب الشهري',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.attach_money),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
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
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // قائمة الموظفين
                    Expanded(
                      child: _employees.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.people_outline, size: 64, color: Colors.grey),
                                  SizedBox(height: 16),
                                  Text(
                                    'لا يوجد موظفين',
                                    style: TextStyle(fontSize: 18, color: Colors.grey),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: _employees.length,
                              itemBuilder: (context, index) {
                                final employee = _employees[index];
                                final isActive = employee.get<bool>('isActive') ?? false;
                                final salary = employee.get<num>('salary')?.toDouble() ?? 0.0;
                                
                                // التصحيح: استخدام get method بدلاً من property مباشرة
                                final String email = employee.get<String>('email') ?? 'لا يوجد بريد';
                                final String name = employee.get<String>('name') ?? 'غير معروف';
                                final String phone = employee.get<String>('phone') ?? 'لا يوجد';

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
                                    title: Text(name),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('البريد: $email'),
                                        Text('الهاتف: $phone'),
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
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
