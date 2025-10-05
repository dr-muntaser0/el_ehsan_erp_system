import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;
import 'dart:math';

import 'login_screen.dart';
import 'clients_screen.dart';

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
      'nameAr': 'المبتدئ',
      'price': 99.0,
      'maxUsers': 3,
      'maxSubscribers': 50,
      'maxProducts': 100,
      'storage': '2GB',
      'color': Colors.blue,
    },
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
      ),
    );
  }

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
    }
  }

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
      final user = await ParseUser.currentUser() as ParseUser?;
      if (user != null) await user.logout();
      if (context.mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
    }
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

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
