// lib/utils/migrations.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:ui' as ui;

// 🔑 تهيئة Supabase Client
final supabase = Supabase.instance.client;

Future<void> runMigrations() async {
  print("🚀 بدء عملية Data Seeding لـ Supabase...");

  try {
    /// ======================\n
    /// Employee (استبدال ParseObject بـ Map و Insert)
    /// ======================\n
    final employeeData = {
      "employee_id": "E001",
      "name": "Test Employee",
      "email": "test@example.com",
      "phone": "123456789",
      "password_hash": "hashed_password",
      "salary": 1000,
      "employee_debts": <dynamic>[],
      "lastLogin": DateTime.now().toIso8601String(),
    };
    await supabase.from("Employee").insert(employeeData);
    print("✅ تم إدراج سجل Employee بنجاح.");

    /// ======================\n
    /// Products
    /// ======================\n
    final productData = {
      "product_id": "P001",
      "name": "Test Product",
      "category": "Stationery",
      "price": 10.5,
      "stock": 50,
      "unit": "pcs",
      "last_updated": DateTime.now().toIso8601String(),
    };
    await supabase.from("Products").insert(productData);
    print("✅ تم إدراج سجل Products بنجاح.");

    /// ======================\n
    /// Subscribers
    /// ======================\n
    final subscriberData = {
      "subscriber_id": "S001",
      "name": "Test Subscriber",
      "subscription_plan": "Monthly",
      "subscription_date": DateTime.now().toIso8601String(),
      "last_updated": DateTime.now().toIso8601String(),
      "status": "active",
      "debts": 0,
      "history": <dynamic>[],
    };
    await supabase.from("Subscribers").insert(subscriberData);
    print("✅ تم إدراج سجل Subscribers بنجاح.");


    /// ======================\n
    /// Financials
    /// ======================\n
    final financialsData = {
      "totalRevenue": 0,
      "totalExpenses": 0,
      "profitLoss": 0,
    };
    await supabase.from("Financials").insert(financialsData);
    print("✅ تم إدراج سجل Financials بنجاح.");

    /// ======================\n
    /// Report
    /// ======================\n
    final reportData = {
      "report_id": "R001",
      "date": DateTime.now().toIso8601String(),
      "sales": <dynamic>[],
      "expenses": <dynamic>[],
    };
    await supabase.from("Report").insert(reportData);
    print("✅ تم إدراج سجل Report بنجاح.");

    /// ======================\n
    /// Role
    /// ======================\n
    final roleData = {
      "roleId": "ADMIN",
      "name": "Administrator",
      "permissions": ["ALL"],
    };
    await supabase.from("Role").insert(roleData);
    print("✅ تم إدراج سجل Role بنجاح.");

    /// ======================\n
    /// Settings
    /// ======================\n
    final settingsData = {
      "appName": "Library Manager",
      "currency": "SDG",
      "taxRate": 15,
      "minStockAlert": 10,
    };
    await supabase.from("Settings").insert(settingsData);
    print("✅ تم إدراج سجل Settings بنجاح.");

    print("✅ اكتمال عملية Data Seeding لـ Supabase بنجاح.");

  } catch (e) {
    print("❌ فشل عملية Data Seeding لـ Supabase: $e");
    // يمكن هنا إضافة معالجة للـ Rollback إذا كانت هناك حاجة لها
    rethrow;
  }
}
