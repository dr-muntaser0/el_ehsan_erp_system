// lib/state/financial_state_manager.dart
import 'package:flutter/foundation.dart'; // 💡 ضروري لـ ChangeNotifier
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'package:intl/intl.dart';

// 🔑 التعديل الرئيسي: يجب أن يرث الكلاس من ChangeNotifier لاستخدامه مع Provider
class FinancialStateManager extends ChangeNotifier {
  // تم حذف نمط Singleton، حيث أن Provider هو من يدير إنشاء الكائن.

  // مُنسِّقات الأرقام باللغة العربية
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'ar', 
    symbol: ' جنيه',
    decimalDigits: 2,
  );
  final NumberFormat _decimalFormatter = NumberFormat.decimalPattern('ar');

  String _formatCurrency(double amount) => _currencyFormatter.format(amount).trim();
  String _formatNumberAsDecimal(num number) => _decimalFormatter.format(number);

  // 🛠️ تم تغيير الاسم من recordSale إلى addSale ليطابق الاستخدام في pos_screen.dart (حل جزئي لـ G76A9B1F6)
  Future<void> addSale({
    required double amount,
    required String customerName,
    required List<Map<String, dynamic>> items,
    String paymentMethod = 'نقدي',
    String? notes,
  }) async {
    try {
      final sale = ParseObject('Sales')
        ..set('totalAmount', amount)
        ..set('customerName', customerName)
        ..set('items', items)
        ..set('paymentMethod', paymentMethod)
        ..set('date', DateTime.now().toIso8601String())
        ..set('notes', notes ?? '');

      final response = await sale.save();
      
      if (response.success) {
        print('✅ تم تسجيل عملية البيع بنجاح: $amount جنيه');
        
        // تحديث المخزون للمنتجات المباعة
        await _updateInventoryAfterSale(items);

        // 💡 إشعار المستمعين بتغيير البيانات (إذا كانت الواجهة تستمع مباشرة)
        // إذا كنت تستخدم الدوال الـ get بشكل متكرر، قد لا تحتاجها هنا، ولكنها ممارسة جيدة
        // notifyListeners(); 
      } else {
        print('❌ فشل في تسجيل عملية البيع: ${response.error?.message}');
      }
    } catch (e) {
      print('❌ خطأ في تسجيل عملية البيع: $e');
      throw Exception('فشل في تسجيل عملية البيع: $e');
    }
  }

  // 🛠️ دالة لتحديث أو إضافة دين لمشترك (إضافة لحل خطأ G76A9B1F6 في pos_screen.dart)
  Future<void> updateDebts({
    required String subscriberId,
    required double amountChange, // قيمة التغيير (+ لإضافة دين، - لسداد دين)
  }) async {
    try {
      final subscriberQuery = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereEqualTo('objectId', subscriberId);

      final subscriberResponse = await subscriberQuery.query();
      
      if (subscriberResponse.success && subscriberResponse.results != null && subscriberResponse.results!.isNotEmpty) {
        final subscriber = subscriberResponse.results!.first;
        final currentDebt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
        
        // التأكد أن الدين لا يقل عن الصفر
        final newDebt = (currentDebt + amountChange).clamp(0.0, double.infinity); 
        
        subscriber.set('debts', newDebt);
        await subscriber.save();
        
        // 💡 إشعار المستمعين بتغيير البيانات (يجب إضافته إذا كان هناك واجهة تستمع لتحديث الديون)
        // notifyListeners(); 
        
      } else {
        print('❌ المشترك ذو الهوية $subscriberId غير موجود.');
        throw Exception('المشترك غير موجود');
      }
    } catch (e) {
      print('❌ خطأ في تحديث الديون: $e');
      throw Exception('فشل في تحديث الديون: $e');
    }
  }


  // ✅ تحديث المخزون بعد البيع (بقي كما هو)
  Future<void> _updateInventoryAfterSale(List<Map<String, dynamic>> items) async {
    try {
      for (final item in items) {
        final productId = item['productId'];
        final quantitySold = item['quantity'];
        
        if (productId != null && quantitySold != null) {
          final productQuery = QueryBuilder<ParseObject>(ParseObject('Products'))
            ..whereEqualTo('objectId', productId);

          final productResponse = await productQuery.query();
          
          if (productResponse.success && productResponse.results != null && productResponse.results!.isNotEmpty) {
            final product = productResponse.results!.first;
            final currentStock = product.get<num>('stock')?.toDouble() ?? 0;
            final newStock = currentStock - quantitySold;
            
            product.set('stock', newStock > 0 ? newStock : 0);
            await product.save();
            
            await _recordInventoryMovement(
              productId: productId,
              productName: product.get<String>('name') ?? '',
              type: 'بيع',
              quantity: -quantitySold,
              notes: 'بيع من خلال نظام النقاط',
            );
          }
        }
      }
    } catch (e) {
      print('❌ خطأ في تحديث المخزون: $e');
    }
  }

  // ✅ تسجيل حركة المخزون (بقي كما هو)
  Future<void> _recordInventoryMovement({
    required String productId,
    required String productName,
    required String type,
    required double quantity,
    String? notes,
  }) async {
    try {
      final movement = ParseObject('InventoryMovements')
        ..set('productId', productId)
        ..set('productName', productName)
        ..set('type', type)
        ..set('quantity', quantity)
        ..set('date', DateTime.now().toIso8601String())
        ..set('notes', notes ?? '');

      await movement.save();
    } catch (e) {
      print('❌ خطأ في تسجيل حركة المخزون: $e');
    }
  }

  // ✅ جلب إحصائيات المبيعات
  Future<Map<String, dynamic>> getSalesStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Sales'));
      
      // 💡 تصحيح خطأ التسمية في ParseServerSDK (حل خطأ G76A9B1F6)
      if (startDate != null && endDate != null) {
        query.whereGreaterThanOrEqualsTo('date', startDate.toIso8601String());
<<<<<<< HEAD
        query.whereLessThanOrEqualTo('date', endDate.toIso8601String());
=======
        query.whereLessThanOrEqualsTo('date', endDate.toIso8601String());
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
      }
      
      query.orderByDescending('date');

      final response = await query.query();
      
      if (response.success && response.results != null) {
        final sales = response.results!;
        double totalSales = 0.0;
        double todaySales = 0.0;
        int totalTransactions = sales.length;
        
        final today = DateTime.now();
        final todayStr = DateFormat('yyyy-MM-dd').format(today);

        for (final sale in sales) {
          final amount = sale.get<num>('totalAmount')?.toDouble() ?? 0.0;
          final dateStr = sale.get<String>('date');
          
          totalSales += amount;
          
          if (dateStr != null) {
            try {
              final saleDate = DateTime.parse(dateStr);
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
        return {
          'success': false,
          'error': response.error?.message ?? 'فشل في جلب بيانات المبيعات',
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
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات المبيعات: $e');
      return {
        'success': false,
        'error': 'خطأ في جلب إحصائيات المبيعات: $e',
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
  }

  // ✅ جلب إحصائيات المخزون (بقي كما هو)
  Future<Map<String, dynamic>> getInventoryStatistics() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Products'));
      final response = await query.query();
      
      if (response.success && response.results != null) {
        final products = response.results!;
        double totalInventoryValue = 0.0;
        int lowStockCount = 0;
        int outOfStockCount = 0;
        
        final lowStockProducts = <ParseObject>[];
        final outOfStockProducts = <ParseObject>[];

        for (final product in products) {
          final stock = product.get<num>('stock')?.toDouble() ?? 0.0;
          final buyPrice = product.get<num>('buyPrice')?.toDouble() ?? 0.0;
          final minStock = product.get<num>('minStock')?.toDouble() ?? 0.0;
          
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
          'lowStockProducts': lowStockProducts,
          'outOfStockProducts': outOfStockProducts,
        };
      } else {
        return {
          'success': false,
          'error': response.error?.message ?? 'فشل في جلب بيانات المخزون',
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
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات المخزون: $e');
      return {
        'success': false,
        'error': 'خطأ في جلب إحصائيات المخزون: $e',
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
  }

  // ✅ جلب إحصائيات الديون (بقي كما هو)
  Future<Map<String, dynamic>> getDebtsStatistics() async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereGreaterThan('debts', 0);
      
      final response = await query.query();
      
      if (response.success && response.results != null) {
        final subscribers = response.results!;
        double totalDebts = 0.0;
        
        for (final subscriber in subscribers) {
          totalDebts += subscriber.get<num>('debts')?.toDouble() ?? 0.0;
        }
        
        // فرز المشتركين حسب أكبر دين
        subscribers.sort((a, b) => (b.get<double>('debts') ?? 0.0).compareTo(a.get<double>('debts') ?? 0.0));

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
        return {
          'success': false,
          'error': response.error?.message ?? 'فشل في جلب بيانات الديون',
          'totalDebts': 0.0,
          'debtorsCount': 0,
          'averageDebt': 0.0,
          'formattedTotalDebts': _formatCurrency(0),
          'formattedDebtorsCount': _formatNumberAsDecimal(0),
          'topDebtors': [],
        };
      }
    } catch (e) {
      print('❌ خطأ في جلب إحصائيات الديون: $e');
      return {
        'success': false,
        'error': 'خطأ في جلب إحصائيات الديون: $e',
        'totalDebts': 0.0,
        'debtorsCount': 0,
        'averageDebt': 0.0,
        'formattedTotalDebts': _formatCurrency(0),
        'formattedDebtorsCount': _formatNumberAsDecimal(0),
        'topDebtors': [],
      };
    }
  }

  // ✅ تسجيل سداد دين (بقي كما هو)
  Future<void> recordDebtPayment({
    required String subscriberId,
    required double amount,
    required String paymentMethod,
    String? notes,
  }) async {
    try {
      final subscriberQuery = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereEqualTo('objectId', subscriberId);

      final subscriberResponse = await subscriberQuery.query();
      
      if (subscriberResponse.success && subscriberResponse.results != null && subscriberResponse.results!.isNotEmpty) {
        final subscriber = subscriberResponse.results!.first;
        final currentDebt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
        final newDebt = currentDebt - amount;
        
        subscriber.set('debts', newDebt > 0 ? newDebt : 0);
        await subscriber.save();
        
        // تسجيل عملية السداد
        final payment = ParseObject('DebtPayments')
          ..set('subscriberId', subscriberId)
          ..set('subscriberName', subscriber.get<String>('name') ?? '')
          ..set('amount', amount)
          ..set('paymentMethod', paymentMethod)
          ..set('previousDebt', currentDebt)
          ..set('newDebt', newDebt > 0 ? newDebt : 0)
          ..set('date', DateTime.now().toIso8601String())
          ..set('notes', notes ?? '');

        await payment.save();
        
        print('✅ تم تسجيل سداد الدين بنجاح: $amount جنيه للمشترك ${subscriber.get<String>('name')}');
        // notifyListeners(); // إشعار المستمعين بتغيير البيانات
      } else {
        throw Exception('المشترك غير موجود');
      }
    } catch (e) {
      print('❌ خطأ في تسجيل سداد الدين: $e');
      throw Exception('فشل في تسجيل سداد الدين: $e');
    }
  }

  // ✅ جلب تقرير مالي شامل (بقي كما هو)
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

  // ✅ دالة لتهيئة البيانات (إذا لزم الأمر) (بقي كما هو)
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