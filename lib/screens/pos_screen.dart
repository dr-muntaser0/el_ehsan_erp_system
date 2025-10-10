// lib/screens/enhanced_pos_screen.dart
import 'package:flutter/material.dart';
// 🔴 يجب عليك التعديل هنا: استبدال Parse SDK باستيراد SabaBiz الحقيقي
// import 'package:sababiz_sdk/sababiz_sdk.dart'; // افترض أن هذا هو الاستيراد الصحيح
import 'package:parse_server_sdk/parse_server_sdk.dart'; // نستخدم Parse هنا كبديل مؤقت (Mock)

import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

import '../state/financial_state_manager.dart';

// 🔴 يجب عليك التعديل هنا: تعريف الكائن الأساسي في SabaBiz
// سنستخدم ParseObject كبديل مؤقت (Mock)
typedef SabaBizObject = ParseObject;

// 🔴 يجب عليك التعديل هنا: محاكاة فئة SabaBiz للعمليات الثابتة
class SabaBiz {
  // 🔴 يجب عليك التعديل هنا: استبدال هذه الدالة بدالة جلب المستخدم من SabaBiz
  static Future<SabaBizObject?> currentUser() async {
    return await ParseUser.currentUser() as SabaBizObject?;
  }
  
  // 🔴 يجب عليك التعديل هنا: استبدال هذه الدالة بدالة استعلام SabaBiz الفعلية
  static Future<ParseResponse> fetch(String className, {Map<String, dynamic>? where}) async {
    final query = QueryBuilder<SabaBizObject>(SabaBizObject(className));
    if (where != null) {
      // هذه معالجة بسيطة للشرط (ستحتاج لتطبيق منطق الشرط الفعلي لمكتبة SabaBiz هنا)
      where.forEach((key, value) {
        query.whereEqualTo(key, value is SabaBizObject ? value.toPointer() : value);
      });
    }
    return await query.query();
  }
}

class EnhancedPOSScreen extends StatefulWidget {
  const EnhancedPOSScreen({super.key});

  @override
  State<EnhancedPOSScreen> createState() => _EnhancedPOSScreenState();
}

class _EnhancedPOSScreenState extends State<EnhancedPOSScreen> {
  List<SabaBizObject> _products = [];
  List<Map<String, dynamic>> _cartItems = [];
  List<SabaBizObject> _subscribers = [];
  
  SabaBizObject? _selectedSubscriber;
  double _totalAmount = 0.0;
  double _taxRate = 0.15; // 15% ضريبة
  bool _includeTax = true;
  bool _isLoading = true;
  String _errorMessage = '';
  
  final _paidAmountController = TextEditingController();
  final _searchController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  
  String _paymentMethod = 'cash';
  String _selectedCategory = 'all';
  
  double get _subtotal => _totalAmount;
  double get _discount => double.tryParse(_discountController.text) ?? 0.0;
  double get _taxAmount => _includeTax ? (_subtotal - _discount) * _taxRate : 0.0;
  double get _grandTotal => _subtotal - _discount + _taxAmount;
  
