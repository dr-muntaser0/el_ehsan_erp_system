import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

/// ======================
/// TransactionHistory
/// ======================
class TransactionHistory {
  final String transactionId;
  final String type;
  final String? productId;
  final String date;
  final double amount;
  final String? endDate;
  final bool? isPaid;
  final String? notes;

  TransactionHistory({
    required this.transactionId,
    required this.type,
    this.productId,
    required this.date,
    required this.amount,
    this.endDate,
    this.isPaid,
    this.notes,
  });

  factory TransactionHistory.fromJson(Map<String, dynamic> json) {
    return TransactionHistory(
      transactionId: json['transaction_id'] ?? '',
      type: json['type'] ?? '',
      productId: json['product_id'],
      date: json['date'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      endDate: json['end_date'],
      isPaid: json['is_paid'],
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'transaction_id': transactionId,
      'type': type,
      'product_id': productId,
      'date': date,
      'amount': amount,
      'end_date': endDate,
      'is_paid': isPaid,
      'notes': notes,
    };
  }
}

/// ======================
/// Subscriber
/// ======================
class Subscriber extends ParseObject implements ParseCloneable {
  static const String keyTableName = 'Subscribers';
  Subscriber() : super(keyTableName);
  Subscriber.clone() : this();

  @override
  Subscriber clone(Map<String, dynamic> map) =>
      Subscriber.clone()..fromJson(map);

  static const String keySubscriberId = 'subscriber_id';
  static const String keyName = 'name';
  static const String keyPhone = 'phone';
  static const String keyRegistrationDate = 'registration_date';
  static const String keyLastUpdated = 'last_updated';
  static const String keyStatus = 'status';
  static const String keyDebts = 'debts';
  static const String keyHistory = 'history';
  static const String keyEndDate = 'end_date';

  String? get subscriberId => get<String>(keySubscriberId);
  String? get name => get<String>(keyName);
  String? get phone => get<String>(keyPhone);
  String? get registrationDate => get<String>(keyRegistrationDate);
  String? get lastUpdated => get<String>(keyLastUpdated);
  String? get status => get<String>(keyStatus);
  double? get debts => get<double>(keyDebts);
  DateTime? get endDate => get<DateTime>(keyEndDate);

  List<TransactionHistory> get history {
    final raw = get<List<dynamic>>(keyHistory);
    if (raw == null) return [];
    return raw.map((h) => TransactionHistory.fromJson(Map<String, dynamic>.from(h))).toList();
  }

  set subscriberId(String? value) => set<String?>(keySubscriberId, value);
  set name(String? value) => set<String?>(keyName, value);
  set phone(String? value) => set<String?>(keyPhone, value);
  set registrationDate(String? value) => set<String?>(keyRegistrationDate, value);
  set lastUpdated(String? value) => set<String?>(keyLastUpdated, value);
  set status(String? value) => set<String?>(keyStatus, value);
  set debts(double? value) => set<double?>(keyDebts, value);
  set endDate(DateTime? value) => set<DateTime?>(keyEndDate, value);
  set history(List<TransactionHistory>? list) {
    if (list != null) {
      set<List<dynamic>>(keyHistory, list.map((h) => h.toJson()).toList());
    }
  }

  factory Subscriber.fromJson(Map<String, dynamic> json) {
    return Subscriber()
      ..subscriberId = json['subscriber_id']
      ..name = json['name']
      ..phone = json['phone']
      ..registrationDate = json['registration_date']
      ..lastUpdated = json['last_updated']
      ..status = json['status']
      ..debts = (json['debts'] ?? 0).toDouble()
      ..endDate = json['end_date'] != null ? DateTime.tryParse(json['end_date']) : null
      ..history = (json['history'] as List? ?? [])
          .map((h) => TransactionHistory.fromJson(Map<String, dynamic>.from(h)))
          .toList();
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'subscriber_id': subscriberId,
      'name': name,
      'phone': phone,
      'registration_date': registrationDate,
      'last_updated': lastUpdated,
      'status': status,
      'debts': debts,
      'end_date': endDate?.toIso8601String(),
      'history': history.map((h) => h.toJson()).toList(),
    });
    return json;
  }
}

/// ======================
/// Employee
/// ======================
class Employee extends ParseObject implements ParseCloneable {
  static const String keyTableName = 'Employees';
  Employee() : super(keyTableName);
  Employee.clone() : this();

  @override
  Employee clone(Map<String, dynamic> map) =>
      Employee.clone()..fromJson(map);

