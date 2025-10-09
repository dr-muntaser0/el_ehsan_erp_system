// lib/screens/admin_dashboard.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;
import 'dart:math';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// استيراد الشاشات المطلوبة
import 'login_screen.dart';
import 'employees_screen.dart';
import 'add_subscriber_screen.dart';
import 'products_screen.dart';
import 'pos_screen.dart';
import 'debts_screen.dart';
import 'financial_reports_screen.dart';
import 'system_settings_screen.dart';
import 'package:fl_chart/fl_chart.dart';

// استيراد الامتدادات والدوال المساعدة
import '../utils/parse_extensions.dart';

// مدير التخزين المؤقت
class DataCacheManager {
  static final DataCacheManager _instance = DataCacheManager._internal();
  factory DataCacheManager() => _instance;
  DataCacheManager._internal();

  static const int cacheValidityMinutes = 30;

  Future<void> cacheQueryResult(String queryKey, List<dynamic> results) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': results.map((e) => (e as ParseObject).toJson()).toList(),
      };
      await prefs.setString('cache_$queryKey', json.encode(cacheData));
    } catch (e) {
      debugPrint('Cache error: $e');
    }
  }

  Future<List<ParseObject>?> getCachedQueryResult(String queryKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedString = prefs.getString('cache_$queryKey');
      
      if (cachedString != null) {
        final cacheData = json.decode(cachedString);
        final timestamp = cacheData['timestamp'] as int;
        final now = DateTime.now().millisecondsSinceEpoch;
        final cacheAge = (now - timestamp) / (1000 * 60);

        if (cacheAge < cacheValidityMinutes) {
          final data = cacheData['data'] as List;
          return data.map((item) => ParseObject('Subscribers')..fromJson(item)).toList();
        } else {
          await prefs.remove('cache_$queryKey');
        }
      }
    } catch (e) {
      debugPrint('Get cache error: $e');
    }
    return null;
  }

  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('cache_')) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      debugPrint('Clear cache error: $e');
    }
  }
}

