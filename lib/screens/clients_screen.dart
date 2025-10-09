// lib/screens/clients_screen.dart
import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  List<ParseObject> _allClients = [];
  List<ParseObject> _filteredClients = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filterStatus = 'all'; // all, active, expired, trial
  
  final _searchController = TextEditingController();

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

  Future<void> _loadClients() async {
    setState(() => _isLoading = true);
    
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..includeObject(['companyAdmin'])
        ..orderByDescending('createdAt');
      
      final response = await query.query();
      
      if (response.success && response.results != null) {
        _allClients = response.results as List<ParseObject>;
        _applyFilters();
      }
    } catch (e) {
      _showError('خطأ في تحميل البيانات: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredClients = _allClients.where((client) {
        // فلترة حسب البحث
        final name = client.get<String>('tenantName')?.toLowerCase() ?? '';
        final matchesSearch = name.contains(_searchQuery.toLowerCase());
        
        // فلترة حسب الحالة
        final isActive = client.get<bool>('isActive') ?? false;
        final plan = client.get<String>('subscriptionPlan') ?? '';
        final expiryDate = client.get<DateTime>('subscriptionExpiresAt');
        
        bool matchesStatus = true;
        if (_filterStatus == 'active') {
          matchesStatus = isActive && (expiryDate?.isAfter(DateTime.now()) ?? false);
        } else if (_filterStatus == 'expired') {
          // يمكن أن يكون منتهيًا لأنه غير نشط (isActive: false) أو انتهى تاريخ اشتراكه
          matchesStatus = !isActive || (expiryDate?.isBefore(DateTime.now()) ?? false);
        } else if (_filterStatus == 'trial') {
          matchesStatus = plan == 'Trial';
        }
        
        return matchesSearch && matchesStatus;
      }).toList();
    });
  }

  Future<void> _addClientDialog() async {
    final companyController = TextEditingController();
    final emailController = TextEditingController();
    final usernameController = TextEditingController();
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
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم (Admin)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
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
                    usernameController.text.isEmpty ||
                    emailController.text.isEmpty ||
                    passwordController.text.isEmpty) {
                  _showError('جميع الحقول مطلوبة');
                  return;
                }

                // استدعاء Cloud Function
                try {
                  final response = await ParseCloudFunction('signupCompanyAdmin').execute(
                    parameters: {
                      'username': usernameController.text,
                      'password': passwordController.text,
                      'email': emailController.text,
                      'companyName': companyController.text,
                      // تمرير الخطة
                      'subscriptionPlan': selectedPlan, 
                    },
                  );

                  if (response.success) {
                    Navigator.pop(context, true);
                  } else {
                    throw Exception(response.error?.message ?? 'فشل الإضافة');
                  }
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

  Future<void> _upgradeClientPlan(ParseObject client) async {
    String? newPlan = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text('ترقية خطة: ${client.get<String>('tenantName')}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('أساسي'),
                subtitle: const Text('10 مستخدمين - 30 يوم'),
                onTap: () => Navigator.pop(context, 'Basic'),
              ),
              ListTile(
                title: const Text('احترافي'),
                subtitle: const Text('50 مستخدم - 30 يوم'),
                onTap: () => Navigator.pop(context, 'Pro'),
              ),
              ListTile(
                title: const Text('مؤسسي'),
                subtitle: const Text('غير محدود - 30 يوم'),
                onTap: () => Navigator.pop(context, 'Enterprise'),
              ),
            ],
          ),
        ),
      ),
    );

    if (newPlan != null) {
      try {
        final response = await ParseCloudFunction('upgradePlan').execute(
          parameters: {
            'tenantCompanyId': client.objectId,
            'newPlan': newPlan,
          },
        );

        if (response.success) {
          _showSuccess('تمت الترقية بنجاح');
          _loadClients();
        } else {
          throw Exception(response.error?.message);
        }
      } catch (e) {
        _showError('خطأ في الترقية: $e');
      }
    }
  }

  Future<void> _toggleClientStatus(ParseObject client) async {
    final isActive = client.get<bool>('isActive') ?? false;
    // جلب الخطة الحالية لمعرفة ما إذا كانت تجريبية
    final plan = client.get<String>('subscriptionPlan') ?? 'Trial'; 
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text(isActive ? 'إيقاف العميل' : 'تفعيل العميل'),
          content: Text(
            isActive 
              ? 'هل تريد إيقاف حساب ${client.get<String>('tenantName')}؟'
              : 'هل تريد تفعيل حساب ${client.get<String>('tenantName')}؟'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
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
        client.set('isActive', !isActive);

        // منطق تحديد تاريخ انتهاء جديد لمدة 14 يومًا إذا كان سيتم التفعيل والخطة تجريبية
        if (!isActive && plan == 'Trial') {
          // حساب تاريخ الانتهاء بعد 14 يومًا من الآن
          final newExpiryDate = DateTime.now().add(const Duration(days: 14));
          client.set('subscriptionExpiresAt', newExpiryDate);
        }
        
        await client.save();
        _showSuccess(isActive ? 'تم إيقاف العميل' : 'تم تفعيل العميل');
        _loadClients();
      } catch (e) {
        _showError('خطأ: $e');
      }
    }
  }

  void _showClientDetails(ParseObject client) {
    final expiryDate = client.get<DateTime>('subscriptionExpiresAt');
    final daysLeft = expiryDate?.difference(DateTime.now()).inDays ?? 0;
    
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text(client.get<String>('tenantName') ?? ''),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('الخطة', client.get<String>('subscriptionPlan') ?? 'N/A'),
                _detailRow('الحالة', client.get<bool>('isActive') == true ? 'نشط' : 'موقوف'),
                _detailRow('تاريخ الانتهاء', expiryDate != null 
                  ? DateFormat('yyyy-MM-dd').format(expiryDate) 
                  : 'غير محدد'),
                _detailRow('الأيام المتبقية', '$daysLeft يوم'),
                _detailRow('تاريخ الإنشاء', DateFormat('yyyy-MM-dd').format(
                  client.get<DateTime>('createdAt') ?? DateTime.now()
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
                      icon: Icon(client.get<bool>('isActive') == true 
                        ? Icons.block 
                        : Icons.check_circle),
                      label: Text(client.get<bool>('isActive') == true ? 'إيقاف' : 'تفعيل'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: client.get<bool>('isActive') == true 
                          ? Colors.red 
                          : Colors.green,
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
                          final isActive = client.get<bool>('isActive') ?? false;
                          final plan = client.get<String>('subscriptionPlan') ?? 'N/A';
                          final expiryDate = client.get<DateTime>('subscriptionExpiresAt');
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
                                client.get<String>('tenantName') ?? 'بدون اسم',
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
