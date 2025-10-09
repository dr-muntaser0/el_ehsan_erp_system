import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

class FinancialReportsScreen extends StatefulWidget {
  const FinancialReportsScreen({super.key});

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen>
    with SingleTickerProviderStateMixin {
  
  late TabController _tabController;
  bool isLoading = true;
  
  // بيانات المبيعات
  List<ParseObject> sales = [];
  double totalSales = 0.0;
  double todaySales = 0.0;
  double monthSales = 0.0;
  
  // بيانات المخزون
  List<ParseObject> products = [];
  double totalInventoryValue = 0.0;
  double totalPurchases = 0.0;
  
  // بيانات الديون
  List<ParseObject> subscribers = [];
  double totalDebts = 0.0;
  
  // فترة التقرير
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  // مُنسِّقات الأرقام باللغة العربية (لضمان الأرقام الهندية)
  late final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'ar', 
    symbol: ' جنيه', // تنسيق العملة مع الأرقام العربية
    decimalDigits: 2,
  );
  late final NumberFormat _percentageFormatter = NumberFormat('##0.0%', 'ar');
  late final NumberFormat _decimalFormatter = NumberFormat.decimalPattern('ar');
  
  String _formatCurrency(double amount) => _currencyFormatter.format(amount).trim();
  String _formatPercentage(double value) => _percentageFormatter.format(value / 100);
  String _formatNumberAsDecimal(num number) => _decimalFormatter.format(number);


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      await Future.wait([
        _loadSalesData(),
        _loadInventoryData(),
        _loadDebtsData(),
      ]);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

Future<void> _loadSalesData() async {
  // استخدم أساليب QueryBuilder المناسبة لـ parse_server_sdk
  final query = QueryBuilder<ParseObject>(ParseObject('Sales'))
    ..whereGreaterThanOrEqualsTo('date', _startDate.toIso8601String())
    ..whereLessThanOrEqualTo('date', _endDate.toIso8601String())
    ..orderByDescending('date');

  final response = await query.query();
  if (response.success && response.results != null) {
    sales = List<ParseObject>.from(response.results!);
    _calculateSalesMetrics();
  } else {
    sales = [];
    if (response.error != null) {
      debugPrint('Parse query error: ${response.error!.message}');
    }
  }
}


  Future<void> _loadInventoryData() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Products'));
    final response = await query.query();
    
