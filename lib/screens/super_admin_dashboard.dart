import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
<<<<<<< HEAD
import 'package:fl_chart/fl_chart.dart';
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
import 'dart:ui' as ui;
import 'dart:math';

import 'login_screen.dart';
import 'clients_screen.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

<<<<<<< HEAD
class _SuperAdminDashboardState extends State<SuperAdminDashboard> with SingleTickerProviderStateMixin {
  Map<String, dynamic> _dashboardStats = {}; // تغيير إلى dynamic بدلاً من int
  bool _isLoading = true;
  Map<String, dynamic> _appSettings = {};
  late TabController _tabController;
  
  List<ParseObject> _pendingRequests = [];
  List<ParseObject> _supportMessages = [];
  List<ParseObject> _recentActivities = [];
  List<ParseObject> _allCodes = [];
  List<ParseObject> _companies = [];
  List<ParseObject> _purchaseRequests = [];
  List<ParseObject> _employees = []; // إضافة قائمة للموظفين
  
  final TextEditingController _appNameController = TextEditingController();
  final TextEditingController _supportEmailController = TextEditingController();
  final TextEditingController _supportPhoneController = TextEditingController();
=======
class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  Map<String, int> _dashboardStats = {};
  bool _isLoading = true;
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8

  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'nameAr': 'المبتدئ',
      'price': 99.0,
<<<<<<< HEAD
      'duration': 30,
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'color': Colors.blue,
    },
<<<<<<< HEAD
    'premium': {
      'nameAr': 'الممتاز',
      'price': 199.0,
      'duration': 365,
      'maxUsers': 50,
      'maxSubscribers': 5000,
      'maxProducts': 5000,
      'storage': 'Unlimited',
      'color': Colors.purple,
    },
    'enterprise': {
      'nameAr': 'المؤسسة',
      'price': 399.0,
      'duration': 365,
      'maxUsers': 100,
      'maxSubscribers': 10000,
      'maxProducts': 10000,
      'storage': 'Unlimited',
=======
    'professional': {
      'nameAr': 'الاحترافي',
      'price': 249.0,
      'maxUsers': 10,
      'maxSubscribers': 200,
      'maxProducts': 500,
      'storage': '10GB',
      'color': Colors.purple,
    },
    'enterprise': {
      'nameAr': 'المؤسسات',
      'price': 599.0,
      'maxUsers': -1,
      'maxSubscribers': -1,
      'maxProducts': -1,
      'storage': '100GB',
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      'color': Colors.amber,
    },
  };

  @override
  void initState() {
    super.initState();
<<<<<<< HEAD
    _tabController = TabController(length: 7, vsync: this);
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadDashboardStats(),
      _loadAppSettings(),
      _loadPendingRequests(),
      _loadSupportMessages(),
      _loadRecentActivities(),
      _loadAllCodes(),
      _loadCompanies(),
      _loadPurchaseRequests(),
      _loadEmployees(), // تحميل الموظفين
    ]);
    setState(() => _isLoading = false);
  }

  // ✅ إصلاح خطأ تحميل الموظفين
  Future<void> _loadEmployees() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('_User'))
        ..whereEqualTo('role', 'employee')
        ..includeObject(['tenantCompany']);

      final response = await query.query();
      if (response.success) {
        if (response.results != null) {
          setState(() {
            _employees = response.results! as List<ParseObject>;
          });
        } else {
          debugPrint('✅ لا توجد نتائج للموظفين - هذه حالة طبيعية إذا لم يتم إضافة موظفين بعد');
          setState(() {
            _employees = [];
          });
        }
      } else {
        debugPrint('❌ فشل في تحميل الموظفين: ${response.error}');
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الموظفين: $e');
      setState(() {
        _employees = [];
      });
    }
  }

  Future<void> _loadDashboardStats() async {
=======
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    setState(() => _isLoading = true);

>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    try {
      final clientsQuery = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))..count();
      final clientsResponse = await clientsQuery.query();

      final activeClientsQuery = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..whereEqualTo('isActive', true)
        ..count();
      final activeClientsResponse = await activeClientsQuery.query();

      final codesQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))..count();
      final codesResponse = await codesQuery.query();

      final usedCodesQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('isUsed', true)
        ..count();
      final usedCodesResponse = await usedCodesQuery.query();

