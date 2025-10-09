// lib/screens/data_overview_screen.dart

import 'package:flutter/material.dart';
// ملاحظة: تم استبدال 'package:supabase_flutter/supabase_flutter.dart' بـ Parse Server
import 'package:parse_server_sdk/parse_server_sdk.dart'; 
import 'package:provider/provider.dart'; // 🔑 إضافة Provider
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
  bool _isLoadingOther = true; // لتتبع تحميل بيانات المشتركين والمنتجات
  int subscribersCount = 0;
  int productsCount = 0;
  String? error;
    
  ParseUser? _currentAdmin; 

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
    // التأكد من جلب المستخدم الحالي أولاً
    _currentAdmin = await ParseUser.currentUser();
    
    if (mounted) {
        if (_currentAdmin != null) {
            // 🔑 طلب جلب البيانات المالية من المدير الموحد لمرة واحدة فقط
            // listen: false يعني أننا لا نريد إعادة بناء الواجهة من هنا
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

  // 🔑 دالة لجلب عدد الكائنات في صنف معين وربطها بالـ Tenant Admin
  Future<int> _fetchCount(String className) async {
    // يجب أن تكون الدالة قادرة على التعامل مع _currentAdmin إذا كان لا يزال null
    if (_currentAdmin == null) return 0;
    
    final query = QueryBuilder<ParseObject>(ParseObject(className))
      ..whereEqualTo('tenantAdmin', _currentAdmin) 
      ..count(); 
        
    final response = await query.query();
    if (response.success) {
      return response.count;
    }
    return 0;
  }

  // 🔑 دالة جديدة لجمع منطق التحميل المحلي (غير المالي)
  Future<void> _loadLocalCounts() async {
    if (_currentAdmin == null) return; 

    setState(() {
      _isLoadingOther = true;
      error = null;
    });

    try {
      // جلب أعداد المنتجات والمشتركين
      subscribersCount = await _fetchCount('Subscribers'); 
      productsCount = await _fetchCount('Products');
        
    } catch (e) {
      // إسناد الخطأ المحلي هنا، وخطأ المدير المالي يتم التعامل معه في Consumer
      error = e.toString();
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
        
        // حالة التحميل الكلية = تحميل المحليات OR تحميل المالية
        final bool overallLoading = _isLoadingOther || financialState.isLoading;

        // تحديد الخطأ الأهم للعرض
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
                                // عرض الخطأ الموحد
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
                              // البطاقات المحلية
                              _card('إجمالي المشتركين', '$subscribersCount', Icons.people, Colors.blue.shade700),
                              const SizedBox(height: 10),
                              _card('إجمالي المنتجات', '$productsCount', Icons.inventory_2, Colors.indigo.shade700),
                              const SizedBox(height: 10),
                              
                              // 🔑 استخدام البيانات الموحدة من FinancialStateManager
                              _card('عدد فواتير المبيعات', '${financialState.salesCount}', Icons.receipt_long, Colors.green.shade700),
                              const SizedBox(height: 10),
                              _card('إجمالي المبيعات (موحد)', _currencyFormatter.format(financialState.totalSales), Icons.monetization_on, Colors.orange.shade700),
                              
                              const SizedBox(height: 20),
                              const Divider(thickness: 1),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'معرف المدير الحالي (Tenant ID): ${_currentAdmin?.objectId ?? 'غير محدد'}',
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
