import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'dart:ui' as ui;

Future<void> runMigrations() async {
  print("🚀 بدء عملية Migration...");

  /// ======================
  /// Employee
  /// ======================
  final employee = ParseObject("Employee")
    ..set<String>("employee_id", "E001")
    ..set<String>("name", "Test Employee")
    ..set<String>("email", "test@example.com")
    ..set<String>("phone", "123456789")
    ..set<String>("password_hash", "hashed_password")
    ..set<num>("salary", 1000)
    ..set<List<dynamic>>("employee_debts", [])
    ..set<String>("lastLogin", DateTime.now().toIso8601String());
  await employee.save();

  /// ======================
  /// Products
  /// ======================
  final product = ParseObject("Products")
    ..set<String>("product_id", "P001")
    ..set<String>("name", "Test Product")
    ..set<String>("category", "Stationery")
    ..set<num>("price", 10.5)
    ..set<num>("stock", 50)
    ..set<String>("unit", "pcs")
    ..set<String>("last_updated", DateTime.now().toIso8601String());
  await product.save();

  /// ======================
  /// Subscribers
  /// ======================
  final subscriber = ParseObject("Subscribers")
    ..set<String>("subscriber_id", "S001")
    ..set<String>("name", "Test Subscriber")
    ..set<String>("phone", "987654321")
    ..set<String>("registration_date", DateTime.now().toIso8601String())
    ..set<String>("last_updated", DateTime.now().toIso8601String())
    ..set<String>("status", "active")
    ..set<num>("debts", 0)
    ..set<List<dynamic>>("history", []);
  await subscriber.save();

  /// ======================
  /// Financials
  /// ======================
  final financials = ParseObject("Financials")
    ..set<num>("totalRevenue", 0)
    ..set<num>("totalExpenses", 0)
    ..set<num>("profitLoss", 0);
  await financials.save();

  /// ======================
  /// Report
  /// ======================
  final report = ParseObject("Report")
    ..set<String>("report_id", "R001")
    ..set<String>("date", DateTime.now().toIso8601String())
    ..set<List<dynamic>>("sales", [])
    ..set<List<dynamic>>("expenses", []);
  await report.save();

  /// ======================
  /// Role
  /// ======================
  final role = ParseObject("Role")
    ..set<String>("roleId", "ADMIN")
    ..set<String>("name", "Administrator")
    ..set<List<dynamic>>("permissions", ["ALL"]);
  await role.save();

  /// ======================
  /// Settings
  /// ======================
  final settings = ParseObject("Settings")
    ..set<String>("appName", "Library Manager")
    ..set<String>("currency", "SDG")
    ..set<num>("taxRate", 0.15)
    ..set<bool>("discountsEnabled", true)
    ..set<Map<String, dynamic>>("subscriptionPrices", {"monthly": 100, "yearly": 1000});
  await settings.save();

  print("✅ Migration اكتملت بنجاح!");
}