<<<<<<< HEAD
      final expiringSoonQuery = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..whereLessThan('subscriptionExpiresAt', DateTime.now().add(const Duration(days: 7)))
        ..whereGreaterThan('subscriptionExpiresAt', DateTime.now());
      final expiringSoonResponse = await expiringSoonQuery.query();

      final pendingPurchasesQuery = QueryBuilder<ParseObject>(ParseObject('PurchaseRequests'))
        ..whereEqualTo('status', 'pending')
        ..count();
      final pendingPurchasesResponse = await pendingPurchasesQuery.query();

      // ✅ إصلاح خطأ ال revenue - تحويل إلى int
      final totalRevenue = _calculateTotalRevenue().toInt();

      setState(() {
        _dashboardStats = {
          'totalClients': clientsResponse.count ?? 0,
          'activeClients': activeClientsResponse.count ?? 0,
          'totalCodes': codesResponse.count ?? 0,
          'usedCodes': usedCodesResponse.count ?? 0,
          'availableCodes': (codesResponse.count ?? 0) - (usedCodesResponse.count ?? 0),
          'expiringSoon': expiringSoonResponse.count ?? 0,
          'pendingPurchases': pendingPurchasesResponse.count ?? 0,
          'revenue': totalRevenue, // ✅ الآن int وليس double
          'totalEmployees': _employees.length,
        };
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الإحصائيات: $e');
    }
  }

  double _calculateTotalRevenue() {
    double revenue = 0;
    for (final code in _allCodes.where((code) => code.get<bool>('isUsed') == true)) {
      final plan = code.get<String>('plan') ?? 'starter';
      revenue += plans[plan]?['price'] ?? 0;
    }
    return revenue;
  }

  Future<void> _loadAllCodes() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..orderByDescending('createdAt')
        ..includeObject(['usedBy', 'tenantCompany']);
      
      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _allCodes = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الأكواد: $e');
    }
  }

  Future<void> _loadCompanies() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..orderByDescending('createdAt')
        ..includeObject(['activationCodeObject', 'companyAdmin']);
      
      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _companies = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الشركات: $e');
    }
  }

  Future<void> _loadPurchaseRequests() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('PurchaseRequests'))
        ..orderByDescending('createdAt');

      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _purchaseRequests = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل طلبات الشراء: $e');
    }
  }

  Future<void> _loadPendingRequests() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('CodeRequests'))
        ..whereEqualTo('status', 'pending')
        ..orderByDescending('createdAt')
        ..includeObject(['user', 'tenant']);
      
      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _pendingRequests = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الطلبات: $e');
    }
  }

  Future<void> _loadSupportMessages() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('SupportMessages'))
        ..orderByDescending('createdAt')
        ..includeObject(['user', 'tenant'])
        ..setLimit(50);
      
      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _supportMessages = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل رسائل الدعم: $e');
    }
  }

  Future<void> _loadRecentActivities() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('SystemLogs'))
        ..orderByDescending('createdAt')
        ..setLimit(20);
      
      final response = await query.query();
      if (response.success && response.results != null) {
        setState(() {
          _recentActivities = response.results! as List<ParseObject>;
        });
      }
    } catch (e) {
      debugPrint('❌ خطأ في تحميل النشاطات: $e');
    }
  }

  Future<void> _loadAppSettings() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('AppSettings'))
        ..whereEqualTo('key', 'general_settings');
      final response = await query.query();

      if (response.success && response.results != null && response.results!.isNotEmpty) {
        final settings = response.results!.first;
        setState(() {
          _appSettings = settings.get<Map<String, dynamic>>('value') ?? {};
        });
        
        _appNameController.text = _appSettings['appName'] ?? 'تطبيقي';
        _supportEmailController.text = _appSettings['supportEmail'] ?? '';
        _supportPhoneController.text = _appSettings['supportPhone'] ?? '';
      }
    } catch (e) {
      debugPrint('خطأ في تحميل الإعدادات: $e');
    }
  }

  // ✅ دوال إدارة الأكواد مع رسائل مخصصة
  Future<void> _toggleCodeStatus(ParseObject code) async {
    try {
      final bool isActive = code.get<bool>('isActive') ?? true;
      code.set('isActive', !isActive);
      
      // إضافة رسالة توقف مع سبب
      if (!isActive) {
        code.set('activationMessage', 'تم تفعيل الكود بنجاح');
        code.set('deactivationMessage', null);
        code.set('deactivationReason', null);
      } else {
        code.set('deactivationMessage', 'تم إيقاف الحساب مؤقتاً لحين تسديد المبالغ المستحقة. يرجى التواصل مع الدعم.');
        code.set('deactivationReason', 'مستحقات مالية');
        code.set('deactivatedAt', DateTime.now());
      }
      
      await code.save();
      
      _showSuccessSnackbar(isActive ? 'تم إيقاف الكود بنجاح' : 'تم تفعيل الكود بنجاح');
      _loadAllCodes();
    } catch (e) {
      _showErrorSnackbar('خطأ في تغيير حالة الكود: $e');
    }
  }

  Future<void> _deleteCode(ParseObject code) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الكود'),
          content: Text('هل تريد حذف الكود ${code.get<String>('code')}؟ لا يمكن التراجع عن هذا الإجراء.'),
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

    if (confirm == true) {
      try {
        await code.delete();
        _showSuccessSnackbar('تم حذف الكود بنجاح');
        _loadAllCodes();
        _loadDashboardStats();
      } catch (e) {
        _showErrorSnackbar('خطأ في حذف الكود: $e');
      }
    }
