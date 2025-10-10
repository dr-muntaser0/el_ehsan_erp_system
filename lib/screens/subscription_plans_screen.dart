// lib/screens/subscription_plans_screen.dart
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

  // ******************************************************
  // الدوال المساعدة (من HEAD)
  // ******************************************************

  void _showContactDialog(BuildContext context, String planName) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('التواصل مع مدير النظام'),
          content: Text(
            'لشراء خطة "$planName" يرجى التواصل مع مدير النظام:\n\n'
            '📞 الهاتف: 0123456789\n'
            '📧 البريد الإلكتروني: admin@company.com\n\n'
            'سيقوم مدير النظام بتزويدك بكود التفعيل المناسب للخطة.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessMessage(context, 'سيتم التواصل معك قريباً');
              },
              child: const Text('تواصل الآن'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlanDetails(BuildContext context, String title, String price, List<String> features, Color color) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    price,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'المميزات المتضمنة:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...features.map((feature) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: color, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        feature,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              )),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('عودة'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _showContactDialog(context, title);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('اختيار الخطة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSuccessMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('كيفية الاشتراك'),
          content: const Text(
            '1. اختر الخطة المناسبة لاحتياجاتك\n'
            '2. اضغط على "اختيار الخطة"\n'
            '3. تواصل مع مدير النظام\n'
            '4. احصل على كود التفعيل\n'
            '5. استخدم الكود في إنشاء حساب جديد\n\n'
            'لأي استفسارات، لا تتردد في التواصل معنا.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسناً'),
            ),
          ],
        ),
      ),
    );
  }

  // ******************************************************
  // واجهة بطاقة الخطة (من HEAD - مع إضافة `BuildContext`)
  // ******************************************************

  Widget _buildPlanCard(BuildContext context, String title, String price, List<String> features, Color color) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // عرض أول 3 ميزات فقط (من HEAD)
            ...features.take(3).map((feature) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature)),
                ],
              ),
            )),
            // زر عرض التفاصيل الإضافية (من HEAD)
            if (features.length > 3) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _showPlanDetails(context, title, price, features, color),
                child: Text(
                  'عرض ${features.length - 3} ميزة إضافية',
                  style: TextStyle(color: color),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // أزرار تفاصيل أكثر واختيار الخطة (من HEAD)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showPlanDetails(context, title, price, features, color),
                    child: const Text('تفاصيل أكثر'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showContactDialog(context, title),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('اختيار الخطة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ******************************************************
  // دالة build الرئيسية
  // ******************************************************

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('خطط الاشتراك'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          // زر المساعدة (من HEAD)
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline),
              onPressed: () => _showHelpDialog(context),
              tooltip: 'المساعدة',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'اختر الخطة المناسبة لك',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              // وصف إضافي (من HEAD)
              const SizedBox(height: 8),
              const Text(
                'اختر من بين خططنا المميزة التي تناسب احتياجات عملك',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    _buildPlanCard(
                      context,
                      'الاشتراك الأساسي',
                      '199 جنيه/شهر',
                      [
                        'إدارة المشاريع الأساسية',
                        'تقارير المبيعات',
                        'دعم فني عبر البريد الإلكتروني',
                        'تحديثات شهرية',
                        'حتى 50 مشترك',
                        '3 مستخدمين كحد أقصى',
                      ],
                      Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
                      context,
                      'الاشتراك المتقدم',
                      '399 جنيه/شهر',
                      [
                        'جميع مميزات الأساسي',
                        'تقارير متقدمة وتحليلات',
                        'دعم فني هاتفي',
                        'تحديثات أسبوعية',
                        'نسخ احتياطي تلقائي',
                        'حتى 500 مشترك',
                        '10 مستخدمين كحد أقصى',
                      ],
                      Colors.green,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
                      context,
                      'الاشتراك المميز',
                      '699 جنيه/شهر',
                      [
                        'جميع مميزات المتقدم',
                        'تقارير مخصصة',
                        'دعم فني مخصص 24/7',
                        'تحديثات فورية',
                        'تدريب للموظفين',
                        'تكامل مع أنظمة أخرى',
                        'مشتركين غير محدودين',
                        'مستخدمين غير محدودين',
                      ],
                      Colors.orange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // قسم التواصل مع مدير النظام (من HEAD بتنسيق أفضل)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.support_agent, size: 48, color: Colors.teal),
                    const SizedBox(height: 12),
                    const Text(
                      'للاستفسار أو الشراء، يرجى التواصل مع مدير النظام',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _showContactDialog(context, 'جميع الخطط'),
                      icon: const Icon(Icons.phone),
                      label: const Text('اتصل بنا الآن'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
