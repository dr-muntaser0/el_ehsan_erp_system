import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 🔑 استخدام Supabase
import 'package:provider/provider.dart';
import 'dart:ui' as ui;
import 'package:intl/intl.dart';

// 🔑 استيراد مدير الحالة المالية (يجب أن يكون موجوداً في المسار المحدد)
import '../state/financial_state_manager.dart'; 

class DataOverviewScreen extends StatefulWidget {
  const DataOverviewScreen({super.key});

  @override
  State<DataOverviewScreen> createState() => _DataOverviewScreenState();
}

class _DataOverviewScreenState extends State<DataOverviewScreen> {
  // المتغيرات المحلية (خاصة بعدد المشتركين والمنتجات)
  bool _isLoadingOther = true;
  int subscribersCount = 0;
  int productsCount = 0;
  String? error;
    
  // 🔑 كائن Supabase Client جاهز للاستخدام
  final SupabaseClient _supabase = Supabase.instance.client;
  String? _currentTenantId; // 🔑 معرف المستخدم الحالي (Tenant ID)

  // مُنسّق العملة
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'ar', 
    symbol: ' جنيه',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _initAndLoadOverview();
  }
    
  Future<void> _initAndLoadOverview() async {
    // 🔑 جلب معرف المستخدم الحالي (UID) من Supabase Auth
    final user = _supabase.auth.currentUser;
    _currentTenantId = user?.id; // نعتبر أن UID هو Tenant ID

    if (mounted) {
        if (_currentTenantId != null) {
            // 🔑 طلب جلب البيانات المالية من المدير الموحد لمرة واحدة فقط
            Provider.of<FinancialStateManager>(context, listen: false).loadFinancialOverview();
            
            // جلب أعداد المشتركين والمنتجات بشكل محلي
            await _loadLocalCounts(); 
        } else {
            setState(() {
                _isLoadingOther = false;
                error = 'يرجى تسجيل الدخول لعرض ملخص البيانات.';
            });
        }
    }
  }

  // 🔑 دالة لجلب عدد الصفوف في جدول معين وربطها بالـ Tenant ID
  Future<int> _fetchCount(String tableName) async {
    if (_currentTenantId == null) return 0;
    
    try {
      // 🔑 استخدام Supabase API لجلب العدد
      final response = await _supabase
        .from(tableName)
        .select('id', const FetchOptions(count: CountOption.exact)) // تحديد جلب العدد الدقيق
        // 🔑 تصفية بناءً على عمود tenant_id
        .eq('tenant_id', _currentTenantId!) 
        .limit(1)
        .execute();

      if (response.error != null) {
        throw Exception(response.error!.message);
      }

      // Supabase يرجع العدد في response.count
      return response.count ?? 0;
    } catch (e) {
      // إرسال رسالة خطأ واضحة
      throw Exception('فشل جلب عدد $tableName: ${e.toString()}');
    }
  }

  // 🔑 دالة جديدة لجمع منطق التحميل المحلي (غير المالي)
  Future<void> _loadLocalCounts() async {
    if (_currentTenantId == null) return; 

    setState(() {
      _isLoadingOther = true;
      error = null;
    });

    try {
      // 🔑 جلب أعداد المنتجات والمشتركين
      // ملاحظة: نفترض أن أسماء الجداول في Supabase هي 'Subscribers' و 'Products'
      subscribersCount = await _fetchCount('Subscribers'); 
      productsCount = await _fetchCount('Products');
        
    } catch (e) {
      error = e.toString().contains('Exception:') ? e.toString().split('Exception: ')[1] : e.toString();
    } finally {
      setState(() {
        _isLoadingOther = false;
      });
    }
  }
  
  // دالة بناء بطاقة ملخص البيانات
  Widget _card(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), 
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                Text(
                  title, 
                  style: TextStyle(
                    fontWeight: FontWeight.w600, 
                    color: Colors.grey.shade700,
                    fontSize: 16
                  )
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22, 
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ]
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🔑 نستخدم Consumer للاستماع إلى تحديثات FinancialStateManager
    return Consumer<FinancialStateManager>(
      builder: (context, financialState, child) {
        
        final bool overallLoading = _isLoadingOther || financialState.isLoading;
        final String? displayError = error ?? financialState.error;

        return Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(title: const Text('ملخص البيانات الشامل')),
            body: overallLoading
                ? const Center(child: CircularProgressIndicator())
                : displayError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 50),
                              const SizedBox(height: 10),
                              Text(
                                'خطأ: ${displayError}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red, fontSize: 16),
                              ),
                              const SizedBox(height: 20),
                              // زر إعادة المحاولة يقوم بتحميل كلتا المجموعتين من البيانات
                              ElevatedButton.icon(
                                onPressed: () {
                                    _loadLocalCounts();
                                    financialState.loadFinancialOverview();
                                },
                                icon: const Icon(Icons.refresh),
                                label: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        // 🔑 عند السحب للتحديث، نحدث كلتا المجموعتين من البيانات
                        onRefresh: () async {
                            await _loadLocalCounts();
                            await financialState.loadFinancialOverview();
                        },
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // البطاقات المحلية (المشتركين والمنتجات)
                              _card('إجمالي المشتركين', '$subscribersCount', Icons.people, Colors.blue.shade700),
                              const SizedBox(height: 10),
                              _card('إجمالي المنتجات', '$productsCount', Icons.inventory_2, Colors.indigo.shade700),
                              const SizedBox(height: 10),
                              
                              // 🔑 استخدام البيانات الموحدة من FinancialStateManager (المبيعات)
                              _card('عدد فواتير المبيعات', '${financialState.salesCount}', Icons.receipt_long, Colors.green.shade700),
                              const SizedBox(height: 10),
                              // يتم تنسيق قيمة المبيعات بالجنيه
                              _card('إجمالي المبيعات (موحد)', _currencyFormatter.format(financialState.totalSales), Icons.monetization_on, Colors.orange.shade700),
                              
                              const SizedBox(height: 20),
                              const Divider(thickness: 1),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  // يعرض معرف المستخدم الحالي (Tenant ID)
                                  'معرف المدير الحالي (Tenant ID): ${_currentTenantId ?? 'غير محدد'}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
        );
      },
    );
  }
}
