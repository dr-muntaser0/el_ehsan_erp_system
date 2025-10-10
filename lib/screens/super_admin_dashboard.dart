import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// 🚫 تم استبدال Parse Server SDK
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:ui' as ui;
import 'dart:math';

import 'login_screen.dart';
import 'clients_screen.dart'; // نفترض أن هذه الشاشة تستخدم Supabase أيضاً

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

// ✅ تم دمج التغييرات الأحدث مع SingleTickerProviderStateMixin
class _SuperAdminDashboardState extends State<SuperAdminDashboard> with SingleTickerProviderStateMixin {
  // 🔑 متغير Supabase Client
  final SupabaseClient supabase = Supabase.instance.client;

  // 🔄 تغيير أنواع المتغيرات لتناسب بيانات Supabase (List<dynamic> بدلاً من List<ParseObject>)
  Map<String, dynamic> _dashboardStats = {};
  bool _isLoading = true;
  Map<String, dynamic> _appSettings = {};
  late TabController _tabController;
  
  List<dynamic> _pendingRequests = [];
  List<dynamic> _supportMessages = [];
  List<dynamic> _recentActivities = [];
  List<dynamic> _allCodes = [];
  List<dynamic> _companies = [];
  List<dynamic> _purchaseRequests = [];
  List<dynamic> _employees = []; 
  
  final TextEditingController _appNameController = TextEditingController();
  final TextEditingController _supportEmailController = TextEditingController();
  final TextEditingController _supportPhoneController = TextEditingController();

