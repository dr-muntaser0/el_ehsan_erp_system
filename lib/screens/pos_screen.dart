// lib/screens/enhanced_pos_screen.dart
import 'package:flutter/material.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

import '../state/financial_state_manager.dart';

class EnhancedPOSScreen extends StatefulWidget {
  const EnhancedPOSScreen({super.key});

  @override
  State<EnhancedPOSScreen> createState() => _EnhancedPOSScreenState();
}

class _EnhancedPOSScreenState extends State<EnhancedPOSScreen> {
  List<ParseObject> _products = [];
  List<Map<String, dynamic>> _cartItems = [];
  List<ParseObject> _subscribers = [];
  
  ParseObject? _selectedSubscriber;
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
  
  // محاسبة
  double get _subtotal => _totalAmount;
  double get _discount => double.tryParse(_discountController.text) ?? 0.0;
  double get _taxAmount => _includeTax ? (_subtotal - _discount) * _taxRate : 0.0;
  double get _grandTotal => _subtotal - _discount + _taxAmount;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _paidAmountController.dispose();
    _searchController.dispose();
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
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'المستخدم غير مسجل الدخول';
          _isLoading = false;
        });
        return;
      }

      print('جارٍ تحميل البيانات للمستخدم: ${currentUser.username}');
      
      // الحصول على tenantCompany من المستخدم
      final tenantCompany = currentUser.get<ParseObject>('tenantCompany');
      if (tenantCompany == null) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'لا توجد شركة مرتبطة بهذا الحساب';
          _isLoading = false;
        });
        return;
      }

      print('tenantCompany ID: ${tenantCompany.objectId}');
      
      // جلب المنتجات باستخدام tenantCompany بدلاً من tenantAdmin
      final productsQuery = QueryBuilder<ParseObject>(ParseObject('Products'))
        ..whereEqualTo('tenantCompany', tenantCompany.toPointer());

      final productsResponse = await productsQuery.query();
      
      print('نتيجة المنتجات: ${productsResponse.success}');
      print('عدد المنتجات: ${productsResponse.results?.length ?? 0}');
      
      if (productsResponse.success && productsResponse.results != null) {
        _products = productsResponse.results as List<ParseObject>;
        print('تم تحميل ${_products.length} منتج للشركة الحالية');
      } else {
        print('خطأ في جلب المنتجات: ${productsResponse.error?.message}');
        if (!mounted) return;
        setState(() {
          _errorMessage = 'فشل في تحميل المنتجات: ${productsResponse.error?.message}';
        });
      }

      // جلب المشتركين باستخدام tenantCompany بدلاً من tenantAdmin
      final subscribersQuery = QueryBuilder<ParseObject>(ParseObject('Subscribers'))
        ..whereEqualTo('tenantCompany', tenantCompany.toPointer());

      final subscribersResponse = await subscribersQuery.query();
      
      print('نتيجة المشتركين: ${subscribersResponse.success}');
      print('عدد المشتركين: ${subscribersResponse.results?.length ?? 0}');
      
      if (subscribersResponse.success && subscribersResponse.results != null) {
        _subscribers = subscribersResponse.results as List<ParseObject>;
        print('تم تحميل ${_subscribers.length} مشترك للشركة الحالية');
      } else {
        print('خطأ في جلب المشتركين: ${subscribersResponse.error?.message}');
        if (!mounted) return;
        if (_errorMessage.isEmpty) {
          setState(() {
            _errorMessage = 'فشل في تحميل المشتركين: ${subscribersResponse.error?.message}';
          });
        }
      }

      // تحقق إذا كانت البيانات فارغة بعد التحميل
      if (_products.isEmpty && _subscribers.isEmpty && _errorMessage.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'لا توجد بيانات لشركتك في قاعدة البيانات';
        });
      } else {
        // إعادة تعيين رسالة الخطأ إذا تم تحميل البيانات بنجاح
        if (!mounted) return;
        setState(() {
          _errorMessage = '';
        });
      }
    } catch (e) {
      print('خطأ في تحميل البيانات: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'خطأ في تحميل البيانات: $e';
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _addToCart(ParseObject product) {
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
    final product = _cartItems[index]['product'] as ParseObject;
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
    
    // تحديث المبلغ المدفوع تلقائياً
    if (_paymentMethod != 'credit') {
      _paidAmountController.text = _grandTotal.toStringAsFixed(2);
    }
    
    setState(() {});
  }

  void _showQuantityDialog(int index) {
    final item = _cartItems[index];
    final product = item['product'] as ParseObject;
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
      final currentUser = await ParseUser.currentUser() as ParseUser?;
      if (currentUser == null) throw Exception('المستخدم غير مسجل');

      // الحصول على tenantCompany
      final tenantCompany = currentUser.get<ParseObject>('tenantCompany');
      if (tenantCompany == null) throw Exception('لا توجد شركة مرتبطة');

      // إنشاء فاتورة المبيعات - التأكد من أن أسماء الحقول تتطابق مع الـ Schema
      final sale = ParseObject('Sales')
        ..set('tenantCompany', tenantCompany.toPointer()) // استخدام toPointer()
        ..set('saleDate', DateTime.now()) // استخدام saleDate بدلاً من date
        ..set('items', _cartItems.map((item) {
          final product = item['product'] as ParseObject;
          final quantity = item['quantity'] as double;
          final price = item['price'] as double;
          final total = quantity * price;
          
          return {
            'productId': product.objectId, // استخدام objectId مباشرة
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
        ..set('status', 'completed'); // إضافة حقل الحالة

      if (_selectedSubscriber != null) {
        sale.set('subscriber', _selectedSubscriber!.toPointer()); // استخدام toPointer()
        
        // تحديث ديون المشترك
        if (remainingAmount > 0) {
          final currentDebts = _selectedSubscriber!.get<num>('debts')?.toDouble() ?? 0.0;
          _selectedSubscriber!.set('debts', currentDebts + remainingAmount);
          final subscriberResponse = await _selectedSubscriber!.save();
          
          if (!subscriberResponse.success) {
            print('خطأ في تحديث ديون المشترك: ${subscriberResponse.error?.message}');
          }
          
          // تحديث State Manager
          if (mounted) {
            Provider.of<FinancialStateManager>(context, listen: false)
<<<<<<< HEAD
             .updateDebts(
               subscriberId: _selectedSubscriber!.objectId!,
               amountChange: remainingAmount,
             );
=======
              .updateDebts(remainingAmount);
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
          }
        }
      }

      // حفظ الفاتورة
      final saleResponse = await sale.save();
      
      if (saleResponse.success) {
        print('تم حفظ الفاتورة بنجاح: ${sale.objectId}');
        
        // تحديث المخزون
        for (final item in _cartItems) {
          final product = item['product'] as ParseObject;
          final quantity = item['quantity'] as double;
          final currentStock = product.get<num>('stock')?.toDouble() ?? 0.0;
          final newStock = currentStock - quantity;
          
          product.set('stock', newStock > 0 ? newStock : 0);
          final productResponse = await product.save();
          
          if (!productResponse.success) {
            print('خطأ في تحديث مخزون المنتج ${product.get<String>('name')}: ${productResponse.error?.message}');
          }
        }

        // تحديث Financial State Manager
        if (mounted) {
          Provider.of<FinancialStateManager>(context, listen: false)
<<<<<<< HEAD
            .addSale(
               amount: _grandTotal,
               customerName: _selectedSubscriber?.get<String>('name') ?? 'عميل نقدي',
               items: _cartItems,
             );
=======
            .addSale(_grandTotal);
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
        }

        // عرض الفاتورة
        await _showSaleReceipt(sale);
        
        // إعادة تعيين
        setState(() {
          _cartItems.clear();
          _selectedSubscriber = null;
          _totalAmount = 0.0;
          _paidAmountController.clear();
          _discountController.text = '0';
          _paymentMethod = 'cash'; // إعادة تعيين طريقة الدفع
        });
        
        _loadData(); // إعادة تحميل البيانات لتحديث المخزون
      } else {
        final errorMsg = saleResponse.error?.message ?? 'فشل في حفظ الفاتورة';
        print('خطأ في حفظ الفاتورة: $errorMsg');
        throw Exception(errorMsg);
      }
    } catch (e) {
      print('خطأ في إتمام البيع: $e');
      _showError('خطأ في إتمام البيع: $e');
    }
  }

  Future<void> _showSaleReceipt(ParseObject sale) async {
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
                      const Text('تمت العملية بنجاح', 
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
                        style: const TextStyle(color: Colors.grey)),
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
                ..._cartItems.map((item) {
                  final product = item['product'] as ParseObject;
                  final quantity = item['quantity'] as double;
                  final price = item['price'] as double;
                  final total = quantity * price;
                  
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(product.get<String>('name') ?? '')),
                        Text('${quantity.toStringAsFixed(1)} × ${price.toStringAsFixed(2)}'),
                        SizedBox(
                          width: 80,
                          child: Text('${total.toStringAsFixed(2)} ر.س',
                            textAlign: TextAlign.end),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 24),
                _receiptRow('المجموع الفرعي', '${_subtotal.toStringAsFixed(2)} ر.س'),
                if (_discount > 0)
                  _receiptRow('الخصم', '- ${_discount.toStringAsFixed(2)} ر.س',
                    valueColor: Colors.red),
                if (_includeTax)
                  _receiptRow('الضريبة (${(_taxRate * 100).toInt()}%)', 
                    '${_taxAmount.toStringAsFixed(2)} ر.س'),
                const Divider(),
                _receiptRow('الإجمالي', '${_grandTotal.toStringAsFixed(2)} ر.س',
                  isBold: true),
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
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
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
                      Icon(
                        Icons.error,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'حدث خطأ',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Text(
                          _errorMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('إعادة تحميل البيانات'),
                      ),
                    ],
                  ),
                )
              : (_products.isEmpty && _subscribers.isEmpty)
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'لا توجد بيانات',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'لا توجد منتجات أو مشتركين متاحين لشركتك',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: const Text('إعادة تحميل البيانات'),
                        ),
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
        // قائمة المنتجات
        Expanded(
          flex: 2,
          child: _buildProductSection(),
        ),
        
        // السلة والدفع
        Expanded(
          flex: 1,
          child: Container(
            constraints: BoxConstraints(minWidth: 300), // تحديد حد أدنى للعرض
            child: _buildCartSection(),
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildProductSection(),
          const SizedBox(height: 16),
          Container(
            constraints: BoxConstraints(minHeight: 400), // تحديد حد أدنى للارتفاع
            child: _buildCartSection(),
          ),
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
                  decoration: const InputDecoration(
                    hintText: 'البحث عن منتج...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (value) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: BoxConstraints(minWidth: 120),
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('الكل')),
                    ..._getCategories().map((cat) => 
                      DropdownMenuItem(value: cat, child: Text(cat))),
                  ],
<<<<<<< HEAD
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCategory = value);
                    }
                  },
=======
                  onChanged: (value) => setState(() => _selectedCategory = value!),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _getFilteredProducts().isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('لا توجد منتجات تطابق البحث'),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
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
                              Text(name, 
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                              Text('${price.toStringAsFixed(2)} ر.س',
                                style: const TextStyle(fontSize: 12)),
                              Text('متوفر: ${stock.toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: stock > 0 ? Colors.green : Colors.red)),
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
      color: Colors.grey[100],
      child: Column(
        children: [
          // اختيار المشترك
          Container(
            padding: const EdgeInsets.all(8),
            child: DropdownButtonFormField<ParseObject>(
              value: _selectedSubscriber,
              decoration: const InputDecoration(
                labelText: 'المشترك (اختياري)',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              ),
              items: [
                const DropdownMenuItem<ParseObject>(
                  value: null,
                  child: Text('عميل عادي'),
                ),
                ..._subscribers.map((sub) =>
                  DropdownMenuItem<ParseObject>(
                    value: sub,
                    child: Text(sub.get<String>('name') ?? ''),
                  )),
              ],
<<<<<<< HEAD
              onChanged: (value) {
                setState(() => _selectedSubscriber = value);
              },
=======
              onChanged: (value) => setState(() => _selectedSubscriber = value),
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
            ),
          ),
          
          // السلة
          Expanded(
            child: Container(
              constraints: BoxConstraints(minHeight: 200), // حد أدنى لارتفاع السلة
              child: _cartItems.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('السلة فارغة'),
                        Text('قم بإضافة منتجات من القائمة', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      final product = item['product'] as ParseObject;
                      final quantity = item['quantity'] as double;
                      final price = item['price'] as double;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          title: Text(
                            product.get<String>('name') ?? '',
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text('${price.toStringAsFixed(2)} ر.س'),
                          trailing: SizedBox(
                            width: 120,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 16),
                                  onPressed: () => _updateQuantity(index, quantity - 1),
                                ),
                                InkWell(
                                  onTap: () => _showQuantityDialog(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      quantity.toStringAsFixed(1),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 16),
                                  onPressed: () => _updateQuantity(index, quantity + 1),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                                  onPressed: () => _removeFromCart(index),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
          
          // الدفع
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _summaryRow('المجموع الفرعي', _subtotal),
                const SizedBox(height: 8),
                TextField(
                  controller: _discountController,
                  decoration: const InputDecoration(
                    labelText: 'الخصم',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _calculateTotal(),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('شامل الضريبة'),
                  value: _includeTax,
                  onChanged: (value) {
                    setState(() => _includeTax = value);
                    _calculateTotal();
                  },
                  dense: true,
                ),
                if (_includeTax) _summaryRow('الضريبة', _taxAmount),
                const Divider(),
                _summaryRow('الإجمالي', _grandTotal, isBold: true),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'طريقة الدفع',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('نقدي')),
                    DropdownMenuItem(value: 'card', child: Text('بطاقة')),
                    DropdownMenuItem(value: 'credit', child: Text('آجل')),
                  ],
                  onChanged: (value) {
<<<<<<< HEAD
                    if (value != null) {
                      setState(() {
                        _paymentMethod = value;
                        if (value == 'credit') {
                          _paidAmountController.text = '0';
                        } else {
                          _paidAmountController.text = _grandTotal.toStringAsFixed(2);
                        }
                      });
                    }
=======
                    setState(() {
                      _paymentMethod = value!;
                      if (value == 'credit') {
                        _paidAmountController.text = '0';
                      } else {
                        _paidAmountController.text = _grandTotal.toStringAsFixed(2);
                      }
                    });
>>>>>>> 393fb370e42dfa26315994a9f6f77e0f5d18c1b8
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _paidAmountController,
                  decoration: const InputDecoration(
                    labelText: 'المبلغ المدفوع',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _cartItems.isEmpty ? null : _completeSale,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('إتمام البيع',
                    style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text('${amount.toStringAsFixed(2)} ر.س',
            style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  List<ParseObject> _getFilteredProducts() {
    var filtered = _products;
    
    // فلترة حسب البحث
    final searchTerm = _searchController.text.toLowerCase();
    if (searchTerm.isNotEmpty) {
      filtered = filtered.where((p) =>
        (p.get<String>('name') ?? '').toLowerCase().contains(searchTerm)).toList();
    }
    
    // فلترة حسب الفئة
    if (_selectedCategory != 'all') {
      filtered = filtered.where((p) =>
        p.get<String>('category') == _selectedCategory).toList();
    }
    
    return filtered;
  }

  List<String> _getCategories() {
    return _products
      .map((p) => p.get<String>('category') ?? '')
      .where((c) => c.isNotEmpty)
      .toSet()
      .toList();
  }
}