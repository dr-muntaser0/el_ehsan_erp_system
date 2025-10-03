// lib/screens/system_settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'dart:ui' as ui;

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  bool _isCodeSystemEnabled = true;
  bool _isLoading = true;
  List<ParseObject> _activationCodes = [];
  Map<String, dynamic> _systemStats = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    
    try {
      // تحميل الإعدادات
      await _loadSystemConfig();
      
      // تحميل أكواد التفعيل
      await _loadActivationCodes();
      
      // تحميل الإحصائيات
      await _loadSystemStats();
    } catch (e) {
      _showError('خطأ في تحميل الإعدادات: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSystemConfig() async {
    // جلب إعدادات النظام من Back4App
    final query = QueryBuilder<ParseObject>(ParseObject('AppConfig'))
      ..whereEqualTo('configKey', 'activationCodeSystem');
    
    final response = await query.query();
    
    if (response.success && response.results != null && response.results!.isNotEmpty) {
      final config = response.results!.first as ParseObject;
      setState(() {
        _isCodeSystemEnabled = config.get<bool>('isEnabled') ?? true;
      });
    } else {
      // إنشاء إعدادات افتراضية إذا لم تكن موجودة
      final config = ParseObject('AppConfig')
        ..set('configKey', 'activationCodeSystem')
        ..set('isEnabled', true)
        ..set('description', 'نظام أكواد التفعيل للعملاء');
      await config.save();
    }
  }

  Future<void> _loadActivationCodes() async {
    final query = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
      ..orderByDescending('createdAt');
    
    final response = await query.query();
    
    if (response.success && response.results != null) {
      setState(() {
        _activationCodes = response.results as List<ParseObject>;
      });
    }
  }

  Future<void> _loadSystemStats() async {
    try {
      // إحصائيات الأكواد
      final totalCodesQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..count();
      final totalCodesResponse = await totalCodesQuery.query();
      
      final usedCodesQuery = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
        ..whereEqualTo('isUsed', true)
        ..count();
      final usedCodesResponse = await usedCodesQuery.query();
      
      final activeClientsQuery = QueryBuilder<ParseObject>(ParseObject('TenantCompany'))
        ..whereEqualTo('isActive', true)
        ..count();
      final activeClientsResponse = await activeClientsQuery.query();

      setState(() {
        _systemStats = {
          'totalCodes': totalCodesResponse.count,
          'usedCodes': usedCodesResponse.count,
          'activeClients': activeClientsResponse.count,
          'availableCodes': (totalCodesResponse.count - usedCodesResponse.count),
        };
      });
    } catch (e) {
      debugPrint('خطأ في تحميل الإحصائيات: $e');
    }
  }

  Future<void> _toggleActivationCodeSystem(bool enable) async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('AppConfig'))
        ..whereEqualTo('configKey', 'activationCodeSystem');
      
      final response = await query.query();
      
      if (response.success && response.results != null && response.results!.isNotEmpty) {
        final config = response.results!.first as ParseObject;
        config.set('isEnabled', enable);
        await config.save();
        
        setState(() => _isCodeSystemEnabled = enable);
        _showSuccess('تم ${enable ? 'تفعيل' : 'تعطيل'} نظام أكواد التفعيل');
      }
    } catch (e) {
      _showError('خطأ في تحديث الإعدادات: $e');
    }
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(16, (index) => chars[random.nextInt(chars.length)])
        .join()
        .replaceAllMapped(RegExp(r'.{4}'), (match) => '${match.group(0)}-')
        .substring(0, 19); // XXXX-XXXX-XXXX-XXXX
  }

  Future<void> _generateActivationCodes() async {
    final countController = TextEditingController(text: '1');
    String selectedPlan = 'Basic';
    int validityDays = 365;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setStateDialog) => AlertDialog(
            title: const Text('توليد أكواد تفعيل'),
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
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedPlan,
                    decoration: const InputDecoration(
                      labelText: 'نوع الخطة',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Trial', child: Text('تجريبي (14 يوم)')),
                      DropdownMenuItem(value: 'Basic', child: Text('أساسي (شهر)')),
                      DropdownMenuItem(value: 'Pro', child: Text('احترافي (شهر)')),
                      DropdownMenuItem(value: 'Enterprise', child: Text('مؤسسي (شهر)')),
                    ],
                    onChanged: (value) => setStateDialog(() => selectedPlan = value!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: validityDays,
                    decoration: const InputDecoration(
                      labelText: 'صلاحية الكود',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 30, child: Text('30 يوم')),
                      DropdownMenuItem(value: 90, child: Text('90 يوم')),
                      DropdownMenuItem(value: 180, child: Text('180 يوم')),
                      DropdownMenuItem(value: 365, child: Text('سنة')),
                      DropdownMenuItem(value: -1, child: Text('غير محدود')),
                    ],
                    onChanged: (value) => setStateDialog(() => validityDays = value!),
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
                icon: const Icon(Icons.vpn_key),
                label: const Text('توليد'),
              ),
            ],
          ),
        ),
      ),
    );

    if (result == true) {
      final count = int.tryParse(countController.text) ?? 1;
      
      try {
        final codes = <ParseObject>[];
        for (int i = 0; i < count; i++) {
          final code = ParseObject('ActivationCodes')
            ..set('code', _generateCode())
            ..set('plan', selectedPlan)
            ..set('isUsed', false)
            ..set('validityDays', validityDays)
            ..set('expiresAt', validityDays > 0 
              ? DateTime.now().add(Duration(days: validityDays))
              : null)
            ..set('createdAt', DateTime.now());
          
          codes.add(code);
        }
        
        // 🚀 الحل البديل: الحفظ عبر حلقة لتجاوز خطأ ParseObject.saveAll
        ParseResponse? finalResponse;
        for (var code in codes) {
             finalResponse = await code.save();
             if (!finalResponse.success) {
                 break; // توقف عند أول خطأ
             }
        }
        
        // التحقق من نجاح عملية الحفظ
        if (finalResponse?.success ?? true) {
          _showSuccess('تم توليد $count كود بنجاح');
          _loadActivationCodes();
          _loadSystemStats();
        } else {
          _showError('خطأ في توليد الأكواد: ${finalResponse?.error?.message ?? 'غير معروف'}');
        }
      } catch (e) {
        _showError('خطأ في توليد الأكواد: $e');
      }
    }
  }

  Future<void> _showCodeDetails(ParseObject code) async {
    final codeString = code.get<String>('code') ?? '';
    final plan = code.get<String>('plan') ?? '';
    final isUsed = code.get<bool>('isUsed') ?? false;
    final usedBy = code.get<ParseObject>('usedBy');
    final usedAt = code.get<DateTime>('usedAt');
    final expiresAt = code.get<DateTime>('expiresAt');
    
    await showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تفاصيل الكود'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(
                  codeString,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: codeString));
                    _showSuccess('تم نسخ الكود');
                  },
                ),
                const Divider(),
                _detailRow('الخطة', plan),
                _detailRow('الحالة', isUsed ? 'مستخدم' : 'متاح'),
                if (expiresAt != null)
                  _detailRow('تاريخ الانتهاء', DateFormat('yyyy-MM-dd').format(expiresAt)),
                if (isUsed && usedAt != null)
                  _detailRow('تاريخ الاستخدام', DateFormat('yyyy-MM-dd HH:mm').format(usedAt)),
                if (isUsed && usedBy != null)
                  _detailRow('مستخدم من قبل', usedBy.get<String>('tenantName') ?? 'غير معروف'),
              ],
            ),
          ),
          actions: [
            if (!isUsed)
              TextButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await _deleteCode(code);
                },
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('حذف', style: TextStyle(color: Colors.red)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteCode(ParseObject code) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: const Text('هل أنت متأكد من حذف هذا الكود؟'),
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
        _showSuccess('تم حذف الكود');
        _loadActivationCodes();
        _loadSystemStats();
      } catch (e) {
        _showError('خطأ في الحذف: $e');
      }
    }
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
          title: const Text('إعدادات النظام والأمان'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadSettings,
            ),
          ],
        ),
        body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSettings,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // إحصائيات النظام
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إحصائيات النظام',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _statCard('إجمالي الأكواد', '${_systemStats['totalCodes'] ?? 0}', Icons.vpn_key, Colors.blue),
                              _statCard('الأكواد المستخدمة', '${_systemStats['usedCodes'] ?? 0}', Icons.check_circle, Colors.green),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _statCard('الأكواد المتاحة', '${_systemStats['availableCodes'] ?? 0}', Icons.inventory, Colors.orange),
                              _statCard('العملاء النشطين', '${_systemStats['activeClients'] ?? 0}', Icons.business, Colors.purple),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),

                  // تفعيل/تعطيل النظام
                  Card(
                    child: SwitchListTile(
                      title: const Text('نظام أكواد التفعيل'),
                      subtitle: const Text('إلزام العملاء بإدخال كود صالح عند التسجيل'),
                      value: _isCodeSystemEnabled,
                      onChanged: _toggleActivationCodeSystem,
                      secondary: const Icon(Icons.security),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // إدارة الأكواد
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.vpn_key, color: Colors.blue),
                          title: const Text('إدارة أكواد التفعيل'),
                          subtitle: Text('${_activationCodes.length} كود مسجل'),
                          trailing: ElevatedButton.icon(
                            onPressed: _generateActivationCodes,
                            icon: const Icon(Icons.add),
                            label: const Text('توليد أكواد'),
                          ),
                        ),
                        const Divider(height: 1),
                        if (_activationCodes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('لا توجد أكواد تفعيل'),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _activationCodes.length,
                            itemBuilder: (context, index) {
                              final code = _activationCodes[index];
                              final codeString = code.get<String>('code') ?? '';
                              final plan = code.get<String>('plan') ?? '';
                              final isUsed = code.get<bool>('isUsed') ?? false;
                              final expiresAt = code.get<DateTime>('expiresAt');
                              
                              return ListTile(
                                leading: Icon(
                                  isUsed ? Icons.check_circle : Icons.vpn_key,
                                  color: isUsed ? Colors.grey : Colors.green,
                                ),
                                title: Text(
                                  codeString,
                                  style: const TextStyle(fontFamily: 'monospace'),
                                ),
                                subtitle: Text('$plan • ${isUsed ? 'مستخدم' : 'متاح'}'),
                                trailing: expiresAt != null
                                  ? Text(
                                      DateFormat('yyyy-MM-dd').format(expiresAt),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: expiresAt.isBefore(DateTime.now())
                                          ? Colors.red
                                          : Colors.grey,
                                      ),
                                    )
                                  : null,
                                onTap: () => _showCodeDetails(code),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // خيارات متقدمة
                  Card(
                    child: ExpansionTile(
                      leading: const Icon(Icons.settings_applications),
                      title: const Text('خيارات متقدمة'),
                      children: [
                        ListTile(
                          leading: const Icon(Icons.backup, color: Colors.blue),
                          title: const Text('نسخ احتياطي للنظام'),
                          subtitle: const Text('إنشاء نسخة احتياطية من البيانات'),
                          onTap: () {
                            _showSuccess('جاري العمل على هذه الميزة');
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.cleaning_services, color: Colors.orange),
                          title: const Text('تنظيف الأكواد المنتهية'),
                          subtitle: const Text('حذف الأكواد غير المستخدمة والمنتهية'),
                          onTap: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => Directionality(
                                textDirection: ui.TextDirection.rtl,
                                child: AlertDialog(
                                  title: const Text('تنظيف الأكواد'),
                                  content: const Text('سيتم حذف جميع الأكواد المنتهية وغير المستخدمة. هل تريد المتابعة؟'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('إلغاء'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('تنظيف'),
                                    ),
                                  ],
                                ),
                              ),
                            );

                            if (confirm == true) {
                              try {
                                final query = QueryBuilder<ParseObject>(ParseObject('ActivationCodes'))
                                  ..whereEqualTo('isUsed', false)
                                  ..whereLessThan('expiresAt', DateTime.now());
                        
                                final response = await query.query();
                                if (response.success && response.results != null) {
                                  // استخدام عملية حذف جماعية إذا كانت متاحة في SDK أو تنفيذها في حلقة
                                  for (var obj in response.results!) {
                                    await (obj as ParseObject).delete();
                                  }

                                  _showSuccess('تم التنظيف بنجاح (${response.results!.length} كود)');
                                  _loadActivationCodes();
                                  _loadSystemStats();
                                }
                              } catch (e) {
                                _showError('خطأ في التنظيف: $e');
                              }
                            }
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.description, color: Colors.green),
                          title: const Text('تصدير الأكواد'),
                          subtitle: const Text('تصدير قائمة الأكواد إلى ملف CSV'),
                          onTap: () {
                            _showSuccess('جاري العمل على هذه الميزة');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        color: color.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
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
}