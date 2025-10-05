// lib/screens/subscription_plans_screen.dart
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('خطط الاشتراك'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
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
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    _buildPlanCard(
                      'الاشتراك الأساسي',
                      '199 جنيه/شهر',
                      [
                        'إدارة المشاريع الأساسية',
                        'تقارير المبيعات',
                        'دعم فني عبر البريد الإلكتروني',
                        'تحديثات شهرية',
                      ],
                      Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
                      'الاشتراك المتقدم',
                      '399 جنيه/شهر',
                      [
                        'جميع مميزات الأساسي',
                        'تقارير متقدمة وتحليلات',
                        'دعم فني هاتفي',
                        'تحديثات أسبوعية',
                        'نسخ احتياطي تلقائي',
                      ],
                      Colors.green,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanCard(
                      'الاشتراك المميز',
                      '699 جنيه/شهر',
                      [
                        'جميع مميزات المتقدم',
                        'تقارير مخصصة',
                        'دعم فني مخصص 24/7',
                        'تحديثات فورية',
                        'تدريب للموظفين',
                        'تكامل مع أنظمة أخرى',
                      ],
                      Colors.orange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'للاستفسار أو الشراء، يرجى التواصل مع مدير النظام',
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard(String title, String price, List<String> features, Color color) {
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
            ...features.map((feature) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature)),
                ],
              ),
            )),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('اختيار الخطة'),
            ),
          ],
        ),
      ),
    );
  }
}