  static const String keyName = 'name';
  static const String keyPhone = 'phone';
  static const String keyRole = 'role';
  static const String keyEmail = 'email';

  String? get name => get<String>(keyName);
  String? get phone => get<String>(keyPhone);
  String? get role => get<String>(keyRole);
  String? get email => get<String>(keyEmail);

  set name(String? value) => set<String?>(keyName, value);
  set phone(String? value) => set<String?>(keyPhone, value);
  set role(String? value) => set<String?>(keyRole, value);
  set email(String? value) => set<String?>(keyEmail, value);

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee()
      ..name = json['name']
      ..phone = json['phone']
      ..role = json['role']
      ..email = json['email'];
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'name': name,
      'phone': phone,
      'role': role,
      'email': email,
    });
    return json;
  }
}

/// ======================
/// Product
/// ======================
class Product extends ParseObject implements ParseCloneable {
  static const String keyTableName = 'Products';
  Product() : super(keyTableName);
  Product.clone() : this();

  @override
  Product clone(Map<String, dynamic> map) => Product.clone()..fromJson(map);

  static const String keyProductId = 'product_id';
  static const String keyName = 'name';
  static const String keyCategory = 'category';
  static const String keyPrice = 'price';
  static const String keyStock = 'stock';
  static const String keyUnit = 'unit';
  static const String keyLastUpdated = 'last_updated';

  String? get productId => get<String>(keyProductId);
  String? get name => get<String>(keyName);
  String? get category => get<String>(keyCategory);
  double? get price => get<double>(keyPrice);
  int? get stock => get<int>(keyStock);
  String? get unit => get<String>(keyUnit);
  String? get lastUpdated => get<String>(keyLastUpdated);

  set productId(String? value) => set<String?>(keyProductId, value);
  set name(String? value) => set<String?>(keyName, value);
  set category(String? value) => set<String?>(keyCategory, value);
  set price(double? value) => set<double?>(keyPrice, value);
  set stock(int? value) => set<int?>(keyStock, value);
  set unit(String? value) => set<String?>(keyUnit, value);
  set lastUpdated(String? value) => set<String?>(keyLastUpdated, value);

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product()
      ..productId = json['product_id']
      ..name = json['name']
      ..category = json['category']
      ..price = (json['price'] ?? 0).toDouble()
      ..stock = json['stock']
      ..unit = json['unit']
      ..lastUpdated = json['last_updated'];
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'product_id': productId,
      'name': name,
      'category': category,
      'price': price,
      'stock': stock,
      'unit': unit,
      'last_updated': lastUpdated,
    });
    return json;
  }
}

/// ======================
/// Role
/// ======================
class Role extends ParseObject implements ParseCloneable {
  Role() : super('Role');
  Role.clone() : this();
  
  @override
  Role clone(Map<String, dynamic> map) => Role.clone()..fromJson(map);

  static const String keyRoleId = 'roleId';
  static const String keyName = 'name';
  static const String keyPermissions = 'permissions';

  String? get roleId => get<String>(keyRoleId);
  String? get name => get<String>(keyName);
  List<String>? get permissions => get<List<String>>(keyPermissions);

  set roleId(String? value) => set<String?>(keyRoleId, value);
  set name(String? value) => set<String?>(keyName, value);
  set permissions(List<String>? value) => set<List<String>?>(keyPermissions, value);

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role()
      ..roleId = json['roleId']
      ..name = json['name']
      ..permissions = (json['permissions'] as List? ?? []).cast<String>();
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'roleId': roleId,
      'name': name,
      'permissions': permissions,
    });
    return json;
  }
}

/// ======================
/// Settings
/// ======================
class Settings extends ParseObject implements ParseCloneable {
  Settings() : super('Settings');
  Settings.clone() : this();
  
  @override
  Settings clone(Map<String, dynamic> map) => Settings.clone()..fromJson(map);

  static const String keyAppName = 'appName';
  static const String keyCurrency = 'currency';
  static const String keyTaxRate = 'taxRate';
  static const String keyDiscountsEnabled = 'discountsEnabled';
  static const String keySubscriptionPrices = 'subscriptionPrices';

  String? get appName => get<String>(keyAppName);
  String? get currency => get<String>(keyCurrency);
  double? get taxRate => get<double>(keyTaxRate);
  bool? get discountsEnabled => get<bool>(keyDiscountsEnabled);
  Map<String, dynamic>? get subscriptionPrices =>
      get<Map<String, dynamic>>(keySubscriptionPrices);