=======
      setState(() {
        _dashboardStats = {
          'totalClients': clientsResponse.count,
          'activeClients': activeClientsResponse.count,
          'totalCodes': codesResponse.count,
          'usedCodes': usedCodesResponse.count,
          'availableCodes': codesResponse.count - usedCodesResponse.count,
        };
      });
    } catch (e) {
      debugPrint('خطأ: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(16, (index) => chars[random.nextInt(chars.length)])
        .join()
        .replaceAllMapped(RegExp(r'.{4}'), (match) => '${match.group(0)}-')
        .substring(0, 19);
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  }

  Future<void> _generateActivationCodes() async {
    final countController = TextEditingController(text: '1');
<<<<<<< HEAD
    final customerNameController = TextEditingController();
    final companyNameController = TextEditingController();
    String selectedPlan = 'starter';
    int validityDays = 30;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => _GenerateCodesDialog(
        countController: countController,
        customerNameController: customerNameController,
        companyNameController: companyNameController,
        selectedPlan: selectedPlan,
        validityDays: validityDays,
        plans: plans,
        onPlanChanged: (value) => selectedPlan = value!,
        onValidityChanged: (value) => validityDays = value!,
=======
    String selectedPlan = 'starter';
    int validityDays = 365;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setStateDialog) {
            final plan = plans[selectedPlan]!;

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.vpn_key, color: Colors.indigo),
                  const SizedBox(width: 8),
                  const Text('توليد أكواد تفعيل'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: countController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'عدد الأكواد',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.numbers),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedPlan,
                      decoration: const InputDecoration(
                        labelText: 'نوع الخطة',
                        border: OutlineInputBorder(),
                      ),
                      items: plans.entries
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.key,
                              child: Row(
                                children: [
                                  Icon(Icons.star, color: e.value['color'], size: 20),
                                  const SizedBox(width: 8),
                                  Text('${e.value['nameAr']} (\$${e.value['price']})'),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setStateDialog(() => selectedPlan = value!),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: validityDays,
                      decoration: const InputDecoration(
                        labelText: 'صلاحية الكود',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('شهر واحد')),
                        DropdownMenuItem(value: 90, child: Text('3 أشهر')),
                        DropdownMenuItem(value: 180, child: Text('6 أشهر')),
                        DropdownMenuItem(value: 365, child: Text('سنة كاملة')),
                        DropdownMenuItem(value: -1, child: Text('غير محدود')),
                      ],
                      onChanged: (value) => setStateDialog(() => validityDays = value!),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: plan['color'].withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: plan['color']),
                      ),
                      child: Column(
                        children: [
                          Text(
                            plan['nameAr'],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: plan['color'],
                            ),
                          ),
                          const Divider(),
                          _infoRow('السعر', '\$${plan['price']}/شهر'),
                          _infoRow('الموظفين', plan['maxUsers'] == -1 ? 'غير محدود' : '${plan['maxUsers']}'),
                          _infoRow('المشتركين', plan['maxSubscribers'] == -1 ? 'غير محدود' : '${plan['maxSubscribers']}'),
                          _infoRow('المنتجات', plan['maxProducts'] == -1 ? 'غير محدود' : '${plan['maxProducts']}'),
                          _infoRow('التخزين', plan['storage']),
                        ],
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
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.check),
                  label: const Text('توليد الأكواد'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        ),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      ),
    );

    if (result == true) {
      setState(() => _isLoading = true);
<<<<<<< HEAD
      try {
        final count = int.tryParse(countController.text) ?? 1;
        final customerName = customerNameController.text.trim();
        final companyName = companyNameController.text.trim();

        for (int i = 0; i < count; i++) {
          final code = ParseObject('ActivationCodes')
            ..set('code', _generateRandomCode())
            ..set('plan', selectedPlan)
            ..set('duration', validityDays)
            ..set('isUsed', false)
            ..set('isActive', true)
            ..set('expiresAt', DateTime.now().add(Duration(days: validityDays)))
            ..set('customerName', customerName.isNotEmpty ? customerName : null)
            ..set('companyName', companyName.isNotEmpty ? companyName : null)
            ..set('createdBy', (await ParseUser.currentUser())?.objectId);

          await code.save();
        }

        _showSuccessSnackbar('تم توليد $count كود بنجاح');
        _loadAllCodes();
        _loadDashboardStats();
      } catch (e) {
        _showErrorSnackbar('خطأ في توليد الأكواد: $e');
=======

      try {
        final count = int.tryParse(countController.text) ?? 1;
        final generatedCodes = <String>[];
        final codeObjects = <ParseObject>[];

        for (int i = 0; i < count; i++) {
          final codeString = _generateCode();
          generatedCodes.add(codeString);

          final code = ParseObject('ActivationCodes')
            ..set('code', codeString)
            ..set('plan', selectedPlan)
            ..set('isUsed', false)
            ..set('validityDays', validityDays)
            ..set('expiresAt', validityDays > 0 ? DateTime.now().add(Duration(days: validityDays)) : null);

          codeObjects.add(code);
        }

        // الكود المصحح البديل الذي يعمل مع جميع الإصدارات
        for (var codeObject in codeObjects) {
          await codeObject.save();
        }
         // يمكنك استبدال سطر الرد في الكود الأصلي بالآتي لإكمال التدفق:
         final response = ParseResponse()..success = true; // إنشاء رد ناجح وهمي للمتابعة

        if (mounted) {
          _showGeneratedCodes(generatedCodes, selectedPlan);
          _loadDashboardStats();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
          );
        }
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

<<<<<<< HEAD
  String _generateRandomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(12, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // ✅ تحديث حالة طلبات الشراء
  Future<void> _updatePurchaseRequestStatus(ParseObject request, String newStatus) async {
    try {
      request.set('status', newStatus);
      request.set('processedAt', DateTime.now());
      request.set('processedBy', (await ParseUser.currentUser())?.objectId);

      if (newStatus == 'completed') {
        await _generateCodeForPurchase(request);
      }

      await request.save();
      _showSuccessSnackbar('تم تحديث حالة الطلب إلى ${_getPurchaseStatusText(newStatus)}');
      _loadPurchaseRequests();
      _loadDashboardStats();
    } catch (e) {
      _showErrorSnackbar('خطأ في تحديث حالة الطلب: $e');
    }
  }

  Future<void> _generateCodeForPurchase(ParseObject purchaseRequest) async {
    try {
      final requestedPlan = purchaseRequest.get<String>('requestedPlan') ?? 'starter';
      final customerName = purchaseRequest.get<String>('customerName') ?? '';
      final companyName = purchaseRequest.get<String>('companyName') ?? '';
      
      final code = ParseObject('ActivationCodes')
        ..set('code', _generateRandomCode())
        ..set('plan', requestedPlan)
        ..set('duration', plans[requestedPlan]!['duration'])
        ..set('isUsed', false)
        ..set('isActive', true)
        ..set('expiresAt', DateTime.now().add(Duration(days: plans[requestedPlan]!['duration'])))
        ..set('customerName', customerName)
        ..set('companyName', companyName)
        ..set('purchaseRequest', purchaseRequest.toPointer())
        ..set('createdBy', (await ParseUser.currentUser())?.objectId);

      await code.save();
      
      purchaseRequest.set('generatedCode', code.get<String>('code'));
      await purchaseRequest.save();
      
      _showSuccessSnackbar('تم توليد كود تفعيل للعميل');
    } catch (e) {
      debugPrint('❌ خطأ في توليد الكود للطلب: $e');
    }
  }

  // ✅ دوال مساعدة
  String _getPurchaseStatusText(String status) {
    switch (status) {
      case 'pending': return 'معلق';
      case 'contacted': return 'تم التواصل';
      case 'completed': return 'مكتمل';
      case 'cancelled': return 'ملغي';
      default: return status;
    }
  }

  Color _getPurchaseStatusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'contacted': return Colors.blue;
      case 'completed': return Colors.green;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _getContactMethodText(String method) {
    switch (method) {
      case 'whatsapp': return 'واتساب';
      case 'telegram': return 'تلغرام';
      case 'email': return 'بريد إلكتروني';
      case 'phone': return 'مكالمة';
      default: return method;
    }
  }

  int _getDaysUntilExpiry(DateTime? expiryDate) {
    if (expiryDate == null) return 0;
    final now = DateTime.now();
    return expiryDate.difference(now).inDays;
  }

  String _getSubscriptionStatus(DateTime? expiryDate) {
    if (expiryDate == null) return 'غير محدد';
    final daysLeft = _getDaysUntilExpiry(expiryDate);
    
    if (daysLeft < 0) return 'منتهي';
    if (daysLeft <= 7) return 'قريب الانتهاء';
    if (daysLeft <= 30) return 'نشط';
    return 'ساري';
  }

  Color _getSubscriptionColor(DateTime? expiryDate) {
    final status = _getSubscriptionStatus(expiryDate);
    switch (status) {
      case 'منتهي': return Colors.red;
      case 'قريب الانتهاء': return Colors.orange;
      case 'نشط': return Colors.green;
      case 'ساري': return Colors.blue;
      default: return Colors.grey;
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'غير محدد';
    return '${date.day}/${date.month}/${date.year}';
  }

  // ✅ دوال الرسوم البيانية
  List<PieChartSectionData> _buildPieChartData() {
    final total = _dashboardStats['totalClients'] ?? 1;
    final active = _dashboardStats['activeClients'] ?? 0;
    final inactive = total - active;

    return [
      PieChartSectionData(
        color: Colors.green,
        value: active.toDouble(),
        title: '${((active / total) * 100).toStringAsFixed(1)}%',
        radius: 40,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: Colors.red,
        value: inactive.toDouble(),
        title: '${((inactive / total) * 100).toStringAsFixed(1)}%',
        radius: 40,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    ];
  }

  List<BarChartGroupData> _buildBarChartData() {
    final planCounts = {
      'starter': _allCodes.where((code) => code.get<String>('plan') == 'starter').length,
      'premium': _allCodes.where((code) => code.get<String>('plan') == 'premium').length,
      'enterprise': _allCodes.where((code) => code.get<String>('plan') == 'enterprise').length,
    };

    return [
      BarChartGroupData(
        x: 0,
        barRods: [
          BarChartRodData(
            toY: planCounts['starter']!.toDouble(),
            color: Colors.blue,
            width: 16,
          ),
        ],
        showingTooltipIndicators: [0],
      ),
      BarChartGroupData(
        x: 1,
        barRods: [
          BarChartRodData(
            toY: planCounts['premium']!.toDouble(),
            color: Colors.purple,
            width: 16,
          ),
        ],
        showingTooltipIndicators: [0],
      ),
      BarChartGroupData(
        x: 2,
        barRods: [
          BarChartRodData(
            toY: planCounts['enterprise']!.toDouble(),
            color: Colors.amber,
            width: 16,
          ),
        ],
        showingTooltipIndicators: [0],
      ),
    ];
  }

  // ✅ إضافة رسم بياني للأسهم (الاتجاهات)
  Widget _buildLineChart() {
    // بيانات نموذجية للرسم البياني الخطي
    final spots = [
      FlSpot(0, 5),
      FlSpot(1, 8),
      FlSpot(2, 12),
      FlSpot(3, 6),
      FlSpot(4, 15),
      FlSpot(5, 18),
      FlSpot(6, 20),
    ];

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: 6,
        minY: 0,
        maxY: 25,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            isStrokeCapRound: true,
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }

  // ✅ واجهة المستخدم
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة تحكم السوبر أدمن'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadAllData,
              tooltip: 'تحديث',
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _logout(context),
              tooltip: 'تسجيل الخروج',
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'الرئيسية'),
              Tab(icon: Icon(Icons.vpn_key), text: 'الأكواد'),
              Tab(icon: Icon(Icons.business), text: 'الشركات'),
              Tab(icon: Icon(Icons.shopping_cart), text: 'طلبات الشراء'),
              Tab(icon: Icon(Icons.support), text: 'الدعم'),
              Tab(icon: Icon(Icons.analytics), text: 'التقارير'),
              Tab(icon: Icon(Icons.settings), text: 'الإعدادات'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildDashboardTab(),
                  _buildCodesManagementTab(),
                  _buildCompaniesTab(),
                  _buildPurchaseRequestsTab(),
                  _buildSupportTab(),
                  _buildAnalyticsTab(),
                  _buildSettingsTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildDashboardTab() {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // الإحصائيات السريعة - تصميم مضغوط
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.7,
              children: [
                _buildCompactStatCard('العملاء', '${_dashboardStats['totalClients']}', Icons.people, Colors.blue),
                _buildCompactStatCard('النشطين', '${_dashboardStats['activeClients']}', Icons.check_circle, Colors.green),
                _buildCompactStatCard('الأكواد', '${_dashboardStats['totalCodes']}', Icons.vpn_key, Colors.purple),
                _buildCompactStatCard('المستخدمة', '${_dashboardStats['usedCodes']}', Icons.verified, Colors.orange),
                _buildCompactStatCard('المتاحة', '${_dashboardStats['availableCodes']}', Icons.lock_open, Colors.teal),
                _buildCompactStatCard('تنتهي قريباً', '${_dashboardStats['expiringSoon']}', Icons.warning, Colors.red),
                _buildCompactStatCard('طلبات الشراء', '${_dashboardStats['pendingPurchases']}', Icons.shopping_cart, Colors.amber),
                _buildCompactStatCard('الإيرادات', '\$${_dashboardStats['revenue']}', Icons.attach_money, Colors.green),
                _buildCompactStatCard('الموظفين', '${_dashboardStats['totalEmployees']}', Icons.people_alt, Colors.indigo),
              ],
            ),

            const SizedBox(height: 20),

            // الرسوم البيانية - تصميم جديد
            Row(
              children: [
                Expanded(
                  child: _buildChartCard(
                    'توزيع العملاء',
                    PieChart(
                      PieChartData(
                        sections: _buildPieChartData(),
                        centerSpaceRadius: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildChartCard(
                    'الاتجاهات',
                    SizedBox(
                      height: 200,
                      child: _buildLineChart(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // رسم بياني أخر
            _buildChartCard(
              'الخطط الأكثر استخداماً',
              BarChart(
                BarChartData(
                  barGroups: _buildBarChartData(),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final plans = ['Starter', 'Premium', 'Enterprise'];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(plans[value.toInt()], style: const TextStyle(fontSize: 10)),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // النشاط الأخير
            _buildActivityCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: chart),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityCard() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('آخر النشاطات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _recentActivities.isEmpty
                ? const Center(child: Text('لا توجد نشاطات حديثة', style: TextStyle(color: Colors.grey)))
                : Column(
                    children: _recentActivities.take(5).map((activity) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.history, size: 16),
                      title: Text(activity.get<String>('action') ?? 'نشاط', style: const TextStyle(fontSize: 12)),
                      subtitle: Text(_formatDate(activity.get<DateTime>('createdAt')), style: const TextStyle(fontSize: 10)),
                    )).toList(),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCodesManagementTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _generateActivationCodes,
                  icon: const Icon(Icons.add),
                  label: const Text('توليد أكواد جديدة'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAllCodes,
            child: _allCodes.isEmpty
                ? const Center(child: Text('لا توجد أكواد'))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _allCodes.length,
                    itemBuilder: (context, index) {
                      final code = _allCodes[index];
                      return _buildCodeCard(code);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeCard(ParseObject code) {
    final isUsed = code.get<bool>('isUsed') ?? false;
    final isActive = code.get<bool>('isActive') ?? true;
    final customerName = code.get<String>('customerName');
    final companyName = code.get<String>('companyName');
    final deactivationMessage = code.get<String>('deactivationMessage');

    return Card(
      margin: const EdgeInsets.all(4),
      child: ListTile(
        leading: Icon(
          isUsed ? Icons.verified : (isActive ? Icons.vpn_key : Icons.block),
          color: isUsed ? Colors.green : (isActive ? Colors.blue : Colors.red),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              code.get<String>('code') ?? '',
              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold),
            ),
            if (customerName != null) Text('العميل: $customerName', style: const TextStyle(fontSize: 12)),
            if (companyName != null) Text('الشركة: $companyName', style: const TextStyle(fontSize: 12)),
            if (!isActive && deactivationMessage != null) 
              Text(deactivationMessage, style: const TextStyle(fontSize: 10, color: Colors.red)),
          ],
        ),
        subtitle: Text('الخطة: ${code.get<String>('plan')} - ${isUsed ? 'مستخدم' : 'متاح'}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(isActive ? Icons.pause : Icons.play_arrow),
              onPressed: () => _toggleCodeStatus(code),
              tooltip: isActive ? 'إيقاف الكود' : 'تفعيل الكود',
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteCode(code),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompaniesTab() {
    return RefreshIndicator(
      onRefresh: _loadCompanies,
      child: _companies.isEmpty
          ? const Center(child: Text('لا توجد شركات'))
          : ListView.builder(
              itemCount: _companies.length,
              itemBuilder: (context, index) {
                final company = _companies[index];
                return _buildCompanyCard(company);
              },
            ),
    );
  }

  Widget _buildCompanyCard(ParseObject company) {
    final subscriptionEnd = company.get<DateTime>('subscriptionExpiresAt');
    final daysLeft = _getDaysUntilExpiry(subscriptionEnd);
    final companyName = company.get<String>('tenantName') ?? 'غير معروف';

    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        leading: const Icon(Icons.business),
        title: Text(companyName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الحالة: ${_getSubscriptionStatus(subscriptionEnd)}'),
            if (daysLeft <= 30 && daysLeft > 0)
              Text('متبقي $daysLeft يوم للتجديد', style: const TextStyle(color: Colors.orange)),
            if (daysLeft <= 0)
              const Text('الاشتراك منتهي', style: TextStyle(color: Colors.red)),
          ],
        ),
        trailing: Chip(
          label: Text('${_getSubscriptionStatus(subscriptionEnd)}'),
          backgroundColor: _getSubscriptionColor(subscriptionEnd),
        ),
      ),
    );
  }

  Widget _buildPurchaseRequestsTab() {
    return RefreshIndicator(
      onRefresh: _loadPurchaseRequests,
      child: _purchaseRequests.isEmpty
          ? const Center(child: Text('لا توجد طلبات شراء'))
          : ListView.builder(
              itemCount: _purchaseRequests.length,
              itemBuilder: (context, index) {
                final request = _purchaseRequests[index];
                return _buildPurchaseRequestCard(request);
              },
            ),
    );
  }

  Widget _buildPurchaseRequestCard(ParseObject request) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        leading: Icon(Icons.shopping_cart, color: _getPurchaseStatusColor(request.get<String>('status') ?? 'pending')),
        title: Text(request.get<String>('customerName') ?? 'غير معروف'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('البريد: ${request.get<String>('customerEmail')}'),
            Text('الهاتف: ${request.get<String>('customerPhone')}'),
            Text('الخطة: ${plans[request.get<String>('requestedPlan')]?['nameAr']}'),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'contacted', child: Text('تم التواصل')),
            const PopupMenuItem(value: 'completed', child: Text('مكتمل')),
            const PopupMenuItem(value: 'cancelled', child: Text('ملغي')),
          ],
          onSelected: (status) => _updatePurchaseRequestStatus(request, status),
        ),
      ),
    );
  }

  Widget _buildSupportTab() {
    return RefreshIndicator(
      onRefresh: _loadSupportMessages,
      child: _supportMessages.isEmpty
          ? const Center(child: Text('لا توجد رسائل دعم'))
          : ListView.builder(
              itemCount: _supportMessages.length,
              itemBuilder: (context, index) {
                final message = _supportMessages[index];
                return ListTile(
                  leading: const Icon(Icons.support),
                  title: Text(message.get<String>('subject') ?? 'بدون عنوان'),
                  subtitle: Text(message.get<String>('message') ?? ''),
                  trailing: Text(_formatDate(message.get<DateTime>('createdAt'))),
                );
              },
            ),
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildChartCard('توزيع العملاء', PieChart(PieChartData(sections: _buildPieChartData()))),
          const SizedBox(height: 20),
          _buildChartCard('الخطط الأكثر استخداماً', BarChart(BarChartData(barGroups: _buildBarChartData()))),
          const SizedBox(height: 20),
          _buildChartCard('اتجاهات النمو', SizedBox(height: 200, child: _buildLineChart())),
        ],
=======
  void _showGeneratedCodes(List<String> codes, String plan) {
    final planInfo = plans[plan]!;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Text('تم توليد ${codes.length} كود'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: planInfo['color'].withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star, color: planInfo['color']),
                      const SizedBox(width: 8),
                      Text('خطة ${planInfo['nameAr']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: codes.length,
                    itemBuilder: (context, index) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: planInfo['color'],
                            child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                          ),
                          title: SelectableText(codes[index], style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                          trailing: IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: codes[index]));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم نسخ الكود'), duration: Duration(seconds: 1)),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: codes.join('\n')));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ جميع الأكواد')),
                );
              },
              icon: const Icon(Icons.copy_all),
              label: const Text('نسخ الكل'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      ),
    );
  }

<<<<<<< HEAD
  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _appNameController,
            decoration: const InputDecoration(labelText: 'اسم التطبيق'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _supportEmailController,
            decoration: const InputDecoration(labelText: 'بريد الدعم'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _supportPhoneController,
            decoration: const InputDecoration(labelText: 'هاتف الدعم'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saveAppSettings,
            child: const Text('حفظ الإعدادات'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAppSettings() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('AppSettings'))
        ..whereEqualTo('key', 'general_settings');
      final response = await query.query();

      ParseObject settings;
      if (response.success && response.results != null && response.results!.isNotEmpty) {
        settings = response.results!.first;
      } else {
        settings = ParseObject('AppSettings');
      }

      settings.set('key', 'general_settings');
      settings.set('value', {
        'appName': _appNameController.text,
        'supportEmail': _supportEmailController.text,
        'supportPhone': _supportPhoneController.text,
      });

      await settings.save();
      _showSuccessSnackbar('تم حفظ الإعدادات بنجاح');
    } catch (e) {
      _showErrorSnackbar('خطأ في حفظ الإعدادات: $e');
=======
  Future<void> _viewAllCodes() async {
    setState(() => _isLoading = true);

    try {
      final query = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..orderByDescending('createdAt');

      final response = await query.query();

      if (response.success && response.results != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _AllCodesScreen(codes: response.results as List<ParseObject>, plans: plans),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
<<<<<<< HEAD
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('خروج'),
          ),
        ],
=======
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تسجيل الخروج'),
          content: const Text('هل تريد تسجيل الخروج؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('خروج'),
            ),
          ],
        ),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      ),
    );

    if (confirm == true) {
      final user = await ParseUser.currentUser() as ParseUser?;
      if (user != null) await user.logout();
      if (context.mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
    }
  }

<<<<<<< HEAD
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class _GenerateCodesDialog extends StatefulWidget {
  final TextEditingController countController;
  final TextEditingController customerNameController;
  final TextEditingController companyNameController;
  final String selectedPlan;
  final int validityDays;
  final Map<String, Map<String, dynamic>> plans;
  final Function(String?) onPlanChanged;
  final Function(int?) onValidityChanged;

  const _GenerateCodesDialog({
    required this.countController,
    required this.customerNameController,
    required this.companyNameController,
    required this.selectedPlan,
    required this.validityDays,
    required this.plans,
    required this.onPlanChanged,
    required this.onValidityChanged,
  });

  @override
  State<_GenerateCodesDialog> createState() => _GenerateCodesDialogState();
}

class _GenerateCodesDialogState extends State<_GenerateCodesDialog> {
  late String _selectedPlan;
  late int _validityDays;

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.selectedPlan;
    _validityDays = widget.validityDays;
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plans[_selectedPlan]!;
    
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: const Text('توليد أكواد تفعيل جديدة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: widget.countController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'عدد الأكواد'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: widget.customerNameController,
                decoration: const InputDecoration(labelText: 'اسم العميل (اختياري)'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: widget.companyNameController,
                decoration: const InputDecoration(labelText: 'اسم الشركة (اختياري)'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedPlan,
                items: widget.plans.entries.map((entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text('${entry.value['nameAr']} - \$${entry.value['price']}'),
                )).toList(),
                onChanged: (value) {
                  setState(() => _selectedPlan = value!);
                  widget.onPlanChanged(value);
                },
                decoration: const InputDecoration(labelText: 'نوع الخطة'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _validityDays,
                items: const [
                  DropdownMenuItem(value: 30, child: Text('شهر واحد')),
                  DropdownMenuItem(value: 90, child: Text('3 أشهر')),
                  DropdownMenuItem(value: 180, child: Text('6 أشهر')),
                  DropdownMenuItem(value: 365, child: Text('سنة كاملة')),
                ],
                onChanged: (value) {
                  setState(() => _validityDays = value!);
                  widget.onValidityChanged(value);
                },
                decoration: const InputDecoration(labelText: 'مدة الصلاحية'),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: plan['color'].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text('الخطة المختارة: ${plan['nameAr']}', style: TextStyle(color: plan['color'], fontWeight: FontWeight.bold)),
                    Text('السعر: \$${plan['price']}'),
                    Text('المدة: ${plan['duration']} يوم'),
                  ],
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('توليد'),
          ),
=======
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        ],
      ),
    );
  }
<<<<<<< HEAD
}
=======

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة السوبر أدمن'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _loadDashboardStats),
            IconButton(icon: const Icon(Icons.logout), onPressed: () => _logout(context)),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadDashboardStats,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          _statCard('إجمالي العملاء', '${_dashboardStats['totalClients']}', Icons.business, Colors.blue),
                          _statCard('العملاء النشطين', '${_dashboardStats['activeClients']}', Icons.check_circle, Colors.green),
                          _statCard('إجمالي الأكواد', '${_dashboardStats['totalCodes']}', Icons.vpn_key, Colors.purple),
                          _statCard('الأكواد المتاحة', '${_dashboardStats['availableCodes']}', Icons.inventory, Colors.orange),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              const Text('الإجراءات السريعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _generateActivationCodes,
                                      icon: const Icon(Icons.add_circle),
                                      label: const Text('توليد أكواد'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.indigo,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.all(16),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _viewAllCodes,
                                      icon: const Icon(Icons.list),
                                      label: const Text('عرض الأكواد'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.all(16),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientsScreen())),
                                icon: const Icon(Icons.business),
                                label: const Text('إدارة العملاء'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(16),
                                  minimumSize: const Size(double.infinity, 50),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('الخطط المتاحة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...plans.entries.map((entry) {
                        final plan = entry.value;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: plan['color'],
                              child: const Icon(Icons.star, color: Colors.white),
                            ),
                            title: Text(plan['nameAr'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('\$${plan['price']}/شهر'),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _infoRow('الموظفين', plan['maxUsers'] == -1 ? 'غير محدود' : '${plan['maxUsers']}'),
                                    _infoRow('المشتركين', plan['maxSubscribers'] == -1 ? 'غير محدود' : '${plan['maxSubscribers']}'),
                                    _infoRow('المنتجات', plan['maxProducts'] == -1 ? 'غير محدود' : '${plan['maxProducts']}'),
                                    _infoRow('التخزين', plan['storage']),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _AllCodesScreen extends StatelessWidget {
  final List<ParseObject> codes;
  final Map<String, Map<String, dynamic>> plans;

  const _AllCodesScreen({required this.codes, required this.plans});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('جميع أكواد التفعيل (${codes.length})'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: codes.length,
          itemBuilder: (context, index) {
            final code = codes[index];
            final codeString = code.get<String>('code') ?? '';
            final plan = code.get<String>('plan') ?? '';
            final isUsed = code.get<bool>('isUsed') ?? false;
            final expiresAt = code.get<DateTime>('expiresAt');
            final planInfo = plans[plan];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isUsed ? Colors.grey : planInfo?['color'] ?? Colors.blue,
                  child: Icon(isUsed ? Icons.check : Icons.vpn_key, color: Colors.white),
                ),
                title: SelectableText(codeString, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${planInfo?['nameAr'] ?? plan} • ${isUsed ? 'مستخدم' : 'متاح'}'),
                    if (expiresAt != null) Text('ينتهي: ${expiresAt.toString().split(' ')[0]}'),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: codeString));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الكود')));
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
