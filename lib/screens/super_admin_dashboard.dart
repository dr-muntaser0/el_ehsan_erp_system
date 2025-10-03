// lib/screens/super_admin_dashboard.dart (الكود المصحح)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;
import 'dart:math';
import 'package:intl/intl.dart';

import 'login_screen.dart';
import 'clients_screen.dart'; // افترض وجود هذه الشاشة

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  Map<String, int> _dashboardStats = {};
  bool _isLoading = true;

  final Map<String, Map<String, dynamic>> plans = {
    'starter': {
      'name': 'Starter',
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'color': Colors.blue,
    },
    'professional': {
      'name': 'Professional',
      'nameAr': 'الاحترافي',
      'price': 249.0,
      'maxUsers': 10,
      'maxSubscribers': 200,
      'maxProducts': 500,
      'storage': '10GB',
      'color': Colors.purple,
    },
    'enterprise': {
      'name': 'Enterprise',
      'nameAr': 'المؤسسات',
      'price': 599.0,
      'maxUsers': -1,
      'maxSubscribers': -1,
      'maxProducts': -1,
      'storage': '100GB',
      'color': Colors.amber,
    },
  };

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    setState(() => _isLoading = true);
    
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
  }

  Future<void> _generateActivationCodes() async {
    final countController = TextEditingController(text: '1');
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
                      items: plans.entries.map((e) =>
                        DropdownMenuItem(
                          value: e.key,
                          child: Row(
                            children: [
                              Icon(Icons.star, color: e.value['color'], size: 20),
                              const SizedBox(width: 8),
                              Text('${e.value['nameAr']} (\$${e.value['price']})'),
                            ],
                          ),
                        )).toList(),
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
                        color: (plan['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: plan['color'] as Color),
                      ),
                      child: Column(
                        children: [
                          Text(
                            plan['nameAr'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: plan['color'] as Color,
                            ),
                          ),
                          const Divider(),
                          _infoRow('السعر', '\$${plan['price']}/شهر'),
                          _infoRow('الموظفين', plan['maxUsers'] == -1 ? 'غير محدود' : '${plan['maxUsers']}'),
                          _infoRow('المشتركين', plan['maxSubscribers'] == -1 ? 'غير محدود' : '${plan['maxSubscribers']}'),
                          _infoRow('المنتجات', plan['maxProducts'] == -1 ? 'غير محدود' : '${plan['maxProducts']}'),
                          _infoRow('التخزين', plan['storage'] as String),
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
      ),
    );

    if (result == true) {
      setState(() => _isLoading = true);
      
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
        
        // ** التصحيح رقم 5:** استبدال ParseObject.saveAll بحلقة تكرارية لحفظ الكائنات
        for (var code in codeObjects) {
          await code.save();
        }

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
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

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
                    color: (planInfo['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star, color: planInfo['color'] as Color),
                      const SizedBox(width: 8),
                      Text(
                        'خطة ${planInfo['nameAr']}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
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
                            backgroundColor: planInfo['color'] as Color,
                            child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                          ),
                          title: SelectableText(
                            codes[index],
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: codes[index]));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ الكود'),
                                  duration: Duration(seconds: 1),
                                ),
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
                final allCodes = codes.join('\n');
                Clipboard.setData(ClipboardData(text: allCodes));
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
      ),
    );
  }

  Future<void> _viewAllCodes() async {
    setState(() => _isLoading = true);
    
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..orderByDescending('createdAt');
      final response = await query.query();
      
      if (response.success && response.results != null) {
        final codes = response.results!.map((e) => {
          'code': e.get<String>('code'),
          'plan': e.get<String>('plan'),
          'isUsed': e.get<bool>('isUsed') ?? false,
          'validityDays': e.get<int>('validityDays') ?? 0,
          'expiresAt': e.get<DateTime>('expiresAt'),
          // 'usedBy': e.get<ParseObject>('usedBy'), // تم إزالة هذا لتجنب الحاجة لـ include
          'createdAt': e.get<DateTime>('createdAt'),
        }).toList();

        if (mounted) {
          _showCodesList(codes);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('فشل في جلب الأكواد: ${response.error?.message}'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  void _showCodesList(List<Map<String, dynamic>> codes) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.list, color: Colors.indigo),
              const SizedBox(width: 8),
              Text('قائمة أكواد التفعيل (${codes.length})'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.7,
            child: ListView.builder(
              itemCount: codes.length,
              itemBuilder: (context, index) {
                final code = codes[index];
                final plan = plans[code['plan']] ?? plans['starter']!;
                final isExpired = code['expiresAt'] != null && (code['expiresAt'] as DateTime).isBefore(DateTime.now());
                final statusColor = (code['isUsed'] as bool)
                    ? Colors.red
                    : isExpired
                        ? Colors.orange
                        : Colors.green;
                
                String statusText = (code['isUsed'] as bool) ? 'مُستخدم' : 'مُتاح';
                if (isExpired && !(code['isUsed'] as bool)) {
                  statusText = 'مُنتهي الصلاحية';
                }
                
                String expiryText = code['validityDays'] == -1 
                    ? 'غير محدود' 
                    : code['expiresAt'] != null 
                        ? 'ينتهي في: ${DateFormat('yyyy-MM-dd').format(code['expiresAt'] as DateTime)}' 
                        : 'لم يتم التحديد';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: statusColor,
                      child: Icon((code['isUsed'] as bool) ? Icons.check : Icons.vpn_key, color: Colors.white),
                    ),
                    title: SelectableText(
                      code['code'] ?? 'N/A',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الخطة: ${plan['nameAr']}'),
                        Text(expiryText, style: TextStyle(fontSize: 12, color: isExpired ? Colors.orange : Colors.grey)),
                        // تم إزالة عرض usedBy
                        Text('تاريخ الإنشاء: ${DateFormat('yyyy-MM-dd').format(code['createdAt'] as DateTime)}', style: const TextStyle(fontSize: 10, color: Colors.black54)),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
                );
              },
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

  void _manageClients() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ClientsScreen()),
    );
  }
  
  void _logout() async {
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

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(value),
        ],
      ),
    );
  }
  
  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: (MediaQuery.of(context).size.width - 48) / 2,
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 40),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة تحكم المشرف العام'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadDashboardStats,
              tooltip: 'تحديث الإحصائيات',
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _logout,
              tooltip: 'تسجيل الخروج',
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'إحصائيات النظام',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
                    ),
                    const Divider(height: 20),

                    // إحصائيات العملاء
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _statCard(
                          label: 'إجمالي العملاء',
                          value: '${_dashboardStats['totalClients'] ?? 0}',
                          icon: Icons.business,
                          color: Colors.blueGrey,
                        ),
                        _statCard(
                          label: 'عملاء نشطون',
                          value: '${_dashboardStats['activeClients'] ?? 0}',
                          icon: Icons.check_circle,
                          color: Colors.green,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // إحصائيات الأكواد
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _statCard(
                          label: 'إجمالي الأكواد',
                          value: '${_dashboardStats['totalCodes'] ?? 0}',
                          icon: Icons.vpn_key_sharp,
                          color: Colors.amber.shade800,
                        ),
                        _statCard(
                          label: 'أكواد متاحة',
                          value: '${_dashboardStats['availableCodes'] ?? 0}',
                          icon: Icons.lock_open,
                          color: Colors.deepOrange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    const Text(
                      'إدارة النظام',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
                    ),
                    const Divider(height: 20),

                    // قائمة الإدارة
                    _menuCard(
                      title: 'إدارة العملاء والشركات',
                      subtitle: 'مراجعة بيانات العملاء وحالة اشتراكاتهم.',
                      icon: Icons.people,
                      color: Colors.blue,
                      onTap: _manageClients,
                    ),
                    _menuCard(
                      title: 'توليد أكواد التفعيل',
                      subtitle: 'توليد أكواد جديدة بالخطط والصلاحيات المختلفة.',
                      icon: Icons.key,
                      color: Colors.green,
                      onTap: _generateActivationCodes,
                    ),
                    _menuCard(
                      title: 'قائمة الأكواد',
                      subtitle: 'عرض جميع الأكواد وحالتها (مستخدم/متاح/منتهي).',
                      icon: Icons.list_alt,
                      color: Colors.deepPurple,
                      onTap: _viewAllCodes,
                    ),
                    _menuCard(
                      title: 'السجلات والتقارير',
                      subtitle: 'مراجعة سجلات النظام وتقارير الأداء.',
                      icon: Icons.bar_chart,
                      color: Colors.red,
                      onTap: () {
                        // Implement navigation to logs/reports screen
                      },
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}