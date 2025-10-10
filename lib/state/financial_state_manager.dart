// lib/state/financial_state_manager.dart
import 'package:flutter/foundation.dart';
// 🔄 استبدال Parse Server SDK بـ Supabase
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class FinancialStateManager extends ChangeNotifier {
  // 🔑 تهيئة Supabase Client
  final SupabaseClient supabase = Supabase.instance.client;

  // مُنسِّقات الأرقام باللغة العربية
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'ar',
    symbol: ' جنيه',
    decimalDigits: 2,
  );
  final NumberFormat _decimalFormatter = NumberFormat.decimalPattern('ar');

  String _formatCurrency(double amount) => _currencyFormatter.format(amount).trim();
  String _formatNumberAsDecimal(num number) => _decimalFormatter.format(number);

  // 🔄 Supabase: تسجيل عملية بيع جديدة (Insert)
  Future<void> addSale({
    required double amount,
    required String customerName,
    required List<Map<String, dynamic>> items,
    String paymentMethod = 'نقدي',
    String? notes,
  }) async {
    try {
      // 🛠️ يتم إعداد البيانات كـ Map لإدراجها
      final saleData = {
        'totalAmount': amount, // يُفضل استخدام snake_case في Supabase: 'total_amount'
        'customerName': customerName, // 'customer_name'
        'items': items,
        'paymentMethod': paymentMethod, // 'payment_method'
        'date': DateTime.now().toIso8601String(),
        'notes': notes ?? '',
      };

      final response = await supabase
          .from('Sales') // اسم الجدول
          .insert(saleData);

      // ⚠️ Supabase لا تعيد الـ response object مباشرة كما في Parse، بل تطرح Exception عند الفشل
      // إذا لم يتم طرح خطأ، فإن العملية تعتبر ناجحة
      print('✅ تم تسجيل عملية البيع بنجاح: $amount جنيه');

      // تحديث المخزون للمنتجات المباعة
      await _updateInventoryAfterSale(items);

    } catch (e) {
      print('❌ خطأ في تسجيل عملية البيع (Supabase): $e');
      throw Exception('فشل في تسجيل عملية البيع: $e');
    }
  }

  // 🔄 Supabase: تحديث أو إضافة دين لمشترك (Select ثم Update)
  Future<void> updateDebts({
    required String subscriberId,
    required double amountChange, // قيمة التغيير (+ لإضافة دين، - لسداد دين)
  }) async {
    try {
      // 1. جلب المشترك الحالي
      final response = await supabase
          .from('Subscribers')
          .select('debts')
          .eq('id', subscriberId) // استخدام 'id' بدلاً من 'objectId'
          .limit(1);

      if (response.isNotEmpty) {
        final subscriber = response.first as Map<String, dynamic>;
        final currentDebt = subscriber['debts']?.toDouble() ?? 0.0;

        // التأكد أن الدين لا يقل عن الصفر
        final newDebt = (currentDebt + amountChange).clamp(0.0, double.infinity);

        // 2. تحديث قيمة الدين
        await supabase
            .from('Subscribers')
            .update({'debts': newDebt})
            .eq('id', subscriberId);

      } else {
        print('❌ المشترك ذو الهوية $subscriberId غير موجود.');
        throw Exception('المشترك غير موجود');
      }
    } catch (e) {
      print('❌ خطأ في تحديث الديون (Supabase): $e');
      throw Exception('فشل في تحديث الديون: $e');
    }
  }

  // 🔄 Supabase: تحديث المخزون بعد البيع (Select ثم Update)
  Future<void> _updateInventoryAfterSale(List<Map<String, dynamic>> items) async {
    try {
      for (final item in items) {
        final productId = item['productId'];
        final quantitySold = item['quantity'];

        if (productId != null && quantitySold != null) {
          // 1. جلب المنتج الحالي
          final response = await supabase
              .from('Products')
              .select('stock, name, buyPrice, minStock')
              .eq('id', productId) // استخدام 'id'
              .limit(1);

          if (response.isNotEmpty) {
            final product = response.first as Map<String, dynamic>;
            final currentStock = product['stock']?.toDouble() ?? 0.0;
            final productName = product['name'] ?? '';
            final newStock = currentStock - quantitySold;

            // 2. تحديث المخزون
            await supabase
                .from('Products')
                .update({'stock': newStock > 0 ? newStock : 0})
                .eq('id', productId);

            await _recordInventoryMovement(
              productId: productId,
              productName: productName,
              type: 'بيع',
              quantity: -quantitySold,
              notes: 'بيع من خلال نظام النقاط',
            );
          }
        }
      }
    } catch (e) {
      print('❌ خطأ في تحديث المخزون (Supabase): $e');
    }
  }

  // 🔄 Supabase: تسجيل حركة المخزون (Insert)
  Future<void> _recordInventoryMovement({
    required String productId,
    required String productName,
    required String type,
    required double quantity,
    String? notes,
  }) async {
    try {
      final movementData = {
        'productId': productId, // 'product_id'
        'productName': productName, // 'product_name'
        'type': type,
        'quantity': quantity,
        'date': DateTime.now().toIso8601String(),
        'notes': notes ?? '',
      };

      await supabase
          .from('InventoryMovements')
          .insert(movementData);
    } catch (e) {
      print('❌ خطأ في تسجيل حركة المخزون (Supabase): $e');
    }
  }

  // 🔄 Supabase: جلب إحصائيات المبيعات (Select مع فلترة زمنية)
  Future<Map<String, dynamic>> getSalesStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = supabase
          .from('Sales')
          .select('totalAmount, date'); // جلب الأعمدة المطلوبة

      // 💡 تطبيق الفلترة الزمنية باستخدام `gte` و `lte`
      if (startDate != null) {
        query = query.gte('date', startDate.toIso8601String());
      }
      if (endDate != null) {
        // يتم استخدام تاريخ النهاية مع نهاية اليوم إذا لم يكن محددًا بدقة
        query = query.lte('date', endDate?.toIso8601String() ?? DateTime.now().toIso8601String());
      }

      query = query.order('date', ascending: false);

      final response = await query;

      if (response.isNotEmpty) {
        final sales = response;
        double totalSales = 0.0;
        double todaySales = 0.0;
        int totalTransactions = sales.length;

        final today = DateTime.now();
        final todayStr = DateFormat('yyyy-MM-dd').format(today);

        for (final sale in sales) {
          final amount = sale['totalAmount']?.toDouble() ?? 0.0;
          final dateStr = sale['date'];

          totalSales += amount;

          if (dateStr != null) {
            try {
              final saleDate = DateTime.parse(dateStr as String);
              if (DateFormat('yyyy-MM-dd').format(saleDate) == todayStr) {
                todaySales += amount;
              }
            } catch (_) {}
          }
        }

        final averageSale = totalTransactions > 0 ? totalSales / totalTransactions : 0.0;

        return {
          'success': true,
          'totalSales': totalSales,
          'todaySales': todaySales,
          'totalTransactions': totalTransactions,
          'averageSale': averageSale,
          'formattedTotalSales': _formatCurrency(totalSales),
          'formattedTodaySales': _formatCurrency(todaySales),
          'formattedAverageSale': _formatCurrency(averageSale),
          'salesCount': _formatNumberAsDecimal(totalTransactions),
        };
      } else {
        return _getEmptySalesStats(error: 'لا توجد بيانات مبيعات');
      }
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات المبيعات (Supabase): $e');
      return _getEmptySalesStats(error: 'خطأ في جلب إحصائيات المبيعات: $e');
    }
  }

  Map<String, dynamic> _getEmptySalesStats({String? error}) {
    return {
      'success': error == null,
      'error': error ?? 'فشل في جلب البيانات',
      'totalSales': 0.0,
      'todaySales': 0.0,
      'totalTransactions': 0,
      'averageSale': 0.0,
      'formattedTotalSales': _formatCurrency(0),
      'formattedTodaySales': _formatCurrency(0),
      'formattedAverageSale': _formatCurrency(0),
      'salesCount': _formatNumberAsDecimal(0),
    };
  }


  // 🔄 Supabase: جلب إحصائيات المخزون (Select)
  Future<Map<String, dynamic>> getInventoryStatistics() async {
    try {
      final response = await supabase
          .from('Products')
          .select('stock, buyPrice, minStock, name'); // جلب كل المنتجات

      if (response.isNotEmpty) {
        final products = response;
        double totalInventoryValue = 0.0;
        int lowStockCount = 0;
        int outOfStockCount = 0;

        final lowStockProducts = <Map<String, dynamic>>[];
        final outOfStockProducts = <Map<String, dynamic>>[];

        for (final product in products) {
          final stock = product['stock']?.toDouble() ?? 0.0;
          final buyPrice = product['buyPrice']?.toDouble() ?? 0.0;
          final minStock = product['minStock']?.toDouble() ?? 0.0;

          totalInventoryValue += stock * buyPrice;

          if (stock <= 0) {
            outOfStockCount++;
            outOfStockProducts.add(product);
          } else if (stock <= minStock) {
            lowStockCount++;
            lowStockProducts.add(product);
          }
        }

        return {
          'success': true,
          'totalProducts': products.length,
          'totalInventoryValue': totalInventoryValue,
          'lowStockCount': lowStockCount,
          'outOfStockCount': outOfStockCount,
          'formattedInventoryValue': _formatCurrency(totalInventoryValue),
          'formattedProductCount': _formatNumberAsDecimal(products.length),
          // ⚠️ يجب تعديل هذا الجزء في الواجهة لاستقبال List<Map> بدلاً من List<ParseObject>
          'lowStockProducts': lowStockProducts,
          'outOfStockProducts': outOfStockProducts,
        };
      } else {
        return _getEmptyInventoryStats(error: 'لا توجد بيانات مخزون');
      }
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات المخزون (Supabase): $e');
      return _getEmptyInventoryStats(error: 'خطأ في جلب إحصائيات المخزون: $e');
    }
  }

  Map<String, dynamic> _getEmptyInventoryStats({String? error}) {
    return {
      'success': error == null,
      'error': error ?? 'فشل في جلب البيانات',
      'totalProducts': 0,
      'totalInventoryValue': 0.0,
      'lowStockCount': 0,
      'outOfStockCount': 0,
      'formattedInventoryValue': _formatCurrency(0),
      'formattedProductCount': _formatNumberAsDecimal(0),
      'lowStockProducts': [],
      'outOfStockProducts': [],
    };
  }

  // 🔄 Supabase: جلب إحصائيات الديون (Select مع فلترة)
  Future<Map<String, dynamic>> getDebtsStatistics() async {
    try {
      final response = await supabase
          .from('Subscribers')
          .select('id, name, debts')
          .gt('debts', 0); // المشتركون الذين عليهم دين أكبر من 0

      if (response.isNotEmpty) {
        final subscribers = response;
        double totalDebts = 0.0;

        for (final subscriber in subscribers) {
          totalDebts += subscriber['debts']?.toDouble() ?? 0.0;
        }

        // فرز المشتركين حسب أكبر دين
        subscribers.sort((a, b) => (b['debts'] as num? ?? 0.0).compareTo(a['debts'] as num? ?? 0.0));

        // ⚠️ يتم إرجاع قائمة Map بدلاً من List<ParseObject>
        final topDebtors = subscribers.take(10).toList();

        return {
          'success': true,
          'totalDebts': totalDebts,
          'debtorsCount': subscribers.length,
          'averageDebt': subscribers.isNotEmpty ? totalDebts / subscribers.length : 0.0,
          'formattedTotalDebts': _formatCurrency(totalDebts),
          'formattedDebtorsCount': _formatNumberAsDecimal(subscribers.length),
          'topDebtors': topDebtors,
        };
      } else {
        return _getEmptyDebtsStats(error: 'لا توجد ديون مسجلة');
      }
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات الديون (Supabase): $e');
      return _getEmptyDebtsStats(error: 'خطأ في جلب إحصائيات الديون: $e');
    }
  }

  Map<String, dynamic> _getEmptyDebtsStats({String? error}) {
     return {
      'success': error == null,
      'error': error ?? 'فشل في جلب البيانات',
      'totalDebts': 0.0,
      'debtorsCount': 0,
      'averageDebt': 0.0,
      'formattedTotalDebts': _formatCurrency(0),
      'formattedDebtorsCount': _formatNumberAsDecimal(0),
      'topDebtors': [],
    };
  }

  // 🔄 Supabase: تسجيل سداد دين (Select و Update ثم Insert)
  Future<void> recordDebtPayment({
    required String subscriberId,
    required double amount,
    required String paymentMethod,
    String? notes,
  }) async {
    try {
      // 1. جلب المشترك الحالي
      final subscriberResponse = await supabase
          .from('Subscribers')
          .select('name, debts')
          .eq('id', subscriberId)
          .limit(1);

      if (subscriberResponse.isNotEmpty) {
        final subscriber = subscriberResponse.first as Map<String, dynamic>;
        final currentDebt = subscriber['debts']?.toDouble() ?? 0.0;
        final newDebt = (currentDebt - amount).clamp(0.0, double.infinity);

        // 2. تحديث الدين
        await supabase
            .from('Subscribers')
            .update({'debts': newDebt})
            .eq('id', subscriberId);

        // 3. تسجيل عملية السداد
        final paymentData = {
          'subscriberId': subscriberId, // 'subscriber_id'
          'subscriberName': subscriber['name'] ?? '', // 'subscriber_name'
          'amount': amount,
          'paymentMethod': paymentMethod, // 'payment_method'
          'previousDebt': currentDebt, // 'previous_debt'
          'newDebt': newDebt, // 'new_debt'
          'date': DateTime.now().toIso8601String(),
          'notes': notes ?? '',
        };

        await supabase
            .from('DebtPayments')
            .insert(paymentData);

        print('✅ تم تسجيل سداد الدين بنجاح: $amount جنيه للمشترك ${subscriber['name']}');
      } else {
        throw Exception('المشترك غير موجود');
      }
    } catch (e) {
      print('❌ خطأ في تسجيل سداد الدين (Supabase): $e');
      throw Exception('فشل في تسجيل سداد الدين: $e');
    }
  }

  // ✅ جلب تقرير مالي شامل (يعتمد على الدوال المحولة أعلاه)
  Future<Map<String, dynamic>> getComprehensiveFinancialReport({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final salesStats = await getSalesStatistics(startDate: startDate, endDate: endDate);
      final inventoryStats = await getInventoryStatistics();
      final debtsStats = await getDebtsStatistics();

      // حساب الأرباح (مبيعات - مشتريات)
      final totalSales = salesStats['totalSales'] as double;
      final totalPurchases = 0.0; // يمكن إضافة دالة لجلب المشتريات
      final profit = totalSales - totalPurchases;
      final profitMargin = totalSales > 0 ? (profit / totalSales) * 100 : 0.0;

      return {
        'success': true,
        'sales': salesStats,
        'inventory': inventoryStats,
        'debts': debtsStats,
        'profit': {
          'totalProfit': profit,
          'profitMargin': profitMargin,
          'formattedTotalProfit': _formatCurrency(profit),
          'formattedProfitMargin': '${profitMargin.toStringAsFixed(2)}%',
        },
        'summary': {
          'totalRevenue': totalSales,
          'totalAssets': inventoryStats['totalInventoryValue'] as double,
          'totalLiabilities': debtsStats['totalDebts'] as double,
          'formattedTotalRevenue': _formatCurrency(totalSales),
          'formattedTotalAssets': _formatCurrency(inventoryStats['totalInventoryValue'] as double),
          'formattedTotalLiabilities': _formatCurrency(debtsStats['totalDebts'] as double),
        },
      };
    } catch (e) {
      print('❌ خطأ في جلب التقرير المالي الشامل: $e');
      return {
        'success': false,
        'error': 'خطأ في جلب التقرير المالي الشامل: $e',
      };
    }
  }

  // ✅ دالة لتهيئة البيانات (إذا لزم الأمر)
  Future<void> initialize() async {
    try {
      print('🚀 جاري تهيئة مدير الحالة المالية...');
      // يمكن إضافة أي تهيئة مطلوبة هنا
      print('✅ تم تهيئة مدير الحالة المالية بنجاح');
    } catch (e) {
      print('❌ خطأ في تهيئة مدير الحالة المالية: $e');
    }
  }
}
