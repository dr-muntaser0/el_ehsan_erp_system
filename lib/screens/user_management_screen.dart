// lib/screens/user_management_screen.dart

import 'package:flutter/material.dart';
// 🔄 استبدال Parse Server SDK بمكتبة Supabase
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:ui' as ui;

class UserManagementScreen extends StatefulWidget {
  // 🔑 يمكن تمرير tenantAdminId إذا كانت الشاشة عامة
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  // 🔑 تهيئة Supabase Client
  final SupabaseClient supabase = Supabase.instance.client;

  // 🔄 تغيير النوع إلى List<dynamic> حيث تحتوي على Map<String, dynamic>
  List<dynamic> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  // 🔄 Supabase: جلب جميع المستخدمين (باستثناء السوبر أدمن/العميل الحالي)
  Future<void> _fetchUsers() async {
    setState(() => _loading = true);

    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return;
      final currentUserId = currentUser.id;

      // ⚠️ ملاحظة: نفترض هنا أن جدول 'profiles' يحتوي على جميع المستخدمين
      // ونقوم بفلترة السوبر أدمن (super_admin) أو العميل الحالي.
      // يجب أن يتم إعداد Row Level Security (RLS) في Supabase للسماح للمسؤول بجلب مستخدميه فقط.
      final response = await supabase
          .from('profiles') // نفترض أن هذا هو جدول بيانات المستخدمين
          .select('id, email, user_role, full_name, tenant_company_id') // تحديد الأعمدة المطلوبة
          .neq('user_role', 'super_admin') // استثناء السوبر أدمن
          .neq('id', currentUserId) // استثناء المستخدم الحالي (المسؤول)
          .order('full_name', ascending: true);

      setState(() {
        _users = response as List<dynamic>;
        _loading = false;
      });
      debugPrint('تم جلب ${_users.length} مستخدم');
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في جلب المستخدمين: $e')),
        );
      }
      debugPrint('خطأ في جلب المستخدمين (Supabase): $e');
    }
  }

  // 🔄 Supabase: تعديل دور المستخدم (Update)
  Future<void> _editUserRole(Map<String, dynamic> user) async {
    final currentRole = user['user_role'] as String? ?? 'employee';
    String selectedRole = currentRole;
    final userId = user['id'] as String;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text('تعديل دور ${user['full_name']}'),
          content: DropdownButtonFormField<String>(
            value: selectedRole,
            items: const [
              DropdownMenuItem(value: 'admin', child: Text('مدير الشركة')),
              DropdownMenuItem(value: 'employee', child: Text('موظف عادي')),
            ],
            onChanged: (value) {
              selectedRole = value!;
            },
            decoration: const InputDecoration(labelText: 'الدور الجديد'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        // 🔄 Supabase: تحديث عمود الدور في جدول الـ profiles
        await supabase
            .from('profiles')
            .update({'user_role': selectedRole})
            .eq('id', userId);
            
        // ⚠️ ملاحظة: إذا كنت تستخدم الـ metadata في Supabase Auth، يجب استخدام وظيفة Admin
        // final authResponse = await supabase.auth.admin.updateUserById(userId, attributes: UserAttributes(data: {'role': selectedRole}));

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم تحديث دور ${user['full_name']} إلى $selectedRole بنجاح')),
        );
        _fetchUsers();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في تحديث الدور: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // 🔄 Supabase: حذف المستخدم (Auth Delete ثم Database Delete)
  Future<void> _deleteUser(String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: const Text('هل أنت متأكد من حذف هذا المستخدم نهائياً؟ لا يمكن التراجع عن هذا الإجراء.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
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
        // 1. حذف سجل المستخدم من جدول 'profiles' (قد تتم هذه الخطوة تلقائياً عبر RLS/Triggers)
        await supabase.from('profiles').delete().eq('id', userId);

        // 2. ⚠️ حذف المستخدم من Supabase Auth (يتطلب إذن Admin/Service Role، يجب أن يتم عبر Edge Function/Backend)
        // لا يمكن الحذف مباشرة من الكلاينت عادة. في حالتنا، سنكتفي بالحذف من الـ profiles ونفترض أن الـ trigger 
        // سيقوم بحذف المستخدم من Auth. إذا لم يكن لديك Trigger، ستفشل عملية الحذف من الـ Auth.
        // بما أننا لا نستطيع الوصول للـ Admin API، سنكتفي بالحذف من الجدول:

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف المستخدم بنجاح (سيتطلب حذف حساب Auth من الخلفية)')),
        );
        _fetchUsers();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في حذف المستخدم: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = supabase.auth.currentUser?.id;

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المستخدمين'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchUsers,
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _fetchUsers,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _users.isEmpty
                  ? const Center(child: Text('لا يوجد مستخدمون لعرضهم.'))
                  : ListView.builder(
                      itemCount: _users.length,
                      itemBuilder: (context, index) {
                        final user = _users[index] as Map<String, dynamic>;
                        // 🔄 استخدام المفاتيح الجديدة (snake_case)
                        final username = user['full_name'] ?? user['email'] ?? 'بدون اسم';
                        final role = user['user_role'] ?? 'غير محدد';
                        final userId = user['id'] as String;

                        return ListTile(
                          leading: Icon(
                            role == 'admin'
                                ? Icons.business_center
                                : role == 'employee'
                                    ? Icons.group
                                    : Icons.verified_user, // للسوبر أدمن (رغم استثنائه)
                          ),
                          title: Text(username),
                          subtitle: Text("الدور: $role"),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _editUserRole(user),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                // منع المستخدم الحالي من حذف نفسه
                                onPressed: userId == currentUserId
                                    ? null
                                    : () => _deleteUser(userId),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
