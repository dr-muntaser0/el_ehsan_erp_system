// lib/widgets/subscriber_card.dart
import 'package:flutter/material.dart';
import '../models/subscriber.dart';
import '../models/app_config.dart';
import 'dart:ui' as ui;

class SubscriberCard extends StatelessWidget {
  final Subscriber subscriber;
  final AppConfig config;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSettleDebt;

  const SubscriberCard({
    super.key,
    required this.subscriber,
    required this.config,
    required this.onEdit,
    required this.onDelete,
    required this.onSettleDebt,
  });

  @override
  Widget build(BuildContext context) {
    final subscription = subscriber.history.firstWhere(
      (h) => h.type == 'subscription',
      orElse: () => TransactionHistory(
        transactionId: 'N/A',
        type: 'subscription',
        productId: 'لا يوجد',
        date: 'N/A',
        amount: 0.0,
        isPaid: false,
      ),
    );

    final registrationDate = DateTime.tryParse(subscriber.registrationDate);
    final subscriptionDays = config.settings.subscriptionPrices[subscription.productId] != null ? 30 : 0;
    final remainingDays = registrationDate != null ? subscriptionDays - DateTime.now().difference(registrationDate).inDays : 0;

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // محتوى البطاقة
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.person_rounded,
                      color: Theme.of(context).primaryColor,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      subscriber.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: subscriber.status == 'Active' ? Colors.green.shade100 : Colors.red.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        subscriber.status == 'Active' ? 'نشط' : 'غير نشط',
                        style: TextStyle(
                          color: subscriber.status == 'Active' ? Colors.green.shade800 : Colors.red.shade800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (remainingDays > 0)
                      Text('متبقي: $remainingDays يوم', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  ],
                )
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.phone, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Text(subscriber.phone, style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(Icons.card_membership, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Text(
                  'نوع الاشتراك: ${subscription.productId}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Text('تاريخ التسجيل: ${subscriber.registrationDate.substring(0, 10)}', style: const TextStyle(color: Colors.grey)),
              ],
            ),
            if (subscriber.debts > 0) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(Icons.attach_money, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'الديون: ${subscriber.debts.toStringAsFixed(2)} ${config.settings.currency}',
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
            const Divider(height: 20),
            ExpansionTile(
              title: const Text('سجل المعاملات'),
              children: [
                ...subscriber.history.map((h) => ListTile(
                      leading: h.type == 'subscription' ? const Icon(Icons.subscriptions, color: Colors.blue) : const Icon(Icons.shopping_bag, color: Colors.orange),
                      title: Text(h.type == 'subscription' ? 'اشتراك: ${h.productId}' : 'بيع: ${h.productId}'),
                      subtitle: Text('المبلغ: ${h.amount.toStringAsFixed(2)} ${config.settings.currency} | التاريخ: ${h.date.substring(0, 10)}'),
                      trailing: (h.isPaid ?? false) == false ? const Icon(Icons.warning, color: Colors.red) : null,
                    )),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (subscriber.debts > 0)
                  TextButton(
                    onPressed: onSettleDebt,
                    child: const Text('تسوية دين'),
                  ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: onEdit,
                  tooltip: 'تعديل',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                  tooltip: 'حذف',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


