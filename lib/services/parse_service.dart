// lib/services/supabase_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

// استيراد الموديلات
import '../models/employee.dart';
import '../models/subscriber.dart';
import '../models/product.dart';
import '../models/financials.dart';
import '../models/settings.dart';
import '../models/role.dart';

class SupabaseService {
  final SupabaseClient client = Supabase.instance.client;

  // --- المستخدمين (Authentication & Employee Data) ---

  /// تسجيل الدخول
  Future<AuthResponse> login(String email, String password) async {
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  /// جلب موظف عن طريق البريد الإلكتروني
  Future<Employee?> getEmployeeByEmail(String email) async {
    final response = await client
        .from('employees')
        .select()
        .eq('email', email)
        .maybeSingle();

    if (response == null) return null;
    return Employee.fromMap(response);
  }

  // --- الإعدادات (Settings) ---

  Future<Settings?> getSettings() async {
    final response = await client.from('settings').select().limit(1).maybeSingle();
    if (response == null) return null;
    return Settings.fromMap(response);
  }

  Future<void> updateSettings(Settings settings) async {
    await client.from('settings').update({
      'app_name': settings.appName,
      'currency': settings.currency,
      'tax_rate': settings.taxRate,
      'discounts_enabled': settings.discountsEnabled,
      'subscription_prices': settings.subscriptionPrices,
    }).eq('id', settings.id);
  }

  // --- المشتركين (Subscribers) ---

  Future<List<Subscriber>> getSubscribers() async {
    final response = await client.from('subscribers').select();

    return (response as List<dynamic>)
        .map((e) => Subscriber.fromMap(e))
        .toList();
  }

  Future<void> addSubscriber(Subscriber subscriber) async {
    await client.from('subscribers').insert({
      'name': subscriber.name,
      'phone': subscriber.phone,
      'status': subscriber.status,
      'debts': subscriber.debts,
      'registration_date': subscriber.registrationDate?.toIso8601String(),
      'history': subscriber.history.map((h) => h.toJson()).toList(),
    });
  }

  Future<void> updateSubscriber(Subscriber subscriber) async {
    await client.from('subscribers').update({
      'name': subscriber.name,
      'phone': subscriber.phone,
      'status': subscriber.status,
      'debts': subscriber.debts,
      'registration_date': subscriber.registrationDate?.toIso8601String(),
      'history': subscriber.history.map((h) => h.toJson()).toList(),
    }).eq('id', subscriber.id);
  }

  Future<void> deleteSubscriber(String id) async {
    await client.from('subscribers').delete().eq('id', id);
  }

  // --- المنتجات (Products) ---

  Future<List<Product>> getProducts() async {
    final response = await client.from('products').select();
    return (response as List<dynamic>)
        .map((e) => Product.fromMap(e))
        .toList();
  }

  Future<void> addProduct(Product product) async {
    await client.from('products').insert({
      'name': product.name,
      'price': product.price,
      'stock': product.stock,
      'unit': product.unit,
    });
  }

  Future<void> updateProduct(Product product) async {
    await client.from('products').update({
      'name': product.name,
      'price': product.price,
      'stock': product.stock,
      'unit': product.unit,
    }).eq('id', product.id);
  }

  Future<void> deleteProduct(String id) async {
    await client.from('products').delete().eq('id', id);
  }

  // --- البيانات المالية (Financials) ---

  Future<Financials?> getFinancials() async {
    final response = await client.from('financials').select().limit(1).maybeSingle();
    if (response == null) return null;
    return Financials.fromMap(response);
  }
}