  set appName(String? value) => set<String?>(keyAppName, value);
  set currency(String? value) => set<String?>(keyCurrency, value);
  set taxRate(double? value) => set<double?>(keyTaxRate, value);
  set discountsEnabled(bool? value) => set<bool?>(keyDiscountsEnabled, value);
  set subscriptionPrices(Map<String, dynamic>? value) =>
      set<Map<String, dynamic>?>(keySubscriptionPrices, value);

  factory Settings.fromJson(Map<String, dynamic> json) {
    return Settings()
      ..appName = json['appName']
      ..currency = json['currency']
      ..taxRate = (json['taxRate'] ?? 0).toDouble()
      ..discountsEnabled = json['discountsEnabled']
      ..subscriptionPrices = json['subscriptionPrices'];
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'appName': appName,
      'currency': currency,
      'taxRate': taxRate,
      'discountsEnabled': discountsEnabled,
      'subscriptionPrices': subscriptionPrices,
    });
    return json;
  }
}

/// ======================
/// Financials Classes
/// ======================
class Expense {
  final String expenseId;
  final String description;
  final double amount;

  Expense({required this.expenseId, required this.description, required this.amount});

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      expenseId: json['expense_id'] ?? '',
      description: json['description'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() =>
      {'expense_id': expenseId, 'description': description, 'amount': amount};
}

class SalesRecord {
  final String transactionId;
  final String type;
  final double amount;

  SalesRecord({required this.transactionId, required this.type, required this.amount});

  factory SalesRecord.fromJson(Map<String, dynamic> json) {
    return SalesRecord(
      transactionId: json['transaction_id'] ?? '',
      type: json['type'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() =>
      {'transaction_id': transactionId, 'type': type, 'amount': amount};
}

class Report {
  final String reportId;
  final String date;
  final List<SalesRecord> sales;
  final List<Expense> expenses;

  Report({required this.reportId, required this.date, required this.sales, required this.expenses});

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      reportId: json['report_id'] ?? '',
      date: json['date'] ?? '',
      sales: (json['sales'] as List<dynamic>?)
              ?.map((s) => SalesRecord.fromJson(Map<String, dynamic>.from(s)))
              .toList() ??
          [],
      expenses: (json['expenses'] as List<dynamic>?)
              ?.map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'report_id': reportId,
        'date': date,
        'sales': sales.map((s) => s.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };
}

class Financials extends ParseObject implements ParseCloneable {
  static const String keyTableName = 'Financials';

  Financials() : super(keyTableName);
  Financials.clone() : this();
  
  @override
  Financials clone(Map<String, dynamic> map) =>
      Financials.clone()..fromJson(map);

  static const String keyTotalRevenue = 'totalRevenue';
  static const String keyTotalExpenses = 'totalExpenses';
  static const String keyProfitLoss = 'profitLoss';
  static const String keyReports = 'reports';

  double? get totalRevenue => get<double>(keyTotalRevenue);
  double? get totalExpenses => get<double>(keyTotalExpenses);
  double? get profitLoss => get<double>(keyProfitLoss);

  List<Report> get reports {
    final raw = get<List<dynamic>>(keyReports);
    if (raw == null) return [];
    return raw.map((r) => Report.fromJson(Map<String, dynamic>.from(r))).toList();
  }

  set totalRevenue(double? value) => set<double?>(keyTotalRevenue, value);
  set totalExpenses(double? value) => set<double?>(keyTotalExpenses, value);
  set profitLoss(double? value) => set<double?>(keyProfitLoss, value);
  set reports(List<Report>? list) {
    if (list != null) {
      set<List<dynamic>>(keyReports, list.map((r) => r.toJson()).toList());
    }
  }

  factory Financials.fromJson(Map<String, dynamic> json) {
    return Financials()
      ..totalRevenue = (json['totalRevenue'] ?? 0).toDouble()
      ..totalExpenses = (json['totalExpenses'] ?? 0).toDouble()
      ..profitLoss = (json['profitLoss'] ?? 0).toDouble()
      ..reports = (json['reports'] as List<dynamic>?)
              ?.map((r) => Report.fromJson(Map<String, dynamic>.from(r)))
              .toList() ??
          [];
  }

  @override
  Map<String, dynamic> toJson({bool full = false, bool forApiRQ = false}) {
    final json = super.toJson(full: full, forApiRQ: forApiRQ);
    json.addAll({
      'totalRevenue': totalRevenue,
      'totalExpenses': totalExpenses,
      'profitLoss': profitLoss,
      'reports': reports.map((r) => r.toJson()).toList(),
    });
    return json;
  }
}


