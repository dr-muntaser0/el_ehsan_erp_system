// lib/state/financial_state_manager.dart
import 'package:flutter/foundation.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';

class FinancialStateManager extends ChangeNotifier {
  // البيانات المالية
  int _salesCount = 0;
  double _totalSales = 0.0;
  double _totalPurchases = 0.0;
  double _totalExpenses = 0.0;
  double _totalDebts = 0.0;
  double _totalProfit = 0.0;
  
  // حالة التحميل
  bool _isLoading = false;
  String? _error;
  
  // آخر تحديث
  DateTime? _lastUpdate;
  
  // Getters
  int get salesCount => _salesCount;
  double get totalSales => _totalSales;
  double get totalPurchases => _totalPurchases;
  double get totalExpenses => _totalExpenses;
  double get totalDebts => _totalDebts;
  double get totalProfit => _totalProfit;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastUpdate => _lastUpdate;
  
  // صافي الربح (المبيعات - المشتريات - المصروفات)
  double get netProfit => _totalSales - _totalPurchases - _totalExpenses;
  
  /// تحميل البيانات المالية الموحدة
  Future<void> loadFinancialOverview() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      
      if (currentUser == null) {
        throw Exception('المستخدم غير مسجل الدخول');
      }
      
      // جلب البيانات بشكل متوازي
      await Future.wait([
        _loadSalesData(currentUser),
        _loadPurchasesData(currentUser),
        _loadExpensesData(currentUser),
        _loadDebtsData(currentUser),
      ]);
      
      _lastUpdate = DateTime.now();
      _error = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('خطأ في تحميل البيانات المالية: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// تحميل بيانات المبيعات
  Future<void> _loadSalesData(ParseUser user) async {
    try {
      // عدد فواتير المبيعات
      final countQuery = QueryBuilder<ParseObject>(ParseObject('Sales'))
        ..whereEqualTo('tenantAdmin', user)
        ..count();
      
      final countResponse = await countQuery.query();
      _salesCount = countResponse.success ? countResponse.count : 0;
      
      // إجمالي المبيعات
      final sumQuery = QueryBuilder<ParseObject>(ParseObject('Sales'))
        ..whereEqualTo('tenantAdmin', user);
      
      final sumResponse = await sumQuery.query();
      
      if (sumResponse.success && sumResponse.results != null) {
        _totalSales = 0.0;
        for (var sale in sumResponse.results!) {
          final amount = (sale as ParseObject).get<num>('totalAmount')?.toDouble() ?? 0.0;
          _totalSales += amount;
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات المبيعات: $e');
    }
  }
  
  /// تحميل بيانات المشتريات
  Future<void> _loadPurchasesData(ParseUser user) async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Purchases'))
        ..whereEqualTo('tenantAdmin', user);
      
      final response = await query.query();
      
      if (response.success && response.results != null) {
        _totalPurchases = 0.0;
        for (var purchase in response.results!) {
          final amount = (purchase as ParseObject).get<num>('totalAmount')?.toDouble() ?? 0.0;
          _totalPurchases += amount;
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات المشتريات: $e');
    }
  }
  
  /// تحميل بيانات المصروفات
  Future<void> _loadExpensesData(ParseUser user) async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Expenses'))
        ..whereEqualTo('tenantAdmin', user);
      
      final response = await query.query();
      
      if (response.success && response.results != null) {
        _totalExpenses = 0.0;
        for (var expense in response.results!) {
          final amount = (expense as ParseObject).get<num>('amount')?.toDouble() ?? 0.0;
          _totalExpenses += amount;
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات المصروفات: $e');
    }
  }
  
  /// تحميل إجمالي الديون
  Future<void> _loadDebtsData(ParseUser user) async {
    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereEqualTo('tenantAdmin', user);
      
      final response = await query.query();
      
      if (response.success && response.results != null) {
        _totalDebts = 0.0;
        for (var subscriber in response.results!) {
          final debt = (subscriber as ParseObject).get<num>('debts')?.toDouble() ?? 0.0;
          _totalDebts += debt;
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات الديون: $e');
    }
  }
  
  /// إضافة مبيعات جديدة (يتم استدعاؤها بعد كل عملية بيع)
  void addSale(double amount) {
    _salesCount++;
    _totalSales += amount;
    notifyListeners();
  }
  
  /// تحديث الديون
  void updateDebts(double newDebt) {
    _totalDebts += newDebt;
    notifyListeners();
  }
  
  /// إعادة التعيين
  void reset() {
    _salesCount = 0;
    _totalSales = 0.0;
    _totalPurchases = 0.0;
    _totalExpenses = 0.0;
    _totalDebts = 0.0;
    _totalProfit = 0.0;
    _isLoading = false;
    _error = null;
    _lastUpdate = null;
    notifyListeners();
  }
}