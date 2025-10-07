// lib/utils/erp_utils.dart

import 'package:parse_server_sdk/parse_server_sdk.dart';

class ERPUtils {
  /// 🔑 الحصول على كائن الشركة الحالية (TenantCompany) للمستخدم المسجل دخوله
  ///
  /// يجب استدعاء هذه الدالة قبل إجراء أي عملية حفظ أو استعلام حساسة.
  static Future<ParseObject?> getCurrentTenantCompany() async {
    final currentUser = await ParseUser.currentUser();

    if (currentUser == null) {
      // لا يوجد مستخدم مسجل الدخول
      return null;
    }

    // يجب أن يكون كائن الشركة محمّلًا بالفعل أو يتم جلبه
    final companyPointer = currentUser.get<ParseObject>('tenantCompany');
    
    if (companyPointer == null) {
        // المستخدم غير مرتبط بأي شركة
        return null;
    }
    
    // إذا كان الكائن مجرد مؤشر (Pointer)، فقم بجلبه كاملاً عند الحاجة
    // في معظم الحالات، نحتاج فقط إلى الـ Pointer للحفظ أو الاستعلام
    return companyPointer;
  }

  /// 🔑 دالة استدعاء Cloud Function عامة لعمليات ERP الحرجة
  ///
  /// تستخدم لاستدعاء دوال المحاسبة (مثل ترحيل القيد) لضمان Immutable Audit.
  static Future<ParseResponse> callERPCloudFunction(
      String functionName, Map<String, dynamic> parameters) async {
    
    // يتم تمرير كائن الشركة كمعامل ضمني لـ Cloud Code
    final companyObject = await getCurrentTenantCompany();

    if (companyObject == null) {
      // يجب معالجة هذه الحالة لرفض الحركة
       throw Exception("User is not associated with a Tenant Company.");
    }
    
    // تمرير الـ Pointer ObjectId كمعامل
    parameters['tenantCompanyId'] = companyObject.objectId;

    final response = await ParseCloudFunction(functionName).execute(parameters: parameters);

    if (response.success) {
      return response;
    } else {
      // التعامل مع أخطاء Cloud Code
      throw Exception(response.error?.message ?? 'Cloud Function execution failed.');
    }
  }
}