// lib/screens/subscription_plans_screen.dart
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

<<<<<<< HEAD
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

=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('خطط الاشتراك'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
<<<<<<< HEAD
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline),
              onPressed: () => _showHelpDialog(context),
              tooltip: 'المساعدة',
            ),
          ],
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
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
<<<<<<< HEAD
              const SizedBox(height: 8),
              const Text(
                'اختر من بين خططنا المميزة التي تناسب احتياجات عملك',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    _buildPlanCard(
<<<<<<< HEAD
                      context,
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      'الاشتراك الأساسي',
                      '199 جنيه/شهر',
                      [
                        'إدارة المشاريع الأساسية',
                        'تقارير المبيعات',
                        'دعم فني عبر البريد الإلكتروني',
                        'تحديثات شهرية',
<<<<<<< HEAD
                        'حتى 50 مشترك',
                        '3 مستخدمين كحد أقصى',
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      ],
                      Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
<<<<<<< HEAD
                      context,
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      'الاشتراك المتقدم',
                      '399 جنيه/شهر',
                      [
                        'جميع مميزات الأساسي',
                        'تقارير متقدمة وتحليلات',
                        'دعم فني هاتفي',
                        'تحديثات أسبوعية',
                        'نسخ احتياطي تلقائي',
<<<<<<< HEAD
                        'حتى 500 مشترك',
                        '10 مستخدمين كحد أقصى',
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      ],
                      Colors.green,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
<<<<<<< HEAD
                      context,
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      'الاشتراك المميز',
                      '699 جنيه/شهر',
                      [
                        'جميع مميزات المتقدم',
                        'تقارير مخصصة',
                        'دعم فني مخصص 24/7',
                        'تحديثات فورية',
                        'تدريب للموظفين',
                        'تكامل مع أنظمة أخرى',
<<<<<<< HEAD
                        'مشتركين غير محدودين',
                        'مستخدمين غير محدودين',
=======
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                      ],
                      Colors.orange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
<<<<<<< HEAD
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
=======
              const Text(
                'للاستفسار أو الشراء، يرجى التواصل مع مدير النظام',
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              ),
            ],
          ),
        ),
      ),
    );
  }

<<<<<<< HEAD
  Widget _buildPlanCard(BuildContext context, String title, String price, List<String> features, Color color) {
=======
  Widget _buildPlanCard(String title, String price, List<String> features, Color color) {
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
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
<<<<<<< HEAD
            ...features.take(3).map((feature) => Padding(
=======
            ...features.map((feature) => Padding(
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature)),
                ],
              ),
            )),
<<<<<<< HEAD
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
=======
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('اختيار الخطة'),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
            ),
          ],
        ),
      ),
    );
  }
}