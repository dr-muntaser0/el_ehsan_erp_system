import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:ui' as ui;

// تعريف نوع الموظف ليتناسب مع البيانات المسترجعة من Supabase
typedef Employee = Map<String, dynamic>;

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  // تغيير نوع القائمة ليتناسب مع Supabase
  List<Employee> _employees = []; 
  bool _isLoading = true;
  bool _isSaving = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();

  // الحصول على عميل Supabase
  final SupabaseClient supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // التأكد من أن المستخدم الحالي مسجل الدخول قبل التحميل
    if (supabase.auth.currentUser != null) {
      _loadEmployees();
    } else {
      setState(() => _isLoading = false);
      _showError('يرجى تسجيل الدخول أولاً.');
    }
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

  // **استبدال منطق جلب الموظفين بـ Supabase**
  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // جلب الموظفين المرتبطين بالمدير الحالي (tenant_admin_id)
      final response = await supabase
          .from('employees') // اسم الجدول
          .select()
          .eq('tenant_admin_id', currentUserId) // الشرط الرئيسي
          .order('name', ascending: true); // الترتيب حسب الاسم

      setState(() {
        _employees = List<Employee>.from(response);
      });
    } on PostgrestException catch (e) {
      _showError('فشل في تحميل الموظفين: ${e.message}');
    } catch (e) {
      _showError('خطأ غير متوقع: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // **استبدال منطق إضافة الموظف بـ Supabase (يتطلب خطوتين: Auth ثم جدول)**
  Future<void> _addEmployee() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final phone = _phoneController.text.trim();
    final salary = double.tryParse(_salaryController.text) ?? 3000.0;
    
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showError('يرجى ملء جميع الحقول المطلوبة');
      return;
    }

    if (password.length < 6) {
      _showError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }
    
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) {
      _showError('خطأ: المستخدم المدير غير مسجل الدخول.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // **الخطوة 1: إنشاء حساب المستخدم في Supabase Auth**
      final AuthResponse authResponse = await supabase.auth.signUp(
        email: email,
        password: password,
        // يمكنك إضافة metadata هنا لتحديد نوع المستخدم، مثلاً:
        // data: {'user_type': 'employee'},
      );
      
      final newEmployeeUser = authResponse.user;

      if (newEmployeeUser == null) {
        throw Exception('فشل في إنشاء حساب المستخدم: ${authResponse.session?.user.email ?? 'غير معروف'}');
      }

      // **الخطوة 2: إنشاء سجل في جدول Employees**
      final employeeRecord = {
        'tenant_admin_id': currentUserId, // ربط الموظف بالمدير الحالي
        'user_id': newEmployeeUser.id,     // ربط سجل الموظف بحسابه في Auth
        'name': name,
        'email': email,
        'phone': phone,
        'salary': salary,
        'position': 'موظف', // افتراضي
        'is_active': true,
        'hire_date': DateTime.now().toIso8601String(),
      };

      final List<Employee> response = await supabase
          .from('employees')
          .insert(employeeRecord)
          .select();

      if (response.isNotEmpty) {
        _showSuccess('تم إضافة الموظف بنجاح');
        
        // تنظيف الحقول
        _nameController.clear();
        _emailController.clear();
        _passwordController.clear();
        _phoneController.clear();
        _salaryController.clear();
        
        _loadEmployees();
      } else {
        // إذا فشل حفظ سجل الموظف، نحتاج لإعادة ترتيب العملية أو التعامل مع خطأ Auth
        // لا توجد طريقة مباشرة لحذف مستخدم Auth تم إنشاؤه بواسطة 'signUp' إلا عبر 'admin.deleteUser', 
        // والتي تتطلب مفتاح الخدمة وتُنَفّذ عادةً في الـ Edge Functions/Backend.
        // للتطبيق المباشر، سنكتفي بعرض الخطأ.
        throw Exception('فشل في إضافة سجل الموظف في قاعدة البيانات.');
      }
    } on AuthException catch (e) {
      _showError('خطأ في التسجيل: ${e.message}');
    } on PostgrestException catch (e) {
       _showError('خطأ في قاعدة البيانات: ${e.message}');
    } catch (e) {
      _showError('خطأ في إضافة الموظف: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // **استبدال منطق تفعيل/تعطيل الموظف بـ Supabase**
  Future<void> _toggleEmployeeStatus(Employee employee, bool isActive) async {
    final employeeId = employee['id'];
    if (employeeId == null) return;

    try {
      // تحديث حقل is_active في جدول employees
      await supabase
          .from('employees')
          .update({'is_active': isActive})
          .eq('id', employeeId);

      // تحديث حالة المستخدم في Auth (اختياري، ويتطلب مفتاح الخدمة/وظيفة)
      // قد لا يكون ضرورياً إذا كان RLS يعتمد فقط على حقل is_active في جدول employees
      // **ملاحظة:** لا يمكن تعطيل/تفعيل مستخدم Supabase Auth مباشرةً من العميل.
      // يجب استخدام Edge Function أو Supabase Admin API.
      // هنا، سنعتمد على التحديث في جدول `employees` فقط.

      _showSuccess('تم ${isActive ? 'تفعيل' : 'تعطيل'} الموظف بنجاح');
      _loadEmployees();
    } on PostgrestException catch (e) {
      _showError('فشل في تحديث حالة الموظف: ${e.message}');
    } catch (e) {
      _showError('خطأ في تحديث حالة الموظف: $e');
    }
  }

  // **استبدال منطق تحديث الراتب بـ Supabase**
  Future<void> _updateEmployeeSalary(Employee employee) async {
    final employeeId = employee['id'];
    if (employeeId == null) return;

    final controller = TextEditingController(
      text: (employee['salary'] as num?)?.toStringAsFixed(0) ?? '3000'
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
                  try {
                    await supabase
                        .from('employees')
                        .update({'salary': newSalary})
                        .eq('id', employeeId);
                        
                    if (mounted) {
                      _showSuccess('تم تحديث الراتب بنجاح');
                      _loadEmployees();
                    }
                  } on PostgrestException catch (e) {
                    if (mounted) _showError('فشل التحديث: ${e.message}');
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

  // **استبدال منطق حذف الموظف بـ Supabase**
  Future<void> _deleteEmployee(Employee employee) async {
    final employeeId = employee['id'];
    final employeeName = employee['name'] as String? ?? 'غير معروف';
    if (employeeId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف الموظف "$employeeName"؟ سيتم حذف سجل الموظف ولكن قد يبقى حسابه معطلاً في نظام التوثيق.'),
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
        // حذف سجل الموظف من جدول employees
        await supabase
            .from('employees')
            .delete()
            .eq('id', employeeId);
        
        // **ملاحظة:** لا يمكن حذف مستخدم Supabase Auth بشكل مباشر من العميل.
        // يجب استخدام Edge Function أو Supabase Admin API لحذف حساب المستخدم المرتبط.

        _showSuccess('تم حذف سجل الموظف بنجاح');
        _loadEmployees();
      } on PostgrestException catch (e) {
        _showError('خطأ في حذف الموظف: ${e.message}');
      } catch (e) {
        _showError('خطأ غير متوقع في الحذف: $e');
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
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
                                icon: _isSaving
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : const Icon(Icons.person_add),
                                label: Text(_isSaving ? 'جاري الإضافة...' : 'إضافة موظف'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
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
                                final isActive = employee['is_active'] as bool? ?? false;
                                final salary = (employee['salary'] as num?)?.toDouble() ?? 0.0;
                                
                                final String email = employee['email'] as String? ?? 'لا يوجد بريد';
                                final String name = employee['name'] as String? ?? 'غير معروف';
                                final String phone = employee['phone'] as String? ?? 'لا يوجد';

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
