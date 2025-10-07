<<<<<<< HEAD
// lib/utils/parse_extensios.dart
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
import 'package:parse_server_sdk/parse_server_sdk.dart';

/// 🧩 امتداد ذكي على ParseObject لتفادي الأخطاء في قراءة القيم.
extension ParseObjectExtensions on ParseObject {
  // 🔢 جلب رقم double بأمان
  double safeGetDouble(String key, {double defaultValue = 0.0}) {
    final value = get<num>(key);
    return value?.toDouble() ?? defaultValue;
  }

  // 🔢 جلب رقم int بأمان
  int safeGetInt(String key, {int defaultValue = 0}) {
    final value = get<num>(key);
    return value?.toInt() ?? defaultValue;
  }

  // 🔤 جلب نصوص بأمان
  String safeGetString(String key, {String defaultValue = ''}) {
    return get<String>(key) ?? defaultValue;
  }

  // ✅ جلب Boolean بأمان
  bool safeGetBool(String key, {bool defaultValue = false}) {
    return get<bool>(key) ?? defaultValue;
  }

  // 📅 جلب تاريخ بأمان
  DateTime safeGetDate(String key, {DateTime? defaultValue}) {
    return get<DateTime>(key) ?? defaultValue ?? DateTime.now();
  }

  // 📋 جلب قائمة بأمان (Generic)
  List<T> safeGetList<T>(String key, {List<T> defaultValue = const []}) {
    return List<T>.from(get<List<dynamic>>(key) ?? defaultValue);
  }

  // 🗺️ جلب Map بأمان
  Map<String, dynamic> safeGetMap(String key, {Map<String, dynamic> defaultValue = const {}}) {
    return Map<String, dynamic>.from(get<Map<String, dynamic>>(key) ?? defaultValue);
  }
  
  // --- إضافة خاصة بالـ Pointer (المؤشر) ---
  
  // 🎯 جلب كائن Pointer (ParseObject) بأمان
  ParseObject? safeGetPointer(String key) {
    // Parse SDK يُمثل المؤشرات كـ ParseObject مباشرةً
    return get<ParseObject>(key);
  }

  // 🆔 جلب معرف Pointer (objectId) بأمان، وهو مفيد لربط المستأجرين
  String safeGetPointerId(String key, {String defaultValue = ''}) {
    final pointer = safeGetPointer(key);
    // تأكد من أن الكائن Pointer غير فارغ ويحتوي على objectId
    return pointer?.objectId ?? defaultValue;
  }

  // ------------------------------------------

  // 🎯 جلب قيمة ديناميكية عامة
  T safeGet<T>(String key, {required T defaultValue}) {
    return get<T>(key) ?? defaultValue;
  }

  // 🧠 خوارزمية: جلب قيمة رقمية محسوبة (مثلاً مع خصم أو نسبة)
  double safeGetDiscounted(String key, {double discountPercent = 0.0, double defaultValue = 0.0}) {
    final price = safeGetDouble(key, defaultValue: defaultValue);
    final discount = (price * (discountPercent / 100)).clamp(0, price);
    return price - discount;
  }

  // 🧠 خوارزمية: جلب قيمة كنص مع "تحسين العرض"
  String safeGetPrettyString(String key, {String defaultValue = 'غير محدد'}) {
    final value = safeGetString(key, defaultValue: defaultValue);
    return value.isEmpty ? defaultValue : value.trim();
  }

  // 🧠 خوارزمية: جلب Boolean لكن يعتمد على عدة مفاتيح (مرن)
  bool smartGetStatus({String? isActiveKey, String? verifiedKey}) {
    final active = isActiveKey != null ? safeGetBool(isActiveKey) : false;
    final verified = verifiedKey != null ? safeGetBool(verifiedKey) : false;
    return active && verified;
  }

  // 🧠 خوارزمية: جلب التاريخ بشكل محسّن (يحسب العمر أو عدد الأيام)
  int safeGetAge(String key, {int defaultValue = 0}) {
    final date = safeGetDate(key, defaultValue: DateTime.now());
    final now = DateTime.now();
    final age = now.year - date.year;
    return (age < 0) ? defaultValue : age;
  }
}