    if (response.success && response.results != null) {
      products = List<ParseObject>.from(response.results!);
      _calculateInventoryMetrics();
    }
  }

  Future<void> _loadDebtsData() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
      ..whereGreaterThan('debts', 0);
    
    final response = await query.query();
    if (response.success && response.results != null) {
      subscribers = List<ParseObject>.from(response.results!);
      _calculateDebtsMetrics();
    }
  }

  void _calculateSalesMetrics() {
    totalSales = 0.0;
    todaySales = 0.0;
    monthSales = 0.0;
    
    final today = DateTime.now();
    // استخدام locale 'ar' لتنسيق التاريخ أيضاً
    final todayStr = DateFormat('yyyy-MM-dd', 'ar').format(today); 
    final monthStart = DateTime(today.year, today.month, 1);
    
    for (final sale in sales) {
      // FIX 1: تحسين استرجاع الرقم من Parse
      final amount = sale.get<num>('totalAmount')?.toDouble() ?? 0.0;
      final dateStr = sale.get<String>('date');
      
      totalSales += amount;
      
      if (dateStr != null) {
        try {
          final saleDate = DateTime.parse(dateStr);
          
          // مبيعات اليوم
          if (DateFormat('yyyy-MM-dd', 'ar').format(saleDate) == todayStr) {
            todaySales += amount;
          }
          
          // مبيعات الشهر
          if (saleDate.isAfter(monthStart.subtract(const Duration(days: 1)))) {
            monthSales += amount;
          }
        } catch (_) {}
      }
    }
  }

  void _calculateInventoryMetrics() {
    totalInventoryValue = 0.0;
    totalPurchases = 0.0;
    
    for (final product in products) {
      // FIX 1: تحسين استرجاع الرقم من Parse
      final stock = product.get<num>('stock')?.toDouble() ?? 0.0;
      final buyPrice = product.get<num>('buyPrice')?.toDouble() ?? 0.0;
      
      totalInventoryValue += stock * buyPrice;
      
      // حساب المشتريات من تاريخ المخزون
      final stockHistory = product.get<List<dynamic>>('stockHistory') ?? [];
      for (final record in stockHistory) {
        if (record['type'] == 'purchase') {
          // هذا الجزء كان آمناً بالفعل، مع تعديل بسيط
          final cost = (record['cost'] is num) ? (record['cost'] as num).toDouble() : (record['cost'] as double? ?? 0.0);
          totalPurchases += cost;
        }
      }
    }
  }

  void _calculateDebtsMetrics() {
    totalDebts = 0.0;
    for (final subscriber in subscribers) {
      // FIX 1: تحسين استرجاع الرقم من Parse
      totalDebts += subscriber.get<num>('debts')?.toDouble() ?? 0.0;
    }
    // فرز المشتركين حسب أكبر دين للعرض في التقرير
    subscribers.sort((a, b) => (b.get<double>('debts') ?? 0.0).compareTo(a.get<double>('debts') ?? 0.0));
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      locale: const Locale('ar', 'SA'),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
  textDirection: ui.TextDirection.rtl,
      
      child: Scaffold(
        appBar: AppBar(
          title: const Text('التقارير المالية'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.date_range),
              onPressed: _selectDateRange,
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadData,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'الملخص'),
              Tab(icon: Icon(Icons.point_of_sale), text: 'المبيعات'),
              Tab(icon: Icon(Icons.inventory), text: 'المخزون'),
              Tab(icon: Icon(Icons.account_balance), text: 'الديون'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // فترة التقرير
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.teal[50],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.teal),
                        const SizedBox(width: 8),
                        Text(
                          // FIX: استخدام ar للتاريخ أيضاً
                          'من ${DateFormat('yyyy-MM-dd', 'ar').format(_startDate)} إلى ${DateFormat('yyyy-MM-dd', 'ar').format(_endDate)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSummaryTab(),
                        _buildSalesTab(),
                        _buildInventoryTab(),
                        _buildDebtsTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSummaryTab() {
    final profit = totalSales - totalPurchases;
    final profitMargin = totalSales > 0 ? (profit / totalSales) * 100 : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الملخص المالي',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.teal,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // بطاقات الملخص
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _buildSummaryCard(
                'إجمالي المبيعات',
                _formatCurrency(totalSales), // FIX 2: استخدام المنسق الجديد
                Icons.point_of_sale,
                Colors.green,
              ),
              _buildSummaryCard(
                'مبيعات اليوم',
                _formatCurrency(todaySales), // FIX 2
                Icons.today,
                Colors.blue,
              ),
              _buildSummaryCard(
                'مبيعات الشهر',
                _formatCurrency(monthSales), // FIX 2
                Icons.calendar_month,
                Colors.orange,
              ),
              _buildSummaryCard(
                'إجمالي الديون',
                _formatCurrency(totalDebts), // FIX 2
                Icons.account_balance,
                Colors.red,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // تحليل الأرباح
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تحليل الأرباح',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildProfitRow('إجمالي المبيعات', totalSales, Colors.green),
                  _buildProfitRow('إجمالي المشتريات', totalPurchases, Colors.orange),
                  const Divider(),
                  _buildProfitRow('صافي الربح', profit, profit >= 0 ? Colors.green : Colors.red),
                  _buildProfitRow('هامش الربح', profitMargin, Colors.blue, isPercentage: true),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // قيمة المخزون
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تحليل المخزون',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildProfitRow('إجمالي قيمة المخزون', totalInventoryValue, Colors.purple),
                  // استخدام مُنسِّق للأرقام العادية أيضاً
                  _buildInventoryRow('عدد المنتجات', '${_formatNumberAsDecimal(products.length)} منتج'), 
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesTab() {
    // تجميع المبيعات حسب اليوم
    final Map<String, double> dailySales = {};
    final Map<String, int> dailyTransactions = {};
    
    for (final sale in sales) {
      final dateStr = sale.get<String>('date');
      // FIX 1: تحسين استرجاع الرقم من Parse
      final amount = sale.get<num>('totalAmount')?.toDouble() ?? 0.0;
      
      if (dateStr != null) {
        try {
          final date = DateTime.parse(dateStr);
          // FIX: استخدام ar لتنسيق مفتاح اليوم
          final dayKey = DateFormat('yyyy-MM-dd', 'ar').format(date); 
          
          dailySales[dayKey] = (dailySales[dayKey] ?? 0.0) + amount;
          dailyTransactions[dayKey] = (dailyTransactions[dayKey] ?? 0) + 1;
        } catch (_) {}
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تفاصيل المبيعات',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.teal,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // إحصائيات المبيعات
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.receipt, size: 32, color: Colors.blue),
                        const SizedBox(height: 8),
                        // FIX 2: استخدام المنسق
                        Text(_formatNumberAsDecimal(sales.length), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const Text('إجمالي الفواتير'),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.trending_up, size: 32, color: Colors.green),
                        const SizedBox(height: 8),
                        Text(
                          // FIX 2: استخدام المنسق
                          sales.isEmpty ? _formatNumberAsDecimal(0) : _formatCurrency(totalSales / sales.length), 
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const Text('متوسط الفاتورة'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // المبيعات اليومية
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'المبيعات اليومية',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (dailySales.isEmpty)
                    const Center(child: Text('لا توجد مبيعات في الفترة المحددة'))
                  else
                    ...dailySales.entries.map((entry) {
                      final transactions = dailyTransactions[entry.key] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.key),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  // FIX 2: استخدام المنسق
                                  _formatCurrency(entry.value),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  // FIX 2: استخدام المنسق
                                  '${_formatNumberAsDecimal(transactions)} فاتورة',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryTab() {
    // تجميع المنتجات حسب الفئة
    final Map<String, List<ParseObject>> categorizedProducts = {};
    final Map<String, double> categoryValues = {};
    
    for (final product in products) {
      final category = product.get<String>('category') ?? 'غير محدد';
      // FIX 1: تحسين استرجاع الرقم من Parse
      final stock = product.get<num>('stock')?.toDouble() ?? 0.0;
      final buyPrice = product.get<num>('buyPrice')?.toDouble() ?? 0.0;
      
      if (!categorizedProducts.containsKey(category)) {
        categorizedProducts[category] = [];
        categoryValues[category] = 0.0;
      }
      
      categorizedProducts[category]!.add(product);
      categoryValues[category] = categoryValues[category]! + (stock * buyPrice);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تقرير المخزون',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.teal,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // ملخص المخزون
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ملخص المخزون',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  // FIX 2: استخدام المنسق
                  _buildInventoryRow('إجمالي المنتجات', '${_formatNumberAsDecimal(products.length)} منتج'),
                  _buildInventoryRow('إجمالي قيمة المخزون', _formatCurrency(totalInventoryValue)),
                  _buildInventoryRow('إجمالي المشتريات', _formatCurrency(totalPurchases)),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // المخزون حسب الفئة
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'المخزون حسب الفئة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...categoryValues.entries.map((entry) {
                    final productCount = categorizedProducts[entry.key]?.length ?? 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                // FIX 2: استخدام المنسق
                                '${_formatNumberAsDecimal(productCount)} منتج',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          Text(
                            // FIX 2: استخدام المنسق
                            _formatCurrency(entry.value),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // المنتجات قليلة المخزون
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'المنتجات قليلة المخزون',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...products.where((p) {
                    // FIX 1: تحسين استرجاع الرقم من Parse
                    final stock = p.get<num>('stock')?.toDouble() ?? 0.0;
                    final minStock = p.get<num>('minStock')?.toDouble() ?? 0.0;
                    return stock <= minStock;
                  }).map((product) {
                    final name = product.get<String>('name') ?? '';
                    // FIX 1: تحسين استرجاع الرقم من Parse
                    final stock = product.get<num>('stock')?.toDouble() ?? 0.0;
                    final minStock = product.get<num>('minStock')?.toDouble() ?? 0.0;
                    final unit = product.get<String>('unit') ?? 'قطعة';
                    
                    return ListTile(
                      leading: Icon(
                        Icons.warning,
                        color: stock <= 0 ? Colors.red : Colors.orange,
                      ),
                      title: Text(name),
                      // FIX 2: استخدام المنسق
                      subtitle: Text('الحد الأدنى: ${_formatNumberAsDecimal(minStock)} $unit'),
                      trailing: Text(
                        // FIX 2: استخدام المنسق
                        '${_formatNumberAsDecimal(stock)} $unit',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: stock <= 0 ? Colors.red : Colors.orange,
                        ),
                      ),
                    );
                  }),
                  if (!products.any((p) => (p.get<num>('stock')?.toDouble() ?? 0.0) <= (p.get<num>('minStock')?.toDouble() ?? 0.0)))
                    const Center(child: Text('جميع المنتجات متوفرة بكميات كافية')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDebtsTab() {
    final totalSubscribers = subscribers.length;
    final averageDebt = totalSubscribers > 0 ? totalDebts / totalSubscribers : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تقرير الديون',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.teal,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // ملخص الديون
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _buildSummaryCard(
                'إجمالي الديون',
                _formatCurrency(totalDebts), // FIX 2: استخدام المنسق
                Icons.account_balance,
                Colors.red,
              ),
              _buildSummaryCard(
                'المدينون',
                // FIX 2: استخدام المنسق
                '${_formatNumberAsDecimal(totalSubscribers)} مشترك',
                Icons.people,
                Colors.orange,
              ),
              _buildSummaryCard(
                'متوسط الدين',
                _formatCurrency(averageDebt), // FIX 2
                Icons.calculate,
                Colors.blue,
              ),
              _buildSummaryCard(
                'نسبة الديون',
                // FIX 2: استخدام المنسق للنسبة المئوية
                _formatPercentage(totalSales > 0 ? (totalDebts / totalSales) * 100 : 0.0),
                Icons.percent,
                Colors.purple,
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // أكبر المدينين
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'أكبر المدينين',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (subscribers.isEmpty)
                    const Center(child: Text('لا توجد ديون مسجلة'))
                  else
                    ...subscribers.take(10).map((subscriber) {
                      final name = subscriber.get<String>('name') ?? '';
                      // FIX 1: تحسين استرجاع الرقم من Parse
                      final debt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
                      final phone = subscriber.get<String>('phone') ?? '';
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.withOpacity(0.1),
                          child: const Icon(Icons.person, color: Colors.red),
                        ),
                        title: Text(name),
                        subtitle: Text(phone),
                        trailing: Text(
                          // FIX 2: استخدام المنسق
                          _formatCurrency(debt),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfitRow(String label, double value, Color color, {bool isPercentage = false, bool isInteger = false}) {
    String formattedValue;

    if (isInteger) {
      // FIX 2: استخدام المنسق للأرقام العادية
      formattedValue = _decimalFormatter.format(value.toInt());
    } else if (isPercentage) {
      // FIX 2: استخدام المنسق للنسبة المئوية
      formattedValue = _formatPercentage(value);
    } else {
      // FIX 2: استخدام المنسق للعملة
      formattedValue = _formatCurrency(value);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            formattedValue,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
        ],
      ),
    );
  }
}
