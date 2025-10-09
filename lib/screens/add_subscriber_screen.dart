import 'package:flutter/material.dart';
// ⚠️ تم استبدال استيراد Parse Server بـ Supabase
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

// الحصول على عميل Supabase
final supabase = Supabase.instance.client;

class AddSubscriberScreen extends StatefulWidget {
  // تم تغيير نوع العميل من ParseObject إلى خريطة Map<String, dynamic>
  final Map<String, dynamic>? client;
  
  // افتراض: يتم تمرير معرف المالك/الشركة (tenantId) عند إضافة مشترك جديد
  // يمكنك تعديل هذا حسب طريقة جلبك لمعرف الشركة من المستخدم الحالي في تطبيقك
  final String? tenantId; 

  const AddSubscriberScreen({super.key, this.client, this.tenantId});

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
  // تم استخدام double لتمثيل المبلغ
  double? _subscriptionAmount; 
  bool _isLoading = false;
  
  bool get isEditing => widget.client != null;
  // يجب توفير معرف الشركة في وضع الإضافة (غير التعديل)
  String? get currentTenantId => isEditing ? widget.client!['tenant_id'] as String? : widget.tenantId;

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
    // استخدام replaceAll للتخلص من مسافات البادئة الإضافية
    return formatter.format(amount).trim();
  }

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      // ⚠️ الوصول إلى البيانات يتم مباشرة عبر مفتاح الخريطة
      _nameController.text = widget.client!['name'] as String? ?? '';
      _phoneController.text = widget.client!['phone'] as String? ?? '';
      _notesController.text = widget.client!['notes'] as String? ?? '';
      _selectedStatus = widget.client!['status'] as String? ?? 'active';
      
      // التعامل مع الأرقام (num) وتحويلها إلى double
      _subscriptionAmount = (widget.client!['subscription_amount'] as num?)?.toDouble() ?? _subscriptionPrices['شهري']!;
      
      _selectedSubscriptionType = widget.client!['subscription_type'] as String? ?? 'شهري';
      
      // Supabase يخزن التواريخ كـ String (ISO 8601)
      final endDateString = widget.client!['end_date'] as String?;
      _selectedEndDate = endDateString != null ? DateTime.parse(endDateString) : DateTime.now().add(const Duration(days: 30));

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

  // #######################################################################
  // دالة الحفظ باستخدام Supabase
  // #######################################################################
  Future<void> _saveSubscriber() async {
    if (!_formKey.currentState!.validate()) return;
    
    // ⚠️ التحقق من معرف الشركة/المالك
    if (currentTenantId == null) {
      _showErrorMessage('خطأ في تحديد هوية الشركة/المالك. لا يمكن الحفظ.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. تجهيز البيانات كخريطة (Map)
      final data = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'status': _selectedStatus,
        // Supabase يفضل استخدام تواريخ ISO 8601 (String)
        'last_updated': DateTime.now().toIso8601String(), 
        'end_date': _selectedEndDate.toIso8601String(),
        'subscription_type': _selectedSubscriptionType,
        'subscription_amount': _subscriptionAmount,
        'notes': _notesController.text.trim(),
        'tenant_id': currentTenantId, // ✅ ربط السجل بمعرف الشركة
      };

      if (!isEditing) {
        // بيانات خاصة بالإضافة (Insert)
        data['registration_date'] = DateTime.now().toIso8601String();
        data['debts'] = 0.0;
        data['history'] = [
          {
            'transaction_id': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
            'type': 'اشتراك',
            'date': DateTime.now().toIso8601String(),
            'amount': _subscriptionAmount,
            'end_date': _selectedEndDate.toIso8601String(),
            'is_paid': _selectedStatus == 'active',
            'notes': 'اشتراك جديد - $_selectedSubscriptionType',
          }
        ];
        
        // 2. تنفيذ عملية الإضافة (Insert)
        await supabase.from('Subscribers').insert(data);
        _showSuccessMessage('تم إضافة المشترك بنجاح!');

      } else {
        // 3. تنفيذ عملية التعديل (Update)
        final subscriberId = widget.client!['id']; // افتراض أن المفتاح الأساسي هو 'id'
        if (subscriberId == null) throw Exception('Subscriber ID missing for update.');

        await supabase
            .from('Subscribers')
            .update(data)
            .eq('id', subscriberId); // تحديد الصف المراد تعديله

        _showSuccessMessage('تم تعديل المشترك بنجاح!');
      }

      // تمرير true لتحديث القائمة بعد الحفظ/التعديل
      if (mounted) {
        Navigator.pop(context, true); 
      }
    } on PostgrestException catch (e) {
      _showErrorMessage('خطأ في قاعدة البيانات: ${e.message}');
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
