// lib/services/parse_service.dart
import 'package:parse_server_sdk/parse_server_sdk.dart';


// استيراد الموديلات
import '../models/employee.dart';
import '../models/subscriber.dart';
import '../models/product.dart';
import '../models/financials.dart';
import '../models/settings.dart';
import '../models/role.dart';
import 'dart:ui' as ui;

class ParseService {
  // --- المستخدمين (Authentication & Employee Data) ---

  /// تسجيل الدخول
  Future<ParseResponse> login(String username, String password) async {
    final user = ParseUser(username, password, null);
    return await user.login();
  }

  /// جلب موظف عن طريق البريد الإلكتروني
  Future<Employee?> getEmployeeByEmail(String email) async {
    final query = QueryBuilder<ParseObject>(ParseObject('Employee'))
      ..whereEqualTo('email', email);

    final response = await query.query();

    if (response.success && response.results != null) {
      final employeeObject = response.results!.first as ParseObject;
      return Employee.fromParseObject(employeeObject);
    }
    return null;
  }

  // --- الإعدادات (Settings) ---

  Future<Settings?> getSettings() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Settings'));
    final response = await query.query();

    if (response.success && response.results != null) {
      final settingsObject = response.results!.first as ParseObject;
      return Settings.fromParseObject(settingsObject);
    }
    return null;
  }

  Future<ParseResponse> updateSettings(Settings settings) async {
    final settingsObject = ParseObject('Settings')
      ..objectId = settings.objectId
      ..set('app_name', settings.appName)
      ..set('currency', settings.currency)
      ..set('tax_rate', settings.taxRate)
      ..set('discounts_enabled', settings.discountsEnabled)
      ..set('subscription_prices', settings.subscriptionPrices);
    return await settingsObject.save();
  }

  // --- المشتركين (Subscribers) ---

  Future<List<Subscriber>> getSubscribers() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'));
    final response = await query.query();

    if (response.success && response.results != null) {
      return response.results!
          .map((obj) => Subscriber.fromParseObject(obj))
          .toList();
    }
    return [];
  }

  Future<ParseResponse> addSubscriber(Subscriber subscriber) async {
    final newSubscriber = ParseObject('Subscribers')
      ..set('name', subscriber.name)
      ..set('phone', subscriber.phone)
      ..set('status', subscriber.status)
      ..set('debts', subscriber.debts)
      ..set('registration_date', subscriber.registrationDate)
      ..set('history', subscriber.history.map((h) => h.toJson()).toList());
    return await newSubscriber.save();
  }

  Future<ParseResponse> updateSubscriber(Subscriber subscriber) async {
    final subscriberObject = ParseObject('Subscribers')
      ..objectId = subscriber.objectId
      ..set('name', subscriber.name)
      ..set('phone', subscriber.phone)
      ..set('status', subscriber.status)
      ..set('debts', subscriber.debts)
      ..set('registration_date', subscriber.registrationDate)
      ..set('history', subscriber.history.map((h) => h.toJson()).toList());
    return await subscriberObject.save();
  }

  Future<ParseResponse> deleteSubscriber(String objectId) async {
    final subscriber = ParseObject('Subscribers')..objectId = objectId;
    return await subscriber.delete();
  }

  // --- المنتجات (Products) ---

  Future<List<Product>> getProducts() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Products'));
    final response = await query.query();

    if (response.success && response.results != null) {
      return response.results!
          .map((obj) => Product.fromParseObject(obj))
          .toList();
    }
    return [];
  }

  Future<ParseResponse> addProduct(Product product) async {
    final newProduct = ParseObject('Products')
      ..set('name', product.name)
      ..set('price', product.price)
      ..set('stock', product.stock)
      ..set('unit', product.unit);
    return await newProduct.save();
  }

  Future<ParseResponse> updateProduct(Product product) async {
    final productObject = ParseObject('Products')
      ..objectId = product.objectId
      ..set('name', product.name)
      ..set('price', product.price)
      ..set('stock', product.stock)
      ..set('unit', product.unit);
    return await productObject.save();
  }

  Future<ParseResponse> deleteProduct(String objectId) async {
    final product = ParseObject('Products')..objectId = objectId;
    return await product.delete();
  }

  // --- البيانات المالية (Financials) ---

  Future<Financials?> getFinancials() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Financials'));
    final response = await query.query();

    if (response.success && response.results != null) {
      final financialsObject = response.results!.first as ParseObject;
      return Financials.fromParseObject(financialsObject);
    }
    return null;
  }
}


