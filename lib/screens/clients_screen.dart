// lib/screens/clients_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 🔑 استخدام Supabase
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

// 🔑 افتراض: الجداول المستخدمة هي 'tenant_companies'
// وعمود الربط بين المستخدمين والشركات هو 'company_admin_id'
// وعمود الخطة هو 'subscription_plan' وعمود النشاط هو 'is_active'

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  // 🔑 استخدام Map لتمثيل البيانات المسترجعة من Supabase بدلاً من ParseObject
  List<Map<String, dynamic>> _allClients = [];
  List<Map<String, dynamic>> _filteredClients = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filterStatus = 'all'; // all, active, expired, trial
    
  final _searchController = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client; // 🔑 كائن Supabase

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 🔑 جلب قائمة العملاء من جدول 'tenant_companies' في Supabase
  Future<void> _loadClients() async {
    setState(() => _isLoading = true);
    
    try {
      // 🔑 استعلام Supabase: جلب جميع بيانات الشركات (الجداول المضمنة غير مدعومة مباشرة)
      // يتم اختيار الأعمدة المطلوبة. نفترض أن "company_admin" هو علاقة
      final response = await _supabase
          .from('tenant_companies')
          .select('*, company_admin:company_admin_id(email)') // جلب بيانات المدير (الإيميل كمثال)
          .order('created_at', ascending: false)
          .limit(100); // تحديد حد معقول

      if (response.isEmpty && response is List<Map<String, dynamic>>) {
        _allClients = response;
      } else if (response.isNotEmpty) {
        _allClients = response as List<Map<String, dynamic>>;
      } else {
        throw Exception('فشل جلب بيانات العملاء: استجابة غير متوقعة.');
      }
      
      _applyFilters();
    } on PostgrestException catch (e) {
      _showError('خطأ في تحميل البيانات: ${e.message}');
    } catch (e) {
      _showError('خطأ غير متوقع: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredClients = _allClients.where((client) {
        // 🔑 تم تغيير مفاتيح البيانات لتعكس أسماء الأعمدة في Supabase (مثلاً: snake_case)
        final name = client['tenant_name']?.toLowerCase() ?? '';
        final matchesSearch = name.contains(_searchQuery.toLowerCase());
        
        // فلترة حسب الحالة
        final isActive = client['is_active'] as bool? ?? false;
        final plan = client['subscription_plan'] as String? ?? '';
        // 🔑 التعامل مع التاريخ كـ String (ISO 8601) ثم تحويله إلى DateTime
        final expiryDateStr = client['subscription_expires_at'] as String?;
        final expiryDate = expiryDateStr != null ? DateTime.parse(expiryDateStr) : null;
        
        bool matchesStatus = true;
        
        // منطق الفلترة
        if (_filterStatus == 'active') {
          matchesStatus = isActive && (expiryDate?.isAfter(DateTime.now()) ?? false);
        } else if (_filterStatus == 'expired') {
          matchesStatus = !isActive || (expiryDate?.isBefore(DateTime.now()) ?? false);
        } else if (_filterStatus == 'trial') {
          matchesStatus = plan == 'Trial';
        }
        
        return matchesSearch && matchesStatus;
      }).toList();
    });
  }

  /// 🔑 استدعاء دالة Edge Function أو Stored Procedure لإضافة عميل (Sign-up + Create Tenant)
  Future<void> _addClientDialog() async {
    // ... (جزء الـ UI لـ AlertDialog يبقى كما هو تقريباً)
    final companyController = TextEditingController();
    final emailController = TextEditingController();
    final usernameController = TextEditingController(); // قد لا نحتاجه إذا كنا نستخدم الإيميل كـ username
    final passwordController = TextEditingController();
    String selectedPlan = 'Trial';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة عميل جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: companyController,
                  decoration: const InputDecoration(
                    labelText: 'اسم الشركة',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                ),
                const SizedBox(height: 12),
                // 🔑 في Supabase، نستخدم الإيميل مباشرة للتسجيل
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني (Admin)', // الإيميل كـ اسم مستخدم
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 12),
                StatefulBuilder(
                  builder: (context, setStateDialog) => DropdownButtonFormField<String>(
                    value: selectedPlan,
                    decoration: const InputDecoration(
                      labelText: 'الخطة',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Trial', child: Text('تجريبي (14 يوم)')),
                      DropdownMenuItem(value: 'Basic', child: Text('أساسي')),
                      DropdownMenuItem(value: 'Pro', child: Text('احترافي')),
                      DropdownMenuItem(value: 'Enterprise', child: Text('مؤسسي')),
                    ],
                    onChanged: (value) => setStateDialog(() => selectedPlan = value!),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (companyController.text.isEmpty ||
                    emailController.text.isEmpty ||
                    passwordController.text.isEmpty) {
                  _showError('البريد الإلكتروني، كلمة المرور، واسم الشركة مطلوبة');
                  return;
                }

                // 🔑 استدعاء Edge Function أو Stored Procedure (نفترض وجود دالة باسم 'signup_new_tenant')
                try {
                  // نستخدم rpc (Remote Procedure Call) لاستدعاء Stored Procedure في Postgres
                  final response = await _supabase.rpc('signup_new_tenant', params: {
                    'email_in': emailController.text,
                    'password_in': passwordController.text,
                    'company_name_in': companyController.text,
                    'plan_in': selectedPlan, 
                  });

                  // 🔑 في Supabase، إذا لم يكن هناك خطأ Postgrest يكون الاستدعاء ناجحاً
                  if (response != null && response is Map<String, dynamic> && response.containsKey('error')) {
                     throw Exception(response['error'] as String? ?? 'فشل الإضافة');
                  }
                  
                  Navigator.pop(context, true);
                } on PostgrestException catch (e) {
                  _showError('خطأ في التسجيل: ${e.message}');
                } catch (e) {
                  _showError('خطأ: $e');
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      _showSuccess('تمت إضافة العميل بنجاح');
      _loadClients();
    }
  }

  /// 🔑 ترقية خطة العميل باستخدام تحديث مباشر أو استدعاء دالة (نستخدم تحديث)
  Future<void> _upgradeClientPlan(Map<String, dynamic> client) async {
    String? newPlan = await showDialog<String>(
      // ... (جزء الـ UI لاختيار الخطة يبقى كما هو تقريباً)
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text('ترقية خطة: ${client['tenant_name']}'),
          content: Column(
             mainAxisSize: MainAxisSize.min,
             children: const [
               ListTile(title: Text('أساسي'), subtitle: Text('10 مستخدمين - 30 يوم'), onTap: null),
               ListTile(title: Text('احترافي'), subtitle: Text('50 مستخدم - 30 يوم'), onTap: null),
               ListTile(title: Text('مؤسسي'), subtitle: Text('غير محدود - 30 يوم'), onTap: null),
             ],
           ),
           actions: [
             TextButton(onPressed: () => Navigator.pop(context, 'Basic'), child: const Text('أساسي')),
             TextButton(onPressed: () => Navigator.pop(context, 'Pro'), child: const Text('احترافي')),
             TextButton(onPressed: () => Navigator.pop(context, 'Enterprise'), child: const Text('مؤسسي')),
           ],
        ),
      ),
    );

    if (newPlan != null) {
      try {
        final newExpiryDate = DateTime.now().add(const Duration(days: 30)).toIso8601String(); // 🔑 30 يومًا افتراضياً
        
        await _supabase
          .from('tenant_companies')
          .update({
            'subscription_plan': newPlan,
            'subscription_expires_at': newExpiryDate,
            'is_active': true, // تفعيل عند الترقية
          })
          .eq('id', client['id'])
          .execute();

        _showSuccess('تمت الترقية بنجاح');
        _loadClients();
      } on PostgrestException catch (e) {
        _showError('خطأ في الترقية: ${e.message}');
      } catch (e) {
        _showError('خطأ غير متوقع: $e');
      }
    }
  }

  /// 🔑 تحديث حالة العميل (تفعيل/إيقاف)
  Future<void> _toggleClientStatus(Map<String, dynamic> client) async {
    final isActive = client['is_active'] as bool? ?? false;
    final plan = client['subscription_plan'] as String? ?? 'Trial'; 
    
    final confirm = await showDialog<bool>(
      // ... (جزء الـ UI للتأكيد يبقى كما هو)
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text(isActive ? 'إيقاف العميل' : 'تفعيل العميل'),
          content: Text(
            isActive  ? 'هل تريد إيقاف حساب ${client['tenant_name']}؟'
                      : 'هل تريد تفعيل حساب ${client['tenant_name']}؟'
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: isActive ? Colors.red : Colors.green,
              ),
              child: Text(isActive ? 'إيقاف' : 'تفعيل'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        final newIsActive = !isActive;
        DateTime? newExpiryDate;
        String? newExpiryDateStr;

        // إذا كان سيتم التفعيل والخطة تجريبية، نحدد تاريخ انتهاء جديد لمدة 14 يومًا
        if (newIsActive && plan == 'Trial') {
          newExpiryDate = DateTime.now().add(const Duration(days: 14));
          newExpiryDateStr = newExpiryDate.toIso8601String();
        }

        // 🔑 تحديث البيانات في Supabase
        await _supabase
          .from('tenant_companies')
          .update({
            'is_active': newIsActive,
            // نحدث التاريخ فقط إذا كان هناك تاريخ جديد محدد (في حالة التفعيل التجريبي)
            if (newExpiryDateStr != null) 
              'subscription_expires_at': newExpiryDateStr, 
          })
          .eq('id', client['id'])
          .execute();

        _showSuccess(isActive ? 'تم إيقاف العميل' : 'تم تفعيل العميل');
        _loadClients();
      } on PostgrestException catch (e) {
        _showError('خطأ في الحالة: ${e.message}');
      } catch (e) {
        _showError('خطأ غير متوقع: $e');
      }
    }
  }

  /// 🔑 عرض التفاصيل
  void _showClientDetails(Map<String, dynamic> client) {
    // 🔑 تحويل التاريخ من String إلى DateTime للعرض
    final expiryDateStr = client['subscription_expires_at'] as String?;
    final expiryDate = expiryDateStr != null ? DateTime.parse(expiryDateStr) : null;
    final createdAtStr = client['created_at'] as String?;
    final createdAt = createdAtStr != null ? DateTime.parse(createdAtStr) : null;

    final daysLeft = expiryDate?.difference(DateTime.now()).inDays ?? 0;
    
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text(client['tenant_name'] ?? ''),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('الخطة', client['subscription_plan'] ?? 'N/A'),
                _detailRow('الحالة', client['is_active'] == true ? 'نشط' : 'موقوف'),
                _detailRow('تاريخ الانتهاء', expiryDate != null 
                  ? DateFormat('yyyy-MM-dd').format(expiryDate) 
                  : 'غير محدد'),
                _detailRow('الأيام المتبقية', '$daysLeft يوم'),
                _detailRow('تاريخ الإنشاء', DateFormat('yyyy-MM-dd').format(
                  createdAt ?? DateTime.now()
                )),
                const Divider(),
                const Text('الإجراءات:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _upgradeClientPlan(client);
                      },
                      icon: const Icon(Icons.upgrade),
                      label: const Text('ترقية'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _toggleClientStatus(client);
                      },
                      icon: Icon(client['is_active'] == true ? Icons.block : Icons.check_circle),
                      label: Text(client['is_active'] == true ? 'إيقاف' : 'تفعيل'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: client['is_active'] == true ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  // ... (دوال _showError و _showSuccess تبقى كما هي)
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

  // ... (جزء build يبقى كما هو تقريباً مع تحديث الوصول للبيانات)
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة العملاء'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadClients,
            ),
          ],
        ),
        body: Column(
          children: [
            // شريط البحث والفلترة
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'البحث عن عميل...',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                              _applyFilters();
                            },
                          )
                        : null,
                    ),
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                      _applyFilters();
                    },
                  ),
                  const SizedBox(height: 8),
                  // أزرار الفلترة
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('الكل', 'all'),
                        _filterChip('نشط', 'active'),
                        _filterChip('منتهي', 'expired'),
                        _filterChip('تجريبي', 'trial'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // قائمة العملاء
            Expanded(
              child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredClients.isEmpty
                  ? const Center(child: Text('لا توجد نتائج'))
                  : RefreshIndicator(
                      onRefresh: _loadClients,
                      child: ListView.builder(
                        itemCount: _filteredClients.length,
                        itemBuilder: (context, index) {
                          final client = _filteredClients[index];
                          // 🔑 تحديث الوصول للبيانات
                          final isActive = client['is_active'] as bool? ?? false;
                          final plan = client['subscription_plan'] as String? ?? 'N/A';
                          final expiryDateStr = client['subscription_expires_at'] as String?;
                          final expiryDate = expiryDateStr != null ? DateTime.parse(expiryDateStr) : null;
                          final daysLeft = expiryDate?.difference(DateTime.now()).inDays ?? 0;
                          
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isActive ? Colors.green : Colors.red,
                                child: Icon(
                                  isActive ? Icons.business : Icons.business_outlined,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                client['tenant_name'] ?? 'بدون اسم', // 🔑 الوصول بالـ Key الجديد
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('الخطة: $plan'),
                                  if (expiryDate != null)
                                    Text(
                                      daysLeft > 0 
                                        ? 'متبقي: $daysLeft يوم'
                                        : 'منتهي منذ ${-daysLeft} يوم',
                                      style: TextStyle(
                                        color: daysLeft > 0 ? Colors.orange : Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.more_vert),
                                onPressed: () => _showClientDetails(client),
                              ),
                              onTap: () => _showClientDetails(client),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addClientDialog,
          icon: const Icon(Icons.add),
          label: const Text('إضافة عميل'),
        ),
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filterStatus == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _filterStatus = value);
          _applyFilters();
        },
      ),
    );
  }
}
