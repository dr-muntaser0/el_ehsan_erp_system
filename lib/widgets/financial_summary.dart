// lib/widgets/financial_summary.dart
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class FinancialSummaryCard extends StatelessWidget {
  final double totalRevenue;
  final double totalExpenses;
  final double totalDebts;
  final double profitLoss;
  final String currency;

  const FinancialSummaryCard({
    super.key,
    required this.totalRevenue,
    required this.totalExpenses,
    required this.totalDebts,
    required this.profitLoss,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ملخص مالي', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _buildSummaryItem('الإيرادات', totalRevenue, Colors.green),
            _buildSummaryItem('المصروفات', totalExpenses, Colors.red),
            _buildSummaryItem('الديون', totalDebts, Colors.orange),
            const Divider(),
            _buildSummaryItem('صافي الربح/الخسارة', profitLoss, profitLoss >= 0 ? Colors.green : Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${amount.toStringAsFixed(2)} $currency', 
               style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}


