// lib/screens/add_subscriber_screen.dart

import 'package:flutter/material.dart';
// ⚠️ تصحيح: تم استبدال استيراد Supabase بـ Parse Server SDK
// يجب عليك التأكد من إضافة هذا الاستيراد الصحيح في ملف pubspec.yaml
import 'package:parse_server_sdk_flutter/parse_server_sdk_flutter.dart'; 
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

class AddSubscriberScreen extends StatefulWidget {
  // ⚠️ ملاحظة: استخدام ParseObject يتطلب استيراد مكتبة Parse Server
  final ParseObject? client;
  const AddSubscriberScreen({super.key, this.client});

  @override
  State<AddSubscriberScreen> createState() => _AddSubscriberScreenState();
}

class _AddSubscriberScreenState extends State<AddSubscriberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _selectedStatus = 'active';
  DateTime _selectedEndDate = DateTime.now().add(const Duration(days: 30));
  // تم استخدام double? ليتناسب مع وضع التعديل (Client Editing)
  double? _subscriptionAmount; 
  bool _isLoading = false;
  
  bool get isEditing => widget.client != null;

  final Map<String, double> _subscriptionPrices = {
    'شهري': 50.0,
    'ثلاثة أشهر': 140.0,
    'ستة أشهر': 270.0,
    'سنوي': 500.0,
  };

  String _selectedSubscriptionType = 'شهري';

  // وظيفة مساعدة لتنسيق العملة
  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'ar', 
      symbol: ' ريال',
      decimalDigits: 2,
    );
    // استخدام replaceAll للتخلص من مسافات البادئة الإضافية التي قد يضيفها NumberFormat
    return formatter.format(amount).trim();
  }

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.client!.get<String>('name') ?? '';
      _phoneController.text = widget.client!.get<String>('phone') ?? '';
      _notesController.text = widget.client!.get<String>('notes') ?? '';
      _selectedStatus = widget.client!.get<String>('status') ?? 'active';
      
      // استخدام num لحل مشكلة int is not subtype double القادمة من Parse Server
      _subscriptionAmount = widget.client!.get<num>('subscription_amount')?.toDouble() ?? _subscriptionPrices['شهري']!;
      
      _selectedSubscriptionType = widget.client!.get<String>('subscription_type') ?? 'شهري';
      // يتم جلب تاريخ الانتهاء كـ DateTime
      _selectedEndDate = widget.client!.get<DateTime>('end_date') ?? DateTime.now().add(const Duration(days: 30));
    } else {
      _subscriptionAmount = _subscriptionPrices[_selectedSubscriptionType]!;
    }
  }

  void _updateSubscriptionDetails() {
    setState(() {
      _subscriptionAmount = _subscriptionPrices[_selectedSubscriptionType]!;
      
      // لا يتم تحديث تاريخ الانتهاء تلقائيًا في وضع التعديل
      if (!isEditing) {
        switch (_selectedSubscriptionType) {
          case 'شهري':
            _selectedEndDate = DateTime.now().add(const Duration(days: 30));
            break;
          case 'ثلاثة أشهر':
            _selectedEndDate = DateTime.now().add(const Duration(days: 90));
            break;
          case 'ستة أشهر':
            _selectedEndDate = DateTime.now().add(const Duration(days: 180));
            break;
          case 'سنوي':
            _selectedEndDate = DateTime.now().add(const Duration(days: 365));
            break;
        }
      }
    });
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedEndDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      locale: const Locale('ar', 'SA'),
    );
    if (picked != null && picked != _selectedEndDate) {
      setState(() {
        _selectedEndDate = picked;
      });
    }
  }

  Future<void> _saveSubscriber() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // ⚠️ ملاحظة: يجب أن تكون قد قمت بتهيئة Parse Server قبل هذا الاستدعاء
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) {
        _showErrorMessage('المستخدم غير مسجل الدخول');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // الحصول على tenantCompany من المستخدم
      // نفترض أن tenantCompany هو مؤشر ParseObject
      final tenantCompany = currentUser.get<ParseObject>('tenantCompany');
      if (tenantCompany == null) {
        _showErrorMessage('لا توجد شركة مرتبطة بهذا الحساب');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final subscriber = isEditing ? widget.client! : ParseObject('Subscribers');
      
      subscriber
        ..set('name', _nameController.text.trim())
        ..set('phone', _phoneController.text.trim())
        ..set('status', _selectedStatus)
        ..set('last_updated', DateTime.now()) // يمكن استخدام DateTime مباشرة
        ..set('end_date', _selectedEndDate)
        ..set('subscription_type', _selectedSubscriptionType)
        ..set('subscription_amount', _subscriptionAmount)
        ..set('notes', _notesController.text.trim())
        ..set('tenantCompany', tenantCompany.toPointer()); // ✅ إضافة tenantCompany

      if (!isEditing) {
        subscriber.set('registration_date', DateTime.now());
        subscriber.set('debts', 0.0);
        subscriber.set('history', [
          {
            'transaction_id': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
            'type': 'اشتراك',
            'date': DateTime.now().toIso8601String(),
            'amount': _subscriptionAmount,
            'end_date': _selectedEndDate.toIso8601String(),
            'is_paid': _selectedStatus == 'active',
            'notes': 'اشتراك جديد - $_selectedSubscriptionType',
          }
        ]);
      } 

      final response = await subscriber.save();

      if (response.success) {
        _showSuccessMessage(isEditing ? 'تم تعديل المشترك بنجاح!' : 'تم إضافة المشترك بنجاح!');
        // تمرير true لتحديث القائمة
        Navigator.pop(context, true); 
      } else {
        _showErrorMessage('خطأ في الحفظ: ${response.error?.message ?? "خطأ غير معروف"}');
      }
    } catch (e) {
      _showErrorMessage('حدث خطأ: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textDirection: ui.TextDirection.rtl),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textDirection: ui.TextDirection.rtl),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl, // ✅ لضمان اتجاه النص العربي
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing ? 'تعديل بيانات المشترك' : 'إضافة مشترك جديد'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'الاسم الكامل',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value!.isEmpty ? 'الاسم مطلوب' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              
              // بطاقة تفاصيل الاشتراك
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تفاصيل الاشتراك',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // اختيار نوع الاشتراك
                      DropdownButtonFormField<String>(
                        value: _selectedSubscriptionType,
                        decoration: const InputDecoration(
                          labelText: 'نوع الاشتراك',
                          prefixIcon: Icon(Icons.schedule),
                          border: OutlineInputBorder(),
                        ),
                        items: _subscriptionPrices.keys.map((String type) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Text('$type - ${_formatCurrency(_subscriptionPrices[type]!)}'),
                          );
                        }).toList(),
                        // يتم تعطيل تغيير النوع في وضع التعديل لمنع إعادة تعيين التاريخ والمبلغ تلقائيًا
                        onChanged: isEditing ? null : (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedSubscriptionType = newValue;
                            });
                            _updateSubscriptionDetails();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      // عرض المبلغ
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.indigo.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.indigo.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.monetization_on, color: Colors.indigo),
                            const SizedBox(width: 8),
                            Text(
                              'المبلغ: ${_formatCurrency(_subscriptionAmount ?? 0.0)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // اختيار تاريخ الانتهاء
                      InkWell(
                        onTap: _selectEndDate,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today),
                              const SizedBox(width: 8),
                              Text(
                                'تاريخ انتهاء الاشتراك: ${DateFormat('yyyy-MM-dd').format(_selectedEndDate)}',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // حقل حالة الاشتراك
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'حالة الاشتراك',
                  prefixIcon: Icon(Icons.check_circle),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('نشط')),
                  DropdownMenuItem(value: 'expired', child: Text('منتهي')),
                  DropdownMenuItem(value: 'pending', child: Text('في الانتظار')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              
              // حقل الملاحظات
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات إضافية',
                  prefixIcon: Icon(Icons.note),
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),

              const SizedBox(height: 24),
              
              // أزرار الحفظ والإلغاء
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _saveSubscriber,
                      icon: _isLoading 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(_isLoading ? 'جاري الحفظ...' : isEditing ? 'حفظ التعديلات' : 'حفظ المشترك'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isEditing ? Colors.blue.shade700 : Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading 
                          ? null 
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.cancel),
                      label: const Text('إلغاء'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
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
}
