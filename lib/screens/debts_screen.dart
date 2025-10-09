import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  List<ParseObject> subscribersWithDebts = [];
  bool isLoading = true;
  String? errorMessage;
  double totalDebts = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchDebts();
  }

  Future<void> _fetchDebts() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final query = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereGreaterThan('debts', 0)
        ..orderByDescending('debts');

      final response = await query.query();

      if (response.success && response.results != null) {
        setState(() {
          subscribersWithDebts = List<ParseObject>.from(response.results!);
          isLoading = false;
          _calculateTotalDebts();
        });
      } else {
        setState(() {
          errorMessage = response.error?.message ?? 'فشل في جلب الديون';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'حدث خطأ: $e';
        isLoading = false;
      });
    }
  }

  void _calculateTotalDebts() {
    totalDebts = 0.0;
    for (final subscriber in subscribersWithDebts) {
      // **التصحيح 1:** استرجاع كـ <num> ثم التحويل إلى double
      totalDebts += subscriber.get<num>('debts')?.toDouble() ?? 0.0;
    }
  }

  Future<void> _makePayment(ParseObject subscriber) async {
    // **التصحيح 2:** استرجاع كـ <num> ثم التحويل إلى double
    final currentDebt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
    
    final result = await showDialog<double>(
      context: context,
      builder: (context) => _PaymentDialog(
        subscriberName: subscriber.get<String>('name') ?? '',
        currentDebt: currentDebt,
      ),
    );

    if (result != null && result > 0) {
      final newDebt = currentDebt - result;
      
      subscriber.set('debts', newDebt);
      subscriber.set('last_payment_date', DateTime.now().toIso8601String());

      // إضافة دفعة إلى تاريخ المدفوعات
      final paymentHistory = subscriber.get<List<dynamic>>('payment_history') ?? [];
      paymentHistory.add({
        'date': DateTime.now().toIso8601String(),
        'amount': result,
        'remaining_debt': newDebt,
        'payment_type': 'debt_payment',
      });
      subscriber.set('payment_history', paymentHistory);

      final response = await subscriber.save();

      if (response.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تسجيل دفعة بقيمة ${result.toStringAsFixed(2)} جنيه'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchDebts();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في التحديث: ${response.error?.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _addDebt(ParseObject subscriber) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddDebtDialog(
        subscriberName: subscriber.get<String>('name') ?? '',
      ),
    );

    if (result != null) {
      // **التصحيح 3:** استرجاع كـ <num> ثم التحويل إلى double
      final currentDebt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
      final newDebt = currentDebt + result['amount'];
      
      subscriber.set('debts', newDebt);
      
      // إضافة سجل في تاريخ المدفوعات
      final paymentHistory = subscriber.get<List<dynamic>>('payment_history') ?? [];
      paymentHistory.add({
        'date': DateTime.now().toIso8601String(),
        'amount': -result['amount'], // قيمة سالبة للدين
        'remaining_debt': newDebt,
        'payment_type': 'debt_added',
        'notes': result['notes'],
      });
      subscriber.set('payment_history', paymentHistory);

      final response = await subscriber.save();

      if (response.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إضافة دين بقيمة ${result['amount'].toStringAsFixed(2)} جنيه'),
            backgroundColor: Colors.orange,
          ),
        );
        _fetchDebts();
      }
    }
  }

  Future<void> _showPaymentHistory(ParseObject subscriber) async {
    final paymentHistory = subscriber.get<List<dynamic>>('payment_history') ?? [];
    
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        
        child: AlertDialog(
          title: Text('تاريخ المدفوعات - ${subscriber.get<String>('name')}'),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: paymentHistory.isEmpty
                ? const Center(child: Text('لا يوجد تاريخ مدفوعات'))
                : ListView.builder(
                    itemCount: paymentHistory.length,
                    itemBuilder: (context, index) {
                      final payment = paymentHistory[paymentHistory.length - 1 - index];
                      // **تصحيحات إضافية لسلامة التحويل:** التأكد من أن القيمة هي num قبل التحويل إلى double
                      final amount = (payment['amount'] as num? ?? 0.0).toDouble();
                      final date = payment['date'];
                      final remainingDebt = (payment['remaining_debt'] as num? ?? 0.0).toDouble();
                      final type = payment['payment_type'] ?? '';
                      
                      Color amountColor = amount > 0 ? Colors.green : Colors.red;
                      String typeText = type == 'debt_payment' ? 'دفعة' : 'دين مضاف';
                      
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: amountColor.withOpacity(0.1),
                            child: Icon(
                              amount > 0 ? Icons.payment : Icons.add_circle_outline,
                              color: amountColor,
                            ),
                          ),
                          title: Text(typeText),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('التاريخ: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(date))}'),
                              Text('الدين المتبقي: ${remainingDebt.toStringAsFixed(2)} جنيه'),
                            ],
                          ),
                          trailing: Text(
                            '${amount > 0 ? '+' : ''}${amount.toStringAsFixed(2)} جنيه',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: amountColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearDebt(ParseObject subscriber) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        
        child: AlertDialog(
          title: const Text('مسح الدين'),
          content: Text('هل أنت متأكد من مسح دين "${subscriber.get<String>('name')}"؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('مسح الدين'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      // **التصحيح 4:** استرجاع كـ <num> ثم التحويل إلى double
      final currentDebt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
      
      subscriber.set('debts', 0.0);
      
      // إضافة سجل في تاريخ المدفوعات
      final paymentHistory = subscriber.get<List<dynamic>>('payment_history') ?? [];
      paymentHistory.add({
        'date': DateTime.now().toIso8601String(),
        'amount': currentDebt,
        'remaining_debt': 0.0,
        'payment_type': 'debt_cleared',
        'notes': 'تم مسح الدين بالكامل',
      });
      subscriber.set('payment_history', paymentHistory);

      final response = await subscriber.save();

      if (response.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم مسح الدين بالكامل'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchDebts();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الديون'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchDebts,
            ),
            IconButton(
              icon: const Icon(Icons.assessment),
              onPressed: _showDebtsReport,
            ),
          ],
        ),
        body: Column(
          children: [
            // إجمالي الديون
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.orange[50],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجمالي الديون:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${totalDebts.toStringAsFixed(2)} جنيه',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
            
            // قائمة المدينين
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchDebts,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (subscribersWithDebts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.money_off, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            Text('لا يوجد ديون مسجلة'),
            const SizedBox(height: 8),
            Text('جميع المشتركين قاموا بسداد مستحقاتهم'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: subscribersWithDebts.length,
      itemBuilder: (context, index) {
        final subscriber = subscribersWithDebts[index];
        final name = subscriber.get<String>('name') ?? 'بدون اسم';
        final phone = subscriber.get<String>('phone') ?? '';
        // **التصحيح 5:** استرجاع كـ <num> ثم التحويل إلى double
        final debt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
        final lastPaymentDate = subscriber.get<String>('last_payment_date');

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: _getDebtSeverityColor(debt).withOpacity(0.2),
              child: Icon(
                Icons.account_balance_wallet,
                color: _getDebtSeverityColor(debt),
              ),
            ),
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الهاتف: $phone'),
                Text(
                  'الدين: ${debt.toStringAsFixed(2)} جنيه',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getDebtSeverityColor(debt),
                  ),
                ),
                if (lastPaymentDate != null)
                  Text(
                    'آخر دفعة: ${DateFormat('yyyy-MM-dd').format(DateTime.parse(lastPaymentDate))}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'pay':
                    _makePayment(subscriber);
                    break;
                  case 'add_debt':
                    _addDebt(subscriber);
                    break;
                  case 'history':
                    _showPaymentHistory(subscriber);
                    break;
                  case 'clear':
                    _clearDebt(subscriber);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'pay',
                  child: ListTile(
                    leading: Icon(Icons.payment, color: Colors.green),
                    title: Text('تسجيل دفعة'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'add_debt',
                  child: ListTile(
                    leading: Icon(Icons.add_circle_outline, color: Colors.orange),
                    title: Text('إضافة دين'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'history',
                  child: ListTile(
                    leading: Icon(Icons.history, color: Colors.blue),
                    title: Text('تاريخ المدفوعات'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'clear',
                  child: ListTile(
                    leading: Icon(Icons.clear, color: Colors.red),
                    title: Text('مسح الدين'),
                  ),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _makePayment(subscriber),
                        icon: const Icon(Icons.payment),
                        label: const Text('دفعة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showPaymentHistory(subscriber),
                        icon: const Icon(Icons.history),
                        label: const Text('التاريخ'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getDebtSeverityColor(double debt) {
    if (debt <= 100) return Colors.orange;
    if (debt <= 500) return Colors.deepOrange;
    return Colors.red;
  }

  void _showDebtsReport() {
    // تجميع الإحصائيات
    final debtRanges = {
      '0-100 جنيه': 0,
      '101-500 جنيه': 0,
      '501-1000 جنيه': 0,
      'أكثر من 1000 جنيه': 0,
    };

    for (final subscriber in subscribersWithDebts) {
      // **التصحيح 6:** استرجاع كـ <num> ثم التحويل إلى double
      final debt = subscriber.get<num>('debts')?.toDouble() ?? 0.0;
      if (debt <= 100) {
        debtRanges['0-100 جنيه'] = debtRanges['0-100 جنيه']! + 1;
      } else if (debt <= 500) {
        debtRanges['101-500 جنيه'] = debtRanges['101-500 جنيه']! + 1;
      } else if (debt <= 1000) {
        debtRanges['501-1000 جنيه'] = debtRanges['501-1000 جنيه']! + 1;
      } else {
        debtRanges['أكثر من 1000 جنيه'] = debtRanges['أكثر من 1000 جنيه']! + 1;
      }
    }

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        
        child: AlertDialog(
          title: const Text('تقرير الديون'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إجمالي المدينين: ${subscribersWithDebts.length}'),
                Text('إجمالي الديون: ${totalDebts.toStringAsFixed(2)} جنيه'),
                const SizedBox(height: 16),
                const Text('توزيع الديون:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...debtRanges.entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key),
                      Text('${entry.value} عميل'),
                    ],
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  final String subscriberName;
  final double currentDebt;

  const _PaymentDialog({
    required this.subscriberName,
    required this.currentDebt,
  });

  @override
  _PaymentDialogState createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.currentDebt.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: AlertDialog(
        title: Text('دفعة من ${widget.subscriberName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إجمالي الدين: ${widget.currentDebt.toStringAsFixed(2)} جنيه'),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'مبلغ الدفعة',
                border: OutlineInputBorder(),
                suffixText: 'جنيه',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    _amountController.text = (widget.currentDebt / 2).toStringAsFixed(2);
                  },
                  child: const Text('نصف المبلغ'),
                ),
                TextButton(
                  onPressed: () {
                    _amountController.text = widget.currentDebt.toStringAsFixed(2);
                  },
                  child: const Text('كامل المبلغ'),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(_amountController.text) ?? 0.0;
              if (amount > 0 && amount <= widget.currentDebt) {
                Navigator.pop(context, amount);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('مبلغ غير صحيح')),
                );
              }
            },
            child: const Text('تسجيل الدفعة'),
          ),
        ],
      ),
    );
  }
}

class _AddDebtDialog extends StatefulWidget {
  final String subscriberName;

  const _AddDebtDialog({required this.subscriberName});

  @override
  _AddDebtDialogState createState() => _AddDebtDialogState();
}

class _AddDebtDialogState extends State<_AddDebtDialog> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: AlertDialog(
        title: Text('إضافة دين لـ ${widget.subscriberName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'مبلغ الدين',
                border: OutlineInputBorder(),
                suffixText: 'جنيه',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'ملاحظات',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(_amountController.text) ?? 0.0;
              if (amount > 0) {
                Navigator.pop(context, {
                  'amount': amount,
                  'notes': _notesController.text,
                });
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('إضافة الدين'),
          ),
        ],
      ),
    );
  }
}