  @override
  void initState() {
    super.initState();
    _discountController.addListener(_calculateTotal);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _paidAmountController.dispose();
    _searchController.dispose();
    _discountController.removeListener(_calculateTotal);
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // 🔴 يجب عليك التعديل هنا: استخدام SabaBiz.currentUser() بدلاً من ParseUser.currentUser()
      final currentUser = await SabaBiz.currentUser();
      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'المستخدم غير مسجل الدخول';
          _isLoading = false;
        });
        return;
      }

      // 🔴 يجب عليك التعديل هنا: قد تحتاج تغيير get<SabaBizObject> إلى get<String> إذا كان الربط يتم بالـ ID
      final tenantCompany = currentUser.get<SabaBizObject>('tenantCompany');
      if (tenantCompany == null) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'لا توجد شركة مرتبطة بهذا الحساب';
          _isLoading = false;
        });
        return;
      }
      
      // --- جلب المنتجات ---
      // 🔴 يجب عليك التعديل هنا: استبدال آلية الاستعلام بالكامل بـ SabaBiz.fetch() الحقيقية
      final productsResponse = await SabaBiz.fetch('Products',
          where: {'tenantCompany': tenantCompany} // يفترض أن tenantCompany كائن
      );
      
      if (productsResponse.success && productsResponse.results != null) {
        _products = productsResponse.results as List<SabaBizObject>;
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'فشل في تحميل المنتجات: ${productsResponse.error?.message}';
        });
      }

      // --- جلب المشتركين ---
      // 🔴 يجب عليك التعديل هنا: استبدال آلية الاستعلام بالكامل بـ SabaBiz.fetch() الحقيقية
      final subscribersResponse = await SabaBiz.fetch('Subscribers',
          where: {'tenantCompany': tenantCompany} // يفترض أن tenantCompany كائن
      );
      
      if (subscribersResponse.success && subscribersResponse.results != null) {
        _subscribers = subscribersResponse.results as List<SabaBizObject>;
      } else {
        if (!mounted) return;
        if (_errorMessage.isEmpty) {
          setState(() {
            _errorMessage = 'فشل في تحميل المشتركين: ${subscribersResponse.error?.message}';
          });
        }
      }
      
      if (_products.isEmpty && _subscribers.isEmpty && _errorMessage.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'لا توجد بيانات لشركتك في قاعدة البيانات';
        });
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage = '';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'خطأ في تحميل البيانات: $e';
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _addToCart(SabaBizObject product) {
    // 🔴 يجب عليك التعديل هنا: إذا كانت SabaBizObject لا تستخدم get<>() أو objectId، قم بتغييرها
    final existingIndex = _cartItems.indexWhere(
      (item) => item['product'].get('objectId') == product.get('objectId'),
    );
    
    final availableStock = product.get<num>('stock')?.toDouble() ?? 0.0;

    if (existingIndex >= 0) {
      final currentQty = _cartItems[existingIndex]['quantity'] as double;
      
      if (currentQty < availableStock) {
        setState(() {
          _cartItems[existingIndex]['quantity'] = currentQty + 1;
          _calculateTotal();
        });
      } else {
        _showError('الكمية المطلوبة غير متوفرة');
      }
    } else {
      if (availableStock > 0) {
        setState(() {
          _cartItems.add({
            'product': product,
            'quantity': 1.0,
            'price': product.get<num>('sellPrice')?.toDouble() ?? 0.0,
          });
          _calculateTotal();
        });
      } else {
        _showError('المنتج غير متوفر في المخزون');
      }
    }
  }

  void _removeFromCart(int index) {
    setState(() {
      _cartItems.removeAt(index);
      _calculateTotal();
    });
  }

  void _updateQuantity(int index, double quantity) {
    final product = _cartItems[index]['product'] as SabaBizObject;
    final availableStock = product.get<num>('stock')?.toDouble() ?? 0.0;
    
    if (quantity <= 0) {
      _removeFromCart(index);
    } else if (quantity <= availableStock) {
      setState(() {
        _cartItems[index]['quantity'] = quantity;
        _calculateTotal();
      });
    } else {
      _showError('الكمية المطلوبة تتجاوز المخزون');
    }
  }

  void _calculateTotal() {
    _totalAmount = 0.0;
    for (final item in _cartItems) {
      final quantity = item['quantity'] as double;
      final price = item['price'] as double;
      _totalAmount += quantity * price;
    }
    
    if (_paymentMethod != 'credit') {
      final newPaidAmount = _grandTotal.toStringAsFixed(2);
      if (_paidAmountController.text != newPaidAmount) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _paidAmountController.text = newPaidAmount;
          }
        });
      }
    }
    
    setState(() {});
  }

  void _showQuantityDialog(int index) {
    final item = _cartItems[index];
    final product = item['product'] as SabaBizObject;
    final currentQuantity = item['quantity'] as double;
    final controller = TextEditingController(text: currentQuantity.toStringAsFixed(1));

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text('تعديل كمية ${product.get<String>('name') ?? ''}'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'الكمية',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final newQuantity = double.tryParse(controller.text) ?? 0.0;
                Navigator.pop(context);
                _updateQuantity(index, newQuantity);
              },
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    ).then((_) => controller.dispose());
  }

  Future<void> _completeSale() async {
    if (_cartItems.isEmpty) {
      _showError('السلة فارغة');
      return;
    }
    
    if (_paymentMethod == 'credit' && _selectedSubscriber == null) {
      _showError('يجب اختيار مشترك للبيع الآجل');
      return;
    }

    final paidAmount = double.tryParse(_paidAmountController.text) ?? 0.0;
    final remainingAmount = _grandTotal - paidAmount;

    try {
      // 🔴 يجب عليك التعديل هنا: استخدام SabaBiz.currentUser()
      final currentUser = await SabaBiz.currentUser();
      if (currentUser == null) throw Exception('المستخدم غير مسجل');

      // 🔴 يجب عليك التعديل هنا: قراءة الـ tenantCompany
      final tenantCompany = currentUser.get<SabaBizObject>('tenantCompany');
      if (tenantCompany == null) throw Exception('لا توجد شركة مرتبطة');

      // 🔴 يجب عليك التعديل هنا: إنشاء كائن مبيعات جديد
      final sale = SabaBizObject('Sales')
        // 🔴 يجب عليك التعديل هنا: طريقة ربط الكائنات - قد تحتاج إلى استخدام id بدلاً من toPointer()
        ..set('tenantCompany', tenantCompany.toPointer())
        ..set('saleDate', DateTime.now())
        ..set('items', _cartItems.map((item) {
          final product = item['product'] as SabaBizObject;
          final quantity = item['quantity'] as double;
          final price = item['price'] as double;
          final total = quantity * price;
          
          return {
            // 🔴 يجب عليك التعديل هنا: قد تحتاج لاستخدام id بدلاً من objectId
            'productId': product.objectId, 
            'productName': product.get<String>('name') ?? 'غير معروف',
            'quantity': quantity,
            'price': price,
            'total': total,
          };
        }).toList())
        ..set('subtotal', _subtotal)
        ..set('discount', _discount)
        ..set('taxAmount', _taxAmount)
        ..set('totalAmount', _grandTotal)
        ..set('paidAmount', paidAmount)
        ..set('remainingAmount', remainingAmount)
        ..set('paymentMethod', _paymentMethod)
        ..set('status', 'completed');

      if (_selectedSubscriber != null) {
        // 🔴 يجب عليك التعديل هنا: طريقة ربط الكائنات - قد تحتاج إلى استخدام id بدلاً من toPointer()
        sale.set('subscriber', _selectedSubscriber!.toPointer());
        
        // تحديث ديون المشترك
        if (remainingAmount > 0) {
          final currentDebts = _selectedSubscriber!.get<num>('debts')?.toDouble() ?? 0.0;
          _selectedSubscriber!.set('debts', currentDebts + remainingAmount);
          // 🔴 يجب عليك التعديل هنا: التأكد من دالة حفظ الكائن (save())
          final subscriberResponse = await _selectedSubscriber!.save();
          
          if (!subscriberResponse.success) {
            print('خطأ في تحديث ديون المشترك: ${subscriberResponse.error?.message}');
          }
          
          if (mounted) {
            Provider.of<FinancialStateManager>(context, listen: false)
              .updateDebts(
                subscriberId: _selectedSubscriber!.objectId!,
                amountChange: remainingAmount,
              );
          }
        }
      }

      // 🔴 يجب عليك التعديل هنا: التأكد من دالة حفظ الكائن (save())
      final saleResponse = await sale.save();
      
      if (saleResponse.success) {
        
        // تحديث المخزون
        for (final item in _cartItems) {
          final product = item['product'] as SabaBizObject;
          final quantity = item['quantity'] as double;
          final currentStock = product.get<num>('stock')?.toDouble() ?? 0.0;
          final newStock = currentStock - quantity;
          
          product.set('stock', newStock > 0 ? newStock : 0);
          // 🔴 يجب عليك التعديل هنا: التأكد من دالة حفظ الكائن (save())
          final productResponse = await product.save();
          
          if (!productResponse.success) {
            print('خطأ في تحديث مخزون المنتج ${product.get<String>('name')}: ${productResponse.error?.message}');
          }
        }

        if (mounted) {
          Provider.of<FinancialStateManager>(context, listen: false)
            .addSale(
                amount: _grandTotal,
                customerName: _selectedSubscriber?.get<String>('name') ?? 'عميل نقدي',
                items: _cartItems,
              );
        }

        await _showSaleReceipt(sale);
        
        setState(() {
          _cartItems.clear();
          _selectedSubscriber = null;
          _totalAmount = 0.0;
          _paidAmountController.text = '0';
          _discountController.text = '0';
          _paymentMethod = 'cash';
        });
        
        _loadData();
      } else {
        final errorMsg = saleResponse.error?.message ?? 'فشل في حفظ الفاتورة';
        throw Exception(errorMsg);
      }
    } catch (e) {
      _showError('خطأ في إتمام البيع: $e');
    }
  }

  Future<void> _showSaleReceipt(SabaBizObject sale) async {
    // ... تفاصيل الإيصال ...
    await showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إيصال البيع'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 48),
                      const SizedBox(height: 8),
                      const Text('تمت العملية بنجاح', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()), style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
                const Divider(height: 24),
                if (_selectedSubscriber != null) ...[
                  _receiptRow('العميل', _selectedSubscriber!.get<String>('name') ?? ''),
                  const SizedBox(height: 8),
                ],
                const Text('المنتجات:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                // ... عرض عناصر السلة ...
                const Divider(height: 24),
                _receiptRow('المجموع الفرعي', '${_subtotal.toStringAsFixed(2)} ر.س'),
                if (_discount > 0)
                  _receiptRow('الخصم', '- ${_discount.toStringAsFixed(2)} ر.س', valueColor: Colors.red),
                if (_includeTax)
                  _receiptRow('الضريبة (${(_taxRate * 100).toInt()}%)', 
                    '${_taxAmount.toStringAsFixed(2)} ر.س'),
                const Divider(),
                _receiptRow('الإجمالي', '${_grandTotal.toStringAsFixed(2)} ر.س', isBold: true),
                _receiptRow('المدفوع', 
                  '${(double.tryParse(_paidAmountController.text) ?? 0.0).toStringAsFixed(2)} ر.س'),
                if (_grandTotal - (double.tryParse(_paidAmountController.text) ?? 0.0) > 0)
                  _receiptRow('المتبقي', 
                    '${(_grandTotal - (double.tryParse(_paidAmountController.text) ?? 0.0)).toStringAsFixed(2)} ر.س',
                    valueColor: Colors.red),
                if ((double.tryParse(_paidAmountController.text) ?? 0.0) > _grandTotal)
                  _receiptRow('الباقي', 
                    '${((double.tryParse(_paidAmountController.text) ?? 0.0) - _grandTotal).toStringAsFixed(2)} ر.س',
                    valueColor: Colors.green),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _showSuccess('يمكنك الآن طباعة الفاتورة');
              },
              icon: const Icon(Icons.print),
              label: const Text('طباعة'),
            ),
          ],
        ),
      ),
    );
  }

  // ... الدوال المساعدة الأخرى (نفس الكود السابق) ...
  Widget _receiptRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: valueColor,
          )),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Set<String> _getCategories() {
    return _products
        .map((p) => p.get<String>('category') ?? 'غير مصنف')
        .where((cat) => cat.isNotEmpty)
        .toSet();
  }

  List<SabaBizObject> _getFilteredProducts() {
    final search = _searchController.text.toLowerCase();
    
    return _products.where((product) {
      final name = product.get<String>('name')?.toLowerCase() ?? '';
      final category = product.get<String>('category')?.toLowerCase() ?? '';
      
      final matchesSearch = name.contains(search);
      final matchesCategory = _selectedCategory == 'all' || 
                              category == _selectedCategory.toLowerCase();
      
      return matchesSearch && matchesCategory;
    }).toList();
  }
  
  // ----------------------------------------------------
  // --- العرض (BUILD) ---
  // ----------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('نقطة البيع المحسّنة'),
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadData,
            ),
          ],
        ),
        body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
               ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text('حدث خطأ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Text(_errorMessage, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _loadData, child: const Text('إعادة تحميل البيانات')),
                    ],
                  ),
                )
              : (_products.isEmpty && _subscribers.isEmpty)
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('لا توجد بيانات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text('لا توجد منتجات أو مشتركين متاحين لشركتك', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey)),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _loadData, child: const Text('إعادة تحميل البيانات')),
                      ],
                    ),
                  )
              : LayoutBuilder(
                    builder: (context, constraints) {
                      return constraints.maxWidth > 600 
                        ? _buildWideLayout()
                        : _buildNarrowLayout();
                    },
                  ),
      ),
    );
  }

  Widget _buildWideLayout() {
    return Row(
      children: [
        Expanded(flex: 2, child: _buildProductSection()),
        Expanded(flex: 1, child: Container(constraints: const BoxConstraints(minWidth: 300), child: _buildCartSection())),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildProductSection(),
          const SizedBox(height: 16),
          Container(constraints: const BoxConstraints(minHeight: 400), child: _buildCartSection()),
        ],
      ),
    );
  }

  Widget _buildProductSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(hintText: 'البحث عن منتج...', prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 10)),
                  onChanged: (value) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 120),
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(4)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: 'all', child: Text('الكل')),
                      ..._getCategories().map((cat) => DropdownMenuItem(value: cat, child: Text(cat))),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCategory = value);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _getFilteredProducts().isEmpty
              ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.search_off, size: 48, color: Colors.grey), SizedBox(height: 8), Text('لا توجد منتجات تطابق البحث')]))
              : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.of(context).size.width > 1000 ? 5 : 3,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: _getFilteredProducts().length,
                    itemBuilder: (context, index) {
                      final product = _getFilteredProducts()[index];
                      final name = product.get<String>('name') ?? '';
                      final price = product.get<num>('sellPrice')?.toDouble() ?? 0.0;
                      final stock = product.get<num>('stock')?.toDouble() ?? 0.0;

                      return Card(
                        elevation: 2,
                        child: InkWell(
                          onTap: () => _addToCart(product),
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.inventory_2, size: 32, color: Colors.green),
                                const SizedBox(height: 8),
                                Text(name, style: const TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                                Text('${price.toStringAsFixed(2)} ر.س', style: const TextStyle(fontSize: 12)),
                                Text('متوفر: ${stock.toStringAsFixed(1)}', style: TextStyle(fontSize: 11, color: stock > 0 ? Colors.green : Colors.red)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildCartSection() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      color: Colors.grey[100],
      child: Column(
        children: [
          DropdownButtonFormField<SabaBizObject>(
            value: _selectedSubscriber,
            decoration: const InputDecoration(labelText: 'المشترك (اختياري)', border: OutlineInputBorder(), filled: true, fillColor: Colors.white, contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12)),
            items: [
              const DropdownMenuItem<SabaBizObject>(value: null, child: Text('عميل عادي')),
              ..._subscribers.map((sub) => DropdownMenuItem<SabaBizObject>(value: sub, child: Text(sub.get<String>('name') ?? ''))),
            ],
            onChanged: (value) {
              setState(() => _selectedSubscriber = value);
            },
          ),
          
          const SizedBox(height: 8),
          
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 200),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey[300]!)),
              child: _cartItems.isEmpty
                ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey), SizedBox(height: 8), Text('السلة فارغة'), Text('قم بإضافة منتجات من القائمة', style: TextStyle(fontSize: 12))]))
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      final product = item['product'] as SabaBizObject;
                      final quantity = item['quantity'] as double;
                      final price = item['price'] as double;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          title: Text(product.get<String>('name') ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${quantity.toStringAsFixed(1)} × ${price.toStringAsFixed(2)} ر.س = ${(quantity * price).toStringAsFixed(2)} ر.س', style: const TextStyle(fontSize: 12)),
                          trailing: SizedBox(
                            width: 140,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.remove, size: 16), onPressed: () => _updateQuantity(index, quantity - 1), constraints: const BoxConstraints(), padding: EdgeInsets.zero),
                                InkWell(
                                  onTap: () => _showQuantityDialog(index),
                                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4)), child: Text(quantity.toStringAsFixed(1), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                                ),
                                IconButton(icon: const Icon(Icons.add, size: 16), onPressed: () => _updateQuantity(index, quantity + 1), constraints: const BoxConstraints(), padding: EdgeInsets.zero),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 18), onPressed: () => _removeFromCart(index), constraints: const BoxConstraints(), padding: EdgeInsets.zero),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
          
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green)),
            child: Column(
              children: [
                _receiptRow('المجموع الفرعي', '${_subtotal.toStringAsFixed(2)} ر.س'),
                _receiptRow('الخصم', '- ${_discount.toStringAsFixed(2)} ر.س', valueColor: _discount > 0 ? Colors.red : null),
                _receiptRow('الضريبة (${(_taxRate * 100).toInt()}%)', '${_taxAmount.toStringAsFixed(2)} ر.س'),
                const Divider(),
                _receiptRow('الإجمالي النهائي', '${_grandTotal.toStringAsFixed(2)} ر.س', isBold: true, valueColor: Colors.green.shade700),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'طريقة الدفع', border: OutlineInputBorder(), filled: true, fillColor: Colors.white, contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12)),
                  items: const [DropdownMenuItem(value: 'cash', child: Text('نقدي')), DropdownMenuItem(value: 'card', child: Text('بطاقة')), DropdownMenuItem(value: 'credit', child: Text('آجل/ذمم'))],
                  onChanged: (value) {
                    setState(() {
                      _paymentMethod = value ?? 'cash';
                      if (_paymentMethod != 'credit') {
                        _paidAmountController.text = _grandTotal.toStringAsFixed(2);
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _paidAmountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'المبلغ المدفوع', border: OutlineInputBorder(), filled: true, fillColor: Colors.white, contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12)),
                  enabled: _paymentMethod != 'credit',
                  onChanged: (value) => setState(() {}),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _completeSale,
              icon: const Icon(Icons.check_circle_outline, color: Colors.white),
              label: Text(
                _paymentMethod == 'credit' ? 'إتمام البيع (آجل)' : 'إتمام البيع',
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),

          if (_cartItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Builder(
                builder: (context) {
                  final paid = double.tryParse(_paidAmountController.text) ?? 0.0;
                  final change = paid - _grandTotal;
                  
                  if (_paymentMethod == 'credit' && change < 0) {
                    return _receiptRow('المبلغ المتبقي (دين)', '${change.abs().toStringAsFixed(2)} ر.س', isBold: true, valueColor: Colors.red);
                  } else if (change > 0) {
                    return _receiptRow('الباقي/التغيير', '${change.toStringAsFixed(2)} ر.س', isBold: true, valueColor: Colors.blue);
                  } else if (change < 0 && _paymentMethod != 'credit') {
                    return _receiptRow('نقص في المبلغ المدفوع', '${change.abs().toStringAsFixed(2)} ر.س', isBold: true, valueColor: Colors.red);
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
        ],
      ),
    );
  }
}
