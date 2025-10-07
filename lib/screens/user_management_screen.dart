// lib/screens/user_management_screen.dart

import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  // _User هو اسم الكلاس الافتراضي للمستخدمين في Back4App
  List<ParseUser> _users = []; 
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _loading = true);

    // استعلام لجلب جميع المستخدمين في النظام
    final query = QueryBuilder<ParseUser>(ParseUser.forQuery());
    // يمكنك إضافة تصفية هنا إذا كنت لا تريد رؤية حساب السوبر أدمن، لكن سنبقيها شاملة حالياً

    final response = await query.query();

    if (response.success && response.results != null) {
      // التأكد من أن القائمة تحتوي على كائنات ParseUser
      setState(() {
        _users = response.results!.cast<ParseUser>();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في جلب المستخدمين: ${response.error?.message}')),
        );
      }
    }
  }

  // دالة وهمية للتعديل - يجب تطويرها لاحقاً
  void _editUserRole(ParseUser user) {
    // هنا يجب إضافة منطق تعديل حقل 'role' للمستخدم في قاعدة البيانات
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('التحكم بدور ${user.username} جاهز للتطبيق.')),
    );
  }

  Future<void> _deleteUser(String userId) async {
    final userToDelete = ParseUser.forQuery()..objectId = userId;
    // يمكن إضافة تأكيد قبل الحذف
    final response = await userToDelete.delete();
    if (response.success) {
      _fetchUsers(); // تحديث القائمة بعد الحذف
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في حذف المستخدم: ${response.error?.message}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("إدارة جميع المستخدمين")),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _fetchUsers,
                child: ListView.builder(
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    final username = user.username ?? "بدون اسم";
                    final role = user.get<String>('role') ?? "غير محدد";
                    
                    return ListTile(
                      leading: Icon(
                        role == 'admin' 
                          ? Icons.business_center 
                          : role == 'employee' 
                            ? Icons.group
                            : Icons.verified_user, // للسوبر أدمن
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
                            // منع السوبر أدمن من حذف نفسه
                            onPressed: user.objectId == (ParseUser.currentUser() as ParseUser?)?.objectId 
                                ? null 
                                : () => _deleteUser(user.objectId!),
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