// الفئة الرئيسية للوحة التحكم
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  
  List<ParseObject> subscribers = [];
  bool isLoading = true;
  String? errorMessage;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  late TabController _tabController;
  final DataCacheManager _cacheManager = DataCacheManager();
  
  // إحصائيات
  int _totalSubscribers = 0;
  int _activeSubscribers = 0;
  int _expiredSubscribers = 0;
  double _totalRevenue = 0.0;
  double _monthlyRevenue = 0.0;
  
  // بيانات وهمية للإيرادات الشهرية للرسم البياني 
  Map<String, double> _monthlyRevenueData = {
    'يناير': 12000, 'فبراير': 15000, 'مارس': 11500, 'أبريل': 18000, 
    'مايو': 17500, 'يونيو': 20000, 
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _loadCachedData();
    _fetchSubscribers();
  }

  Future<void> _loadCachedData() async {
    final cachedSubscribers = await _cacheManager.getCachedQueryResult('subscribers');
    if (cachedSubscribers != null && mounted) {
      setState(() {
        subscribers = cachedSubscribers;
        isLoading = false;
      });
      _calculateStatistics();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _fetchSubscribers() async {
    if (subscribers.isNotEmpty && !isLoading) return;

    if (!mounted) return;
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          errorMessage = 'يجب تسجيل الدخول أولاً';
          isLoading = false;
        });
        return;
      }

      // الحصول على tenantCompany من المستخدم
      final tenantCompany = currentUser.get<ParseObject>('tenantCompany');
      if (tenantCompany == null) {
        if (!mounted) return;
        setState(() {
          errorMessage = 'لا توجد شركة مرتبطة بهذا الحساب';
          isLoading = false;
        });
        return;
      }

      print('جارٍ تحميل المشتركين للشركة: ${tenantCompany.objectId}');

      // استخدام tenantCompany في الاستعلام بدلاً من tenantAdmin
      final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereEqualTo('tenantCompany', tenantCompany.toPointer())
        ..orderByDescending('registration_date')
        ..setLimit(100);

      final response = await query.query();

      if (response.success && response.results != null) {
        if (!mounted) return;
        setState(() {
          subscribers = List<ParseObject>.from(response.results!);
          isLoading = false;
        });
        
        await _cacheManager.cacheQueryResult('subscribers', subscribers);
        _calculateStatistics();
      } else {
        if (!mounted) return;
        setState(() {
          errorMessage = response.error?.message ?? 'فشل في جلب المشتركين.';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'حدث خطأ: $e';
        isLoading = false;
      });
    }
  }

  void _calculateStatistics() {
    _totalSubscribers = subscribers.length;
    
    // استخدام الدوال المساعدة لجلب البيانات
    _activeSubscribers = subscribers.where((s) => 
        s.safeGetString('status') == 'active').length;
    _expiredSubscribers = subscribers.where((s) => 
        s.safeGetString('status') == 'expired').length;
    
    _totalRevenue = 0.0;
    _monthlyRevenue = 0.0;
    final now = DateTime.now();
    
    for (final subscriber in subscribers) {
      // استخدام الدوال المساعدة لجلب البيانات
      final history = subscriber.safeGetList<dynamic>('history');
      for (final transaction in history) {
        final amount = (transaction['amount'] ?? 0).toDouble();
        _totalRevenue += amount;
        
        final dateStr = transaction['date'];
        if (dateStr != null) {
          try {
            final transactionDate = DateTime.parse(dateStr);
            if (transactionDate.month == now.month && transactionDate.year == now.year) {
              _monthlyRevenue += amount;
            }
          } catch (_) {}
        }
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  Widget _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const Icon(Icons.check_circle, color: Colors.green, size: 20);
      case 'expired':
        return const Icon(Icons.cancel, color: Colors.red, size: 20);
      case 'pending':
        return const Icon(Icons.hourglass_bottom, color: Colors.orange, size: 20);
      default:
        return const Icon(Icons.help_outline, color: Colors.grey, size: 20);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تسجيل الخروج'),
          content: const Text('هل تريد تسجيل الخروج؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false), 
              child: const Text('إلغاء')
            ),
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_token');
      await prefs.remove('user_object_id');
      
      await _cacheManager.clearCache();
      
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser != null) {
        await currentUser.logout();
      }
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _exportData() async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('جاري تصدير البيانات...'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  Future<void> _deleteSubscriber(ParseObject subscriber) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف المشترك "${subscriber.safeGetString('name')}"؟'),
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
      final response = await subscriber.delete();
      if (response.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف المشترك بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _fetchSubscribers();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ في الحذف: ${response.error?.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _editSubscriber(ParseObject subscriber) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => SubscriberProfileDialog(
        subscriber: subscriber,
        onDelete: _deleteSubscriber,
        onUpdate: () => _fetchSubscribers(),
      ),
    );

    if (result == true) {
      _fetchSubscribers();
    }
  }

  void _showSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SystemSettingsScreen()),
    );
  }
  
  int _daysLeftFromDateTime(DateTime? endDate) {
    if (endDate == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(today).inDays;
  }
  
  Widget _buildBarChart() {
    final List<BarChartGroupData> barGroups = [];
    final keys = _monthlyRevenueData.keys.toList();
    final values = _monthlyRevenueData.values.toList();
    
    final double maxY = values.reduce(max) * 1.2;

    for (int i = 0; i < keys.length; i++) {
      final barColor = i == keys.length - 1 ? Colors.indigo.shade800 : Colors.indigo;
      
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: values[i],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(6),
              ),
              width: 16,
              color: barColor,
            ),
          ],
        ),
      );
    }
    
    return AspectRatio(
      aspectRatio: 1.7,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barGroups: barGroups,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (double value, TitleMeta _) {
                      final monthName = keys[value.toInt()];
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          monthName,
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (double value, TitleMeta _) {
                      if (value == 0) return const Text('');
                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          '${(value / 1000).toInt()}k',
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardTab() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return Center(child: Text('خطأ: $errorMessage'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
            children: [
              StatCard(
                title: 'إجمالي المشتركين',
                value: '$_totalSubscribers',
                icon: Icons.people,
                color: Colors.blue,
              ),
              StatCard(
                title: 'المشتركون النشطون',
                value: '$_activeSubscribers',
                icon: Icons.check_circle,
                color: Colors.green,
              ),
              StatCard(
                title: 'الإيرادات الشهرية',
                value: '${_monthlyRevenue.toStringAsFixed(0)} ر.س',
                icon: Icons.monetization_on,
                color: Colors.orange,
              ),
              StatCard(
                title: 'إجمالي الديون',
                value: '${subscribers.fold(0.0, (sum, s) => sum + s.safeGetDouble('debts')).toStringAsFixed(0)} ر.س', 
                icon: Icons.account_balance_wallet,
                color: Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text(
            'إيرادات الشهور الأخيرة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          _buildBarChart(),

          const SizedBox(height: 24),
          const Text(
            'آخر المشتركين المضافين',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          Column(
            children: subscribers.take(5).map((subscriber) {
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(subscriber.safeGetString('name')),
                subtitle: Text('الهاتف: ${subscriber.safeGetString('phone')}'),
                trailing: _statusIcon(subscriber.safeGetString('status')),
                onTap: () => _editSubscriber(subscriber),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),
          const Text(
            'إدارة النظام',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          ManagementTile(
            title: 'إدارة المشتركين',
            subtitle: 'عرض وتعديل بيانات المشتركين وتجديد الاشتراكات.',
            icon: Icons.people_alt,
            color: Colors.blue,
            onTap: () {
              _tabController.animateTo(1);
            },
          ),
          ManagementTile(
            title: 'إدارة المنتجات',
            subtitle: 'إضافة وتعديل وحذف المنتجات وخدمات النادي.',
            icon: Icons.inventory,
            color: Colors.purple,
            onTap: () {
              _tabController.animateTo(2);
            },
          ),
          ManagementTile(
            title: 'إدارة الديون',
            subtitle: 'مراجعة وتتبع ديون المشتركين.',
            icon: Icons.account_balance,
            color: Colors.teal,
            onTap: () {
              _tabController.animateTo(4);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubscribersTab() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return Center(child: Text('خطأ: $errorMessage'));
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 8),
          
          if (subscribers.isEmpty)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'لا يوجد مشتركون',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'انقر على زر + لإضافة مشترك جديد',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            )
          else
            DataTable(
              columnSpacing: 12,
              horizontalMargin: 12,
              columns: const [
                DataColumn(label: Text('الاسم', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('تاريخ الانتهاء', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('الأيام المتبقية', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('الحالة', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('الإجراءات', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: subscribers.map((subscriber) {
                // استخدام الدوال المساعدة لجلب البيانات
                final endDate = subscriber.safeGetDate('end_date');
                final daysLeft = _daysLeftFromDateTime(endDate);
                final status = subscriber.safeGetString('status');
                
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        subscriber.safeGetPrettyString('name'),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    DataCell(
                      Text(
                        endDate != null ? _dateFormat.format(endDate) : 'N/A',
                        style: TextStyle(color: daysLeft <= 7 ? Colors.red : Colors.black),
                      ),
                    ),
                    DataCell(
                      Text(
                        '$daysLeft يوم',
                        style: TextStyle(color: daysLeft <= 7 ? Colors.red : Colors.black),
                      ),
                    ),
                    DataCell(_statusIcon(status)),
                    DataCell(
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                            onPressed: () => _editSubscriber(subscriber),
                            tooltip: 'تعديل/عرض البروفايل',
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                            onPressed: () => _deleteSubscriber(subscriber),
                            tooltip: 'حذف المشترك',
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildManagementTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'أدوات الإدارة',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.settings, color: Colors.indigo),
                title: const Text('إعدادات الاشتراكات'),
                subtitle: const Text('التحكم في أسعار وخطط الاشتراكات'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SystemSettingsScreen()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.backup, color: Colors.blue),
                title: const Text('نسخ احتياطي'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('جاري العمل على هذه الميزة')),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة تحكم المدير'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchSubscribers,
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                switch (value) {
                  case 'logout':
                    _logout();
                    break;
                  case 'export':
                    _exportData();
                    break;
                  case 'settings':
                    _showSettings(); 
                    break;
                  case 'clear_cache':
                    await _cacheManager.clearCache();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم مسح الذاكرة المؤقتة')),
                      );
                    }
                    break;
                  case 'refresh_data':
                    await _cacheManager.clearCache();
                    _fetchSubscribers();
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    leading: Icon(Icons.file_download),
                    title: Text('تصدير البيانات'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'refresh_data',
                  child: ListTile(
                    leading: Icon(Icons.refresh),
                    title: Text('تحديث البيانات'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'clear_cache',
                  child: ListTile(
                    leading: Icon(Icons.clear_all),
                    title: Text('مسح الذاكرة المؤقتة'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'settings',
                  child: ListTile(
                    leading: Icon(Icons.settings),
                    title: Text('إعدادات النظام'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'logout',
                  child: ListTile(
                    leading: Icon(Icons.logout),
                    title: Text('تسجيل الخروج'),
                  ),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'الرئيسية'),
              Tab(icon: Icon(Icons.people), text: 'المشتركون'),
              Tab(icon: Icon(Icons.inventory), text: 'المنتجات'),
              Tab(icon: Icon(Icons.point_of_sale), text: 'المبيعات (POS)'),
              Tab(icon: Icon(Icons.account_balance_wallet), text: 'الديون'),
              Tab(icon: Icon(Icons.analytics), text: 'التقارير المالية'),
              
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildDashboardTab(),
            _buildSubscribersTab(),
            const ProductsScreen(),
            EnhancedPOSScreen(),
            const DebtsScreen(),
            const FinancialReportsScreen(),
          ],
        ),
        floatingActionButton: _tabController.index == 1 
            ? FloatingActionButton.extended(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddSubscriberScreen()),
                  );
                  if (result == true) {
                    _fetchSubscribers();
                  }
                },
                icon: const Icon(Icons.person_add),
                label: const Text('إضافة مشترك'),
                backgroundColor: Colors.indigo,
              )
            : null,
      ),
    );
  }
}

// الفئات المساعدة

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final MaterialColor color;
  
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withOpacity(0.1),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color.shade800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ManagementTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  
  const ManagementTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.color = Colors.indigo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: ListTile(
        leading: Icon(icon, size: 30, color: color),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

class SubscriberProfileDialog extends StatefulWidget {
  final ParseObject subscriber;
  final Future<void> Function(ParseObject) onDelete;
  final VoidCallback onUpdate;

  const SubscriberProfileDialog({
    super.key,
    required this.subscriber,
    required this.onDelete,
    required this.onUpdate,
  });

  @override
  State<SubscriberProfileDialog> createState() => _SubscriberProfileDialogState();
}

class _SubscriberProfileDialogState extends State<SubscriberProfileDialog> {
  late ParseObject _subscriber;
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _notesController;
  late String _selectedStatus;
  
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _subscriber = widget.subscriber;
    
    // استخدام الدوال المساعدة لتهيئة المتحكمات
    _nameController = TextEditingController(text: _subscriber.safeGetPrettyString('name'));
    _phoneController = TextEditingController(text: _subscriber.safeGetPrettyString('phone'));
    _notesController = TextEditingController(text: _subscriber.safeGetPrettyString('notes'));
    _selectedStatus = _subscriber.safeGetString('status', defaultValue: 'active');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);

    _subscriber
      ..set('name', _nameController.text)
      ..set('phone', _phoneController.text)
      ..set('status', _selectedStatus)
      ..set('notes', _notesController.text)
      ..set('last_update', DateTime.now());

    final response = await _subscriber.save();

    if (mounted) {
      if (response.success) {
        setState(() {
          _subscriber = response.results!.first as ParseObject;
          _isSaving = false;
        });
        widget.onUpdate();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ التغييرات بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في التحديث: ${response.error?.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _renewSubscription() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const RenewSubscriptionDialog(),
    );

    if (result != null) {
      final currentEndDate = _subscriber.safeGetDate('end_date', defaultValue: DateTime.now());
      final newStartDate = currentEndDate.isAfter(DateTime.now()) 
          ? currentEndDate.add(const Duration(days: 1))
          : DateTime.now();
      final newEndDate = newStartDate.add(Duration(days: result['days'] as int));
      final amount = result['amount'] as double;
      
      _subscriber
        ..set('status', 'active')
        ..set('end_date', newEndDate)
        ..setAdd('history', {
          'type': 'renewal',
          'amount': amount,
          'date': DateTime.now().toIso8601String(),
        });
      
      final currentDebt = _subscriber.safeGetDouble('debts');
      if (currentDebt > 0) {
        _subscriber.set('debts', currentDebt - (result['paidDebt'] ?? 0.0));
      }

      final response = await _subscriber.save();
      
      if (mounted) {
        if (response.success) {
          setState(() {
            _subscriber = response.results!.first as ParseObject;
          });
          widget.onUpdate();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تجديد الاشتراك بنجاح حتى ${_dateFormat.format(newEndDate)}'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ في التجديد: ${response.error?.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
  
  Future<void> _payDebt() async {
    final currentDebt = _subscriber.safeGetDouble('debts');
    if (currentDebt <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لا توجد ديون مستحقة على هذا المشترك.'),
            backgroundColor: Colors.blueGrey,
          ),
        );
      }
      return;
    }

    final result = await showDialog<double>(
      context: context,
      builder: (context) => PayDebtDialog(debt: currentDebt),
    );

    if (result != null && result > 0) {
      final newDebt = currentDebt - result;
      
      _subscriber
        ..set('debts', newDebt)
        ..setAdd('history', {
          'type': 'debt_payment',
          'amount': result,
          'date': DateTime.now().toIso8601String(),
        });

      final response = await _subscriber.save();

      if (mounted) {
        if (response.success) {
          setState(() {
            _subscriber = response.results!.first as ParseObject;
          });
          widget.onUpdate();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم دفع مبلغ ${result.toStringAsFixed(0)} ر.س. الدين المتبقي: ${newDebt.toStringAsFixed(0)} ر.س.'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ في دفع الدين: ${response.error?.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: valueColor ?? Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // استخدام الدوال المساعدة لجلب البيانات
    final daysLeft = _subscriber.safeGetDate('end_date') != null
        ? _subscriber.safeGetDate('end_date')!.difference(DateTime.now()).inDays
        : 0;
    final debts = _subscriber.safeGetDouble('debts');
    final history = _subscriber.safeGetList<dynamic>('history');
    final status = _subscriber.safeGetString('status');

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person, color: Colors.indigo),
            const SizedBox(width: 8),
            Expanded(child: Text('بروفايل المشترك: ${_subscriber.safeGetPrettyString('name')}')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                        'حالة الاشتراك',
                        status == 'active' ? 'نشط' : (status == 'expired' ? 'منتهي' : 'في الانتظار'),
                        valueColor: status == 'active' ? Colors.green : Colors.red,
                      ),
                      _buildDetailRow(
                        'تاريخ الانتهاء',
                        _subscriber.safeGetDate('end_date') != null 
                            ? _dateFormat.format(_subscriber.safeGetDate('end_date')!) 
                            : 'N/A',
                        valueColor: daysLeft <= 7 ? Colors.red : null,
                      ),
                      _buildDetailRow(
                        'الأيام المتبقية',
                        '$daysLeft يوم',
                        valueColor: daysLeft <= 7 ? Colors.red : null,
                      ),
                      _buildDetailRow(
                        'الديون المستحقة',
                        '${debts.toStringAsFixed(0)} ر.س',
                        valueColor: debts > 0 ? Colors.red.shade700 : Colors.green,
                      ),
                    ],
                  ),
                ),
              ),

              const Text('البيانات الأساسية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Divider(height: 10),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'اسم المشترك', border: OutlineInputBorder()),
                enabled: !_isSaving,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'رقم الهاتف', border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
                enabled: !_isSaving,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'الحالة',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('نشط')),
                  DropdownMenuItem(value: 'expired', child: Text('منتهي')),
                  DropdownMenuItem(value: 'pending', child: Text('في الانتظار')),
                ],
                onChanged: _isSaving ? null : (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                enabled: !_isSaving,
              ),
              const SizedBox(height: 24),

              const Text('سجل المدفوعات والتجديدات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Divider(height: 10),
              history.isEmpty
                  ? const Center(child: Text('لا يوجد سجل لهذا المشترك.'))
                  : Container(
                      height: 150,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, index) {
                          final item = history[index];
                          final date = item['date'] != null ? DateTime.parse(item['date']) : DateTime.now();
                          final type = item['type'] ?? 'N/A';
                          final amount = item['amount']?.toStringAsFixed(0) ?? 'N/A';
                          
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              type == 'renewal' ? Icons.refresh : Icons.payment, 
                              color: type == 'renewal' ? Colors.green : (type == 'debt_payment' ? Colors.red : Colors.blueGrey),
                              size: 18,
                            ),
                            title: Text(
                              '${type == 'renewal' ? 'تجديد' : (type == 'debt_payment' ? 'دفع دين' : 'معاملة')} بمبلغ $amount ر.س.',
                              style: const TextStyle(fontSize: 14),
                            ),
                            subtitle: Text(
                              _dateFormat.format(date),
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ),
            ],
          ),
        ),
        actions: [
          if (daysLeft <= 7 && daysLeft >= -1)
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _renewSubscription,
              icon: const Icon(Icons.refresh),
              label: const Text('تجديد الاشتراك'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
          
          if (debts > 0)
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _payDebt,
              icon: const Icon(Icons.attach_money),
              label: Text('دفع الدين (${debts.toStringAsFixed(0)})'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
          
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
          
          ElevatedButton.icon(
            onPressed: _isSaving ? null : _saveChanges,
            icon: _isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save),
            label: Text(_isSaving ? 'جار الحفظ...' : 'حفظ التغييرات'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
          ),
        ],
      ),
    );
  }
}

class RenewSubscriptionDialog extends StatefulWidget {
  const RenewSubscriptionDialog({super.key});

  @override
  State<RenewSubscriptionDialog> createState() => _RenewSubscriptionDialogState();
}

class _RenewSubscriptionDialogState extends State<RenewSubscriptionDialog> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _paidDebtController = TextEditingController(text: '0');
  int _selectedDays = 30;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: const Text('تجديد الاشتراك'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: _selectedDays,
                decoration: const InputDecoration(
                  labelText: 'مدة التجديد',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 30, child: Text('شهر واحد (30 يوم)')),
                  DropdownMenuItem(value: 90, child: Text('3 أشهر (90 يوم)')),
                  DropdownMenuItem(value: 180, child: Text('6 أشهر (180 يوم)')),
                  DropdownMenuItem(value: 365, child: Text('سنة كاملة (365 يوم)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedDays = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'المبلغ المدفوع للتجديد (ريال)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _paidDebtController,
                decoration: const InputDecoration(
                  labelText: 'مبلغ دفع الدين (اختياري)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(_amountController.text);
              final paidDebt = double.tryParse(_paidDebtController.text) ?? 0.0;
              if (amount != null && amount > 0) {
                Navigator.pop(context, {
                  'days': _selectedDays,
                  'amount': amount,
                  'paidDebt': paidDebt,
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يجب إدخال مبلغ صحيح للتجديد')),
                );
              }
            },
            child: const Text('تجديد'),
          ),
        ],
      ),
    );
  }
}

class PayDebtDialog extends StatefulWidget {
  final double debt;

  const PayDebtDialog({super.key, required this.debt});

  @override
  State<PayDebtDialog> createState() => _PayDebtDialogState();
}

class _PayDebtDialogState extends State<PayDebtDialog> {
  final TextEditingController _amountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: const Text('دفع دين المشترك'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المبلغ المستحق حالياً: ${widget.debt.toStringAsFixed(0)} ريال'),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'المبلغ المراد دفعه (ريال)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(_amountController.text);
              if (amount != null && amount > 0) {
                if (amount > widget.debt) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('المبلغ المدفوع أكبر من الدين المستحق!')),
                  );
                  return;
                }
                Navigator.pop(context, amount);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يجب أن يكون المبلغ أكبر من صفر')),
                );
              }
            },
            child: const Text('دفع'),
          ),
        ],
      ),
    );
  }
}