  // ✅ تم اعتماد خطط "HEAD" التي تتضمن الـ duration
  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'duration': 30,
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'color': Colors.blue,
    },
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
      'color': Colors.amber,
    },
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    // ⚠️ يجب التأكد من تهيئة Supabase قبل هذا الاستدعاء في main.dart
    if (supabase == null) {
      debugPrint('❌ خطأ: Supabase client غير مهيأ.');
      setState(() => _isLoading = false);
      return;
    }
    
    await Future.wait([
      _loadEmployees(),
      _loadAllCodes(), // يعتمد عليه _loadDashboardStats
      _loadAppSettings(),
      _loadPendingRequests(),
      _loadSupportMessages(),
      _loadRecentActivities(),
      _loadCompanies(),
      _loadPurchaseRequests(),
    ]);

    // يجب استدعاء _loadDashboardStats بعد _loadAllCodes و _loadEmployees
    await _loadDashboardStats(); 
    
    setState(() => _isLoading = false);
  }

  // 🔄 تحويل: تحميل الموظفين (Users) مع فلترة ودعم العلاقات
  Future<void> _loadEmployees() async {
    try {
      // 🔄 استعلام Supabase: تحديد، فلترة (role = 'employee') وجلب العلاقة (join)
      final response = await supabase
          .from('_users') // نفترض أن جدول المستخدمين هو '_users'
          .select('*, tenantCompany:tenant_company_id(*)') // جلب بيانات الشركة المرتبطة
          .eq('role', 'employee');

      setState(() {
        _employees = response as List<dynamic>;
      });
      
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الموظفين (Supabase): $e');
      setState(() {
        _employees = [];
      });
    }
  }

  // 🔄 تحويل: تحميل الإحصائيات (الاعتماد على وظائف Count)
  Future<void> _loadDashboardStats() async {
    try {
      // 🔄 Supabase Count (بدلاً من QueryBuilder.count)
      final totalClients = await supabase.from('tenant_companies').count();
      final activeClients = await supabase.from('tenant_companies').select().eq('is_active', true).count();
      final totalCodes = await supabase.from('activation_codes').count();
      final usedCodes = await supabase.from('activation_codes').select().eq('is_used', true).count();
      final expiringSoon = await supabase
          .from('tenant_companies')
          .select()
          .lt('subscription_expires_at', DateTime.now().add(const Duration(days: 7)).toIso8601String())
          .gt('subscription_expires_at', DateTime.now().toIso8601String())
          .count();
      final pendingPurchases = await supabase.from('purchase_requests').select().eq('status', 'pending').count();

      final totalRevenue = _calculateTotalRevenue().toInt();

      setState(() {
        _dashboardStats = {
          'totalClients': totalClients,
          'activeClients': activeClients,
          'totalCodes': totalCodes,
          'usedCodes': usedCodes,
          'availableCodes': totalCodes - usedCodes,
          'expiringSoon': expiringSoon,
          'pendingPurchases': pendingPurchases,
          'revenue': totalRevenue,
          'totalEmployees': _employees.length,
        };
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الإحصائيات (Supabase): $e');
    }
  }

  // ✅ تم الإبقاء على منطق حساب الإيرادات (يعتمد على _allCodes)
  double _calculateTotalRevenue() {
    double revenue = 0;
    for (final code in _allCodes.where((code) => code['is_used'] == true)) {
      final plan = code['plan'] ?? 'starter';
      revenue += plans[plan]?['price'] ?? 0;
    }
    return revenue;
  }

  // 🔄 تحويل: تحميل جميع الأكواد (مع العلاقات)
  Future<void> _loadAllCodes() async {
    try {
      // 🔄 Supabase: جلب الأكواد مع جلب بيانات المستخدم والشركة المرتبطة (join)
      final response = await supabase
          .from('activation_codes')
          .select('*, usedBy:_user_id(*), tenantCompany:tenant_company_id(*)')
          .order('created_at', ascending: false);
      
      setState(() {
        _allCodes = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الأكواد (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل الشركات (مع العلاقات)
  Future<void> _loadCompanies() async {
    try {
      // 🔄 Supabase: جلب الشركات مع جلب بيانات كود التفعيل والمسؤول المرتبط
      final response = await supabase
          .from('tenant_companies')
          .select('*, activationCodeObject:activation_code_id(*), companyAdmin:company_admin_id(*)')
          .order('created_at', ascending: false);

      setState(() {
        _companies = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الشركات (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل طلبات الشراء
  Future<void> _loadPurchaseRequests() async {
    try {
      final response = await supabase
          .from('purchase_requests')
          .select()
          .order('created_at', ascending: false);

      setState(() {
        _purchaseRequests = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل طلبات الشراء (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل الطلبات المعلقة
  Future<void> _loadPendingRequests() async {
    try {
      // 🔄 Supabase: فلترة حسب الحالة وجلب العلاقات
      final response = await supabase
          .from('code_requests')
          .select('*, user:user_id(*), tenant:tenant_company_id(*)')
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      
      setState(() {
        _pendingRequests = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل الطلبات (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل رسائل الدعم
  Future<void> _loadSupportMessages() async {
    try {
      final response = await supabase
          .from('support_messages')
          .select('*, user:user_id(*), tenant:tenant_company_id(*)')
          .order('created_at', ascending: false)
          .limit(50);
      
      setState(() {
        _supportMessages = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل رسائل الدعم (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل الأنشطة الأخيرة
  Future<void> _loadRecentActivities() async {
    try {
      final response = await supabase
          .from('system_logs')
          .select()
          .order('created_at', ascending: false)
          .limit(20);
      
      setState(() {
        _recentActivities = response as List<dynamic>;
      });
    } catch (e) {
      debugPrint('❌ خطأ في تحميل النشاطات (Supabase): $e');
    }
  }

  // 🔄 تحويل: تحميل إعدادات التطبيق
  Future<void> _loadAppSettings() async {
    try {
      final response = await supabase
          .from('app_settings')
          .select('value') // جلب عمود القيمة فقط
          .eq('key', 'general_settings')
          .limit(1);

      if (response != null && response.isNotEmpty) {
        // نفترض أن عمود 'value' يحتوي على JSONB/Map
        final settings = response.first;
        setState(() {
          _appSettings = settings['value'] ?? {};
        });
        
        _appNameController.text = _appSettings['appName'] ?? 'تطبيقي';
        _supportEmailController.text = _appSettings['supportEmail'] ?? '';
        _supportPhoneController.text = _appSettings['supportPhone'] ?? '';
      }
    } catch (e) {
      debugPrint('خطأ في تحميل الإعدادات (Supabase): $e');
    }
  }

  // 🔄 تحويل: تغيير حالة الكود (Update)
  Future<void> _toggleCodeStatus(Map<String, dynamic> code) async {
    try {
      final bool isActive = code['is_active'] ?? true;
      final String codeId = code['id']; // مفتاح الـ Primary Key في Supabase

      final Map<String, dynamic> updateData = {
        'is_active': !isActive,
      };
      
      if (!isActive) {
        updateData.addAll({
          'activation_message': 'تم تفعيل الكود بنجاح',
          'deactivation_message': null,
          'deactivation_reason': null,
        });
      } else {
        updateData.addAll({
          'deactivation_message': 'تم إيقاف الحساب مؤقتاً لحين تسديد المبالغ المستحقة. يرجى التواصل مع الدعم.',
          'deactivation_reason': 'مستحقات مالية',
          'deactivated_at': DateTime.now().toIso8601String(),
        });
      }
      
      await supabase.from('activation_codes').update(updateData).eq('id', codeId);
      
      _showSuccessSnackbar(isActive ? 'تم إيقاف الكود بنجاح' : 'تم تفعيل الكود بنجاح');
      _loadAllCodes();
    } catch (e) {
      _showErrorSnackbar('خطأ في تغيير حالة الكود (Supabase): $e');
    }
  }

  // 🔄 تحويل: حذف الكود (Delete)
  Future<void> _deleteCode(Map<String, dynamic> code) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الكود'),
          content: Text('هل تريد حذف الكود ${code['code']}؟ لا يمكن التراجع عن هذا الإجراء.'),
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
        await supabase.from('activation_codes').delete().eq('id', code['id']);
        _showSuccessSnackbar('تم حذف الكود بنجاح');
        _loadAllCodes();
        _loadDashboardStats();
      } catch (e) {
        _showErrorSnackbar('خطأ في حذف الكود (Supabase): $e');
      }
    }
  }

  // 🔄 تحويل: توليد أكواد التفعيل (Insert)
  Future<void> _generateActivationCodes() async {
    final countController = TextEditingController(text: '1');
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
      ),
    );

    if (result == true) {
      setState(() => _isLoading = true);
      try {
        final count = int.tryParse(countController.text) ?? 1;
        final customerName = customerNameController.text.trim();
        final companyName = companyNameController.text.trim();
        final currentUserId = supabase.auth.currentUser?.id; // 🔄 جلب مُعرف المستخدم الحالي من Supabase Auth

        final codesToInsert = <Map<String, dynamic>>[];

        for (int i = 0; i < count; i++) {
          codesToInsert.add({
            'code': _generateRandomCode(),
            'plan': selectedPlan,
            'duration': validityDays,
            'is_used': false, // استخدام snake_case
            'is_active': true,
            'expires_at': DateTime.now().add(Duration(days: validityDays)).toIso8601String(),
            'customer_name': customerName.isNotEmpty ? customerName : null,
            'company_name': companyName.isNotEmpty ? companyName : null,
            'created_by': currentUserId, // 🔄 استخدام مُعرف Supabase
          });
        }

        // 🔄 Supabase: Insert متعدد
        await supabase.from('activation_codes').insert(codesToInsert);

        _showSuccessSnackbar('تم توليد $count كود بنجاح');
        _loadAllCodes();
        _loadDashboardStats();
      } catch (e) {
        _showErrorSnackbar('خطأ في توليد الأكواد (Supabase): $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  // ✅ تم الإبقاء على دالة توليد الكود العشوائي
  String _generateRandomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(12, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // 🔄 تحويل: تحديث حالة طلبات الشراء (Update)
  Future<void> _updatePurchaseRequestStatus(Map<String, dynamic> request, String newStatus) async {
    try {
      final String requestId = request['id'];
      final currentUserId = supabase.auth.currentUser?.id;

      final updateData = {
        'status': newStatus,
        'processed_at': DateTime.now().toIso8601String(),
        'processed_by': currentUserId,
      };

      if (newStatus == 'completed') {
        await _generateCodeForPurchase(request);
      }

      await supabase.from('purchase_requests').update(updateData).eq('id', requestId);
      
      _showSuccessSnackbar('تم تحديث حالة الطلب إلى ${_getPurchaseStatusText(newStatus)}');
      _loadPurchaseRequests();
      _loadDashboardStats();
    } catch (e) {
      _showErrorSnackbar('خطأ في تحديث حالة الطلب (Supabase): $e');
    }
  }

  // 🔄 تحويل: توليد كود لطلب شراء مكتمل (Insert)
  Future<void> _generateCodeForPurchase(Map<String, dynamic> purchaseRequest) async {
    try {
      final requestedPlan = purchaseRequest['requested_plan'] ?? 'starter';
      final customerName = purchaseRequest['customer_name'] ?? '';
      final companyName = purchaseRequest['company_name'] ?? '';
      final currentUserId = supabase.auth.currentUser?.id;
      final generatedCode = _generateRandomCode();

      final codeData = {
        'code': generatedCode,
        'plan': requestedPlan,
        'duration': plans[requestedPlan]!['duration'],
        'is_used': false,
        'is_active': true,
        'expires_at': DateTime.now().add(Duration(days: plans[requestedPlan]!['duration'])).toIso8601String(),
        'customer_name': customerName,
        'company_name': companyName,
        'purchase_request_id': purchaseRequest['id'], // 🔑 ربط بـ ID الطلب
        'created_by': currentUserId,
      };

      // 🔄 Insert الكود الجديد
      await supabase.from('activation_codes').insert(codeData);
      
      // 🔄 Update طلب الشراء لربطه بالكود الذي تم توليده
      await supabase.from('purchase_requests').update({'generated_code': generatedCode}).eq('id', purchaseRequest['id']);
      
      _showSuccessSnackbar('تم توليد كود تفعيل للعميل');
    } catch (e) {
      debugPrint('❌ خطأ في توليد الكود للطلب (Supabase): $e');
    }
  }

  // 🔄 تحويل: حفظ الإعدادات (Upsert)
  Future<void> _saveAppSettings() async {
    try {
      final settingsData = {
        'app_name': _appNameController.text,
        'support_email': _supportEmailController.text,
        'support_phone': _supportPhoneController.text,
      };

      // 🔄 Supabase: Upsert (Insert Or Update)
      // نفترض أن 'key' هو المفتاح الأساسي (Primary Key) في جدول 'app_settings'
      await supabase.from('app_settings').upsert({
        'key': 'general_settings',
        'value': settingsData,
      }, onConflict: 'key'); 

      _showSuccessSnackbar('تم حفظ الإعدادات بنجاح');
    } catch (e) {
      _showErrorSnackbar('خطأ في حفظ الإعدادات (Supabase): $e');
    }
  }

  // 🔄 تحويل: تسجيل الخروج
  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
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
      ),
    );

    if (confirm == true) {
      // 🔄 Supabase: تسجيل الخروج
      await supabase.auth.signOut();
      if (context.mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
    }
  }

  // ---------------------- الدوال المساعدة والـ UI ----------------------
  
  // ✅ تم الإبقاء على الدوال المساعدة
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

  String _formatDate(dynamic date) {
    if (date == null) return 'غير محدد';
    // 🔄 تحويل: Supabase ترجع الـ String لـ DateTime
    DateTime dt;
    if (date is String) {
      dt = DateTime.parse(date);
    } else if (date is DateTime) {
      dt = date;
    } else {
      return 'غير محدد';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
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
        title: total > 0 ? '${((active / total) * 100).toStringAsFixed(1)}%' : '0.0%',
        radius: 40,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: Colors.red,
        value: inactive.toDouble(),
        title: total > 0 ? '${((inactive / total) * 100).toStringAsFixed(1)}%' : '0.0%',
        radius: 40,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    ];
  }

  List<BarChartGroupData> _buildBarChartData() {
    final planCounts = {
      'starter': _allCodes.where((code) => code['plan'] == 'starter').length,
      'premium': _allCodes.where((code) => code['plan'] == 'premium').length,
      'enterprise': _allCodes.where((code) => code['plan'] == 'enterprise').length,
    };

    // ... (منطق بناء الرسم البياني)
    return [
      BarChartGroupData(
        x: 0,
        barRods: [BarChartRodData(toY: planCounts['starter']!.toDouble(), color: Colors.blue, width: 16)],
        showingTooltipIndicators: [0],
      ),
      BarChartGroupData(
        x: 1,
        barRods: [BarChartRodData(toY: planCounts['premium']!.toDouble(), color: Colors.purple, width: 16)],
        showingTooltipIndicators: [0],
      ),
      BarChartGroupData(
        x: 2,
        barRods: [BarChartRodData(toY: planCounts['enterprise']!.toDouble(), color: Colors.amber, width: 16)],
        showingTooltipIndicators: [0],
      ),
    ];
  }

  Widget _buildLineChart() {
    // ... (بيانات نموذجية للرسم البياني الخطي)
    final spots = [
      FlSpot(0, 5), FlSpot(1, 8), FlSpot(2, 12), FlSpot(3, 6), FlSpot(4, 15), FlSpot(5, 18), FlSpot(6, 20),
    ];

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: 0, maxX: 6, minY: 0, maxY: 25,
        lineBarsData: [
          LineChartBarData(
            spots: spots, isCurved: true, color: Colors.green, barWidth: 3,
            isStrokeCapRound: true, belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _appNameController.dispose();
    _supportEmailController.dispose();
    _supportPhoneController.dispose();
    super.dispose();
  }

  // =================================================================
  //              واجهة المستخدم (UI) - تم دمج جميع التبويبات
  // =================================================================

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
            IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAllData, tooltip: 'تحديث'),
            IconButton(icon: const Icon(Icons.logout), onPressed: () => _logout(context), tooltip: 'تسجيل الخروج'),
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

  // -------------------------------------------------------------------
  // الدوال الخاصة ببناء التبويبات (تم الاحتفاظ بها من كود الـ HEAD)
  // -------------------------------------------------------------------

  Widget _buildDashboardTab() {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3, // تم تعديلها لتناسب الشاشة
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.2, // تم تعديلها لتناسب الشاشة
              children: [
                _buildCompactStatCard('العملاء', '${_dashboardStats['totalClients']}', Icons.people, Colors.blue),
                _buildCompactStatCard('النشطين', '${_dashboardStats['activeClients']}', Icons.check_circle, Colors.green),
                _buildCompactStatCard('الأكواد', '${_dashboardStats['totalCodes']}', Icons.vpn_key, Colors.purple),
                _buildCompactStatCard('المستخدمة', '${_dashboardStats['usedCodes']}', Icons.verified, Colors.orange),
                _buildCompactStatCard('المتاحة', '${_dashboardStats['availableCodes']}', Icons.lock_open, Colors.teal),
                _buildCompactStatCard('الإيرادات', '\$${_dashboardStats['revenue']}', Icons.attach_money, Colors.green),
                _buildCompactStatCard('تنتهي قريباً', '${_dashboardStats['expiringSoon']}', Icons.warning, Colors.red),
                _buildCompactStatCard('طلبات الشراء', '${_dashboardStats['pendingPurchases']}', Icons.shopping_cart, Colors.amber),
                _buildCompactStatCard('الموظفين', '${_dashboardStats['totalEmployees']}', Icons.people_alt, Colors.indigo),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildChartCard(
                    'توزيع العملاء',
                    PieChart(
                      PieChartData(sections: _buildPieChartData(), centerSpaceRadius: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildChartCard(
                    'الاتجاهات',
                    SizedBox(height: 200, child: _buildLineChart()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
            Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center),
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
                      title: Text(activity['action'] ?? 'نشاط', style: const TextStyle(fontSize: 12)),
                      // 🔄 استخدام _formatDate مع التاريخ من Supabase
                      subtitle: Text(_formatDate(activity['created_at']), style: const TextStyle(fontSize: 10)),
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
                      final code = _allCodes[index] as Map<String, dynamic>;
                      return _buildCodeCard(code);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeCard(Map<String, dynamic> code) {
    final isUsed = code['is_used'] ?? false;
    final isActive = code['is_active'] ?? true;
    final customerName = code['customer_name'];
    final companyName = code['company_name'];
    final deactivationMessage = code['deactivation_message'];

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
              code['code'] ?? '',
              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold),
            ),
            if (customerName != null) Text('العميل: $customerName', style: const TextStyle(fontSize: 12)),
            if (companyName != null) Text('الشركة: $companyName', style: const TextStyle(fontSize: 12)),
            if (!isActive && deactivationMessage != null) 
              Text(deactivationMessage, style: const TextStyle(fontSize: 10, color: Colors.red)),
          ],
        ),
        subtitle: Text('الخطة: ${code['plan']} - ${isUsed ? 'مستخدم' : 'متاح'}'),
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
                final company = _companies[index] as Map<String, dynamic>;
                return _buildCompanyCard(company);
              },
            ),
    );
  }

  Widget _buildCompanyCard(Map<String, dynamic> company) {
    // 🔄 استخدام عمود 'subscription_expires_at'
    final subscriptionEndStr = company['subscription_expires_at'] as String?;
    final subscriptionEnd = subscriptionEndStr != null ? DateTime.parse(subscriptionEndStr) : null;
    final daysLeft = _getDaysUntilExpiry(subscriptionEnd);
    final companyName = company['tenant_name'] ?? 'غير معروف';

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
            if (daysLeft <= 0 && subscriptionEnd != null)
              const Text('الاشتراك منتهي', style: TextStyle(color: Colors.red)),
          ],
        ),
        trailing: Chip(
          label: Text(_getSubscriptionStatus(subscriptionEnd)),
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
                final request = _purchaseRequests[index] as Map<String, dynamic>;
                return _buildPurchaseRequestCard(request);
              },
            ),
    );
  }

  Widget _buildPurchaseRequestCard(Map<String, dynamic> request) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        leading: Icon(Icons.shopping_cart, color: _getPurchaseStatusColor(request['status'] ?? 'pending')),
        title: Text(request['customer_name'] ?? 'غير معروف'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('البريد: ${request['customer_email']}'),
            Text('الهاتف: ${request['customer_phone']}'),
            Text('الخطة: ${plans[request['requested_plan']]?['nameAr']}'),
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
                final message = _supportMessages[index] as Map<String, dynamic>;
                return ListTile(
                  leading: const Icon(Icons.support),
                  title: Text(message['subject'] ?? 'بدون عنوان'),
                  subtitle: Text(message['message'] ?? ''),
                  trailing: Text(_formatDate(message['created_at'])),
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
      ),
    );
  }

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
}

// ✅ تم الإبقاء على Dialog توليد الأكواد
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
        ],
      ),
    );
  }
}
