// lib/services/cloud_service.dart
class CloudService {
  // تسجيل شركة جديدة
  static Future<Map<String, dynamic>> signupCompany({
    required String username,
    required String password,
    required String email,
    required String companyName,
  }) async {
    try {
      final response = await ParseCloudFunction('signupCompanyAdmin').execute(
        parameters: {
          'username': username,
          'password': password,
          'email': email,
          'companyName': companyName,
        },
      );
      return response.result as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Signup failed: $e');
    }
  }

  // ترحيل قيد محاسبي
  static Future<String> postJournalEntry({
    required String tenantCompanyId,
    required DateTime entryDate,
    required String description,
    required List<Map<String, dynamic>> lines,
  }) async {
    final response = await ParseCloudFunction('postJournalEntry').execute(
      parameters: {
        'tenantCompanyId': tenantCompanyId,
        'entryDate': entryDate.toIso8601String(),
        'description': description,
        'lines': lines,
      },
    );
    return response.result['journalId'];
  }

  // جلب الإشعارات
  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await ParseCloudFunction('getMyNotifications').execute();
    return List<Map<String, dynamic>>.from(response.result);
  }
}