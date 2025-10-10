// lib/screens/products_screen.dart
import 'package:flutter/material.dart';
// 🔴 يجب عليك التعديل هنا: استبدال Parse SDK باستيراد SabaBiz الحقيقي
// import 'package:sababiz_sdk/sababiz_sdk.dart'; // افترض أن هذا هو الاستيراد الصحيح
import 'package:parse_server_sdk/parse_server_sdk.dart'; // نستخدم Parse هنا كبديل مؤقت (Mock)

import 'dart:ui' as ui;
import '../utils/parse_extensions.dart'; // تأكد من وجود هذا المسار

// 🔴 يجب عليك التعديل هنا: تعريف الكائنات الأساسية في SabaBiz
// سنستخدم ParseObject و ParseUser كبديل مؤقت (Mock)
typedef SabaBizObject = ParseObject;
typedef SabaBizUser = ParseUser;


// 🔴 يجب عليك التعديل هنا: محاكاة فئة SabaBiz للعمليات الثابتة
class SabaBiz {
  // 🔴 يجب عليك التعديل هنا: استبدال هذه الدالة بدالة جلب المستخدم من SabaBiz
  static Future<SabaBizUser?> currentUser() async {
    return await ParseUser.currentUser() as SabaBizUser?;
  }
  
  // 🔴 يجب عليك التعديل هنا: استبدال هذه الدالة بدالة استعلام SabaBiz الفعلية
  // (نفترض أن SabaBiz تستخدم QueryBuilder مع كائنها)
  static QueryBuilder<T> query<T extends SabaBizObject>(T object) {
    return QueryBuilder<T>(object);
  }
}

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  // 🔑 استخدام SabaBizObject بدلاً من ParseObject
  List<SabaBizObject> products = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  // 🔑 تم التعديل: جلب المنتجات باستخدام SabaBiz
  Future<void> _fetchProducts() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // 🔑 استخدام SabaBiz.currentUser()
      final currentUser = await SabaBiz.currentUser();
      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          errorMessage = 'يرجى تسجيل الدخول لعرض المنتجات.';
          isLoading = false;
        });
        return;
      }
      
      // 🔑 جلب كائن الشركة المرتبط بالمستخدم
      // نفترض أن SabaBizObject تستخدم get<T>()
      final currentCompany = currentUser.get<SabaBizObject>('tenantCompany');
      if (currentCompany == null) {
        if (!mounted) return;
        setState(() {
          errorMessage = 'خطأ: المستخدم غير مرتبط بأي شركة (Tenant). يرجى التحقق من التسجيل.';
          isLoading = false;
        });
        return;
      }
      
      // 🔑 استخدام SabaBiz.query()
      final query = SabaBiz.query(SabaBizObject('Products'))
        // 🔑 شرط الفصل بين المستأجرين أصبح بناءً على الشركة
        // نفترض أن الربط يتم عبر توفير الكائن
        ..whereEqualTo('tenantCompany', currentCompany)
        ..orderByAscending('name');

      final response = await query.query();

      if (response.success && response.results != null) {
        if (!mounted) return;
        setState(() {
          // 🔑 تحويل النتائج إلى List<SabaBizObject>
          products = List<SabaBizObject>.from(response.results!);
          isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          errorMessage = response.error?.message ?? 'فشل في جلب المنتجات';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'حدث خطأ: $e';
        isLoading = false;
      });
    }
  }

  // 🔑 تم التعديل: إضافة المنتج باستخدام SabaBiz
  Future<void> _addProduct() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddProductDialog(),
    );

    if (result != null) {
      // 🔑 استخدام SabaBiz.currentUser()
      final currentUser = await SabaBiz.currentUser();
      if (currentUser == null) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('خطأ: المستخدم غير مسجل الدخول.'), backgroundColor: Colors.red),
          );
          return;
      }

      // 🔑 جلب كائن الشركة المرتبط بالمستخدم
      final currentCompany = currentUser.get<SabaBizObject>('tenantCompany');
      if (currentCompany == null) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('خطأ: المستخدم غير مرتبط بأي شركة.'), backgroundColor: Colors.red),
          );
          return;
      }

      setState(() {
        isLoading = true;
      });

      try {
        // 🔑 إنشاء كائن جديد من SabaBizObject
        final product = SabaBizObject('Products')
          ..set('name', result['name'])
          ..set('barcode', result['barcode'])
          ..set('category', result['category'])
          ..set('buyPrice', result['buyPrice'])
          ..set('sellPrice', result['sellPrice'])
          ..set('stock', result['stock'])
          ..set('minStock', result['minStock'])
          ..set('unit', result['unit'])
          ..set('description', result['description'])
          ..set('createdAt', DateTime.now().toIso8601String())
          ..set('updatedAt', DateTime.now().toIso8601String())
          // 🔑 ربط المنتج بالشركة المالكة (نفترض أن .toPointer() يعمل أو يمكنك استخدام .id إذا كانت SabaBiz تعتمد على IDs)
          ..set('tenantCompany', currentCompany);

        final response = await product.save();

        if (!mounted) return;
        if (response.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم إضافة المنتج بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
          // 🔑 إعادة جلب المنتجات لإظهار المنتج الجديد فوراً
          _fetchProducts();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ في الإضافة: ${response.error?.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // 🔑 تم التعديل: تحديث المخزون باستخدام SabaBiz
  Future<void> _updateStock(SabaBizObject product) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      // 🔑 استخدام _UpdateStockDialog
      builder: (context) => _UpdateStockDialog(product: product),
    );

    if (result != null) {
      // 🔥 استخدام safeGetDouble بدلاً من get<double> المباشر
      final currentStock = product.safeGetDouble('stock');
      final newStock = currentStock + result['quantity'];

      product.set('stock', newStock);
      product.set('updatedAt', DateTime.now().toIso8601String());

      // 🔥 استخدام safeGetList بدلاً من get<List<dynamic>> المباشر
      final stockHistory = product.safeGetList('stockHistory');
      stockHistory.add({
        'date': DateTime.now().toIso8601String(),
        'type': result['type'], // 'purchase' أو 'adjustment'
        'quantity': result['quantity'],
        'oldStock': currentStock,
        'newStock': newStock,
        'notes': result['notes'],
        'cost': result['cost'], // إجمالي التكلفة للكمية المشتراة
      });
      product.set('stockHistory', stockHistory);

      // 🔑 حفظ الكائن
      final response = await product.save();

      if (!mounted) return;
      if (response.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث المخزون بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchProducts();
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

  // 🔑 تم التعديل: حذف المنتج باستخدام SabaBiz
  Future<void> _deleteProduct(SabaBizObject product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        
        child: AlertDialog(
          title: const Text('تأكيد الحذف'),
          // 🔑 استخدام safeGetString
          content: Text('هل أنت متأكد من حذف المنتج "${product.safeGetString('name')}"؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final response = await product.delete();
      if (!mounted) return;
      if (response.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف المنتج بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchProducts();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في الحذف: ${response.error?.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getStockStatusColor(double stock, double minStock) {
    if (stock <= 0) return Colors.red;
    if (stock <= minStock) return Colors.orange;
    return Colors.green;
  }

  String _getStockStatusText(double stock, double minStock) {
    if (stock <= 0) return 'نفد المخزون';
    if (stock <= minStock) return 'مخزون منخفض';
    return 'متوفر';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المنتجات'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchProducts,
            ),
            IconButton(
              icon: const Icon(Icons.inventory),
              onPressed: () => _showLowStockReport(),
            ),
          ],
        ),
        body: _buildBody(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addProduct,
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('إضافة منتج'),
          backgroundColor: Colors.indigo,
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
              onPressed: _fetchProducts,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (products.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('لا يوجد منتجات في المخزون'),
            SizedBox(height: 8),
            Text('اضغط على "إضافة منتج" لبدء إدارة المخزون'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchProducts,
      // 🔑 المنتجات الآن هي List<SabaBizObject>
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          // 🔥 استخدام safeGetString / safeGetDouble لتجنب أخطاء النوع والقيم الفارغة
          final name = product.safeGetString('name', defaultValue: 'بدون اسم');
          final category = product.safeGetString('category', defaultValue: 'غير محدد');
          final stock = product.safeGetDouble('stock');
          final minStock = product.safeGetDouble('minStock');
          final sellPrice = product.safeGetDouble('sellPrice');
          final unit = product.safeGetString('unit', defaultValue: 'قطعة');

          final stockColor = _getStockStatusColor(stock, minStock);
          final stockStatus = _getStockStatusText(stock, minStock);

          final barcode = product.safeGetString('barcode', defaultValue: 'غير محدد');
          final buyPrice = product.safeGetDouble('buyPrice');
          final description = product.safeGetString('description');

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ExpansionTile(
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: stockColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: stockColor),
                ),
                child: Icon(
                  _getCategoryIcon(category),
                  color: stockColor,
                ),
              ),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الفئة: $category'),
                  Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: stockColor),
                      const SizedBox(width: 4),
                      Text(
                        '$stockStatus - $stock $unit',
                        style: TextStyle(color: stockColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Text('السعر: $sellPrice جنيه'),
                ],
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'update_stock':
                      _updateStock(product);
                      break;
                    case 'edit':
                      _editProduct(product);
                      break;
                    case 'delete':
                      _deleteProduct(product);
                      break;
                    case 'history':
                      _showStockHistory(product);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'update_stock',
                    child: ListTile(
                      leading: Icon(Icons.add_box),
                      title: Text('تحديث المخزون'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('تعديل'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'history',
                    child: ListTile(
                      leading: Icon(Icons.history),
                      title: Text('تاريخ المخزون'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete),
                      title: Text('حذف'),
                    ),
                  ),
                ],
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow('الباركود', barcode),
                      // 🔥 استخدام safeGetDouble
                      _buildDetailRow('سعر الشراء', '${buyPrice} جنيه'),
                      _buildDetailRow('سعر البيع', '${sellPrice} جنيه'),
                      _buildDetailRow('الحد الأدنى للمخزون', '${minStock.toStringAsFixed(1)} $unit'),
                      if (description.isNotEmpty)
                        _buildDetailRow('الوصف', description),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'مشروبات':
        return Icons.local_drink;
      case 'مأكولات':
        return Icons.fastfood;
      case 'حلويات':
        return Icons.cake;
      case 'قرطاسية':
        return Icons.edit;
      default:
        return Icons.inventory_2;
    }
  }

  // 🔑 استخدام SabaBizObject
  void _editProduct(SabaBizObject product) {
    // TODO: تنفيذ تعديل المنتج
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ميزة التعديل قيد التطوير')),
    );
  }

  // 🔑 استخدام SabaBizObject
  void _showStockHistory(SabaBizObject product) {
    // TODO: عرض تاريخ المخزون
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ميزة تاريخ المخزون قيد التطوير')),
    );
  }

  void _showLowStockReport() {
    // 🔑 المنتجات هي List<SabaBizObject>
    final lowStockProducts = products.where((p) {
      // 🔥 استخدام safeGetDouble
      final stock = p.safeGetDouble('stock');
      final minStock = p.safeGetDouble('minStock');
      return stock <= minStock;
    }).toList();

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        
        child: AlertDialog(
          title: const Text('تقرير المخزون المنخفض'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: lowStockProducts.isEmpty
                ? const Center(child: Text('جميع المنتجات متوفرة بكميات كافية'))
                : ListView.builder(
                    itemCount: lowStockProducts.length,
                    itemBuilder: (context, index) {
                      final product = lowStockProducts[index];
                      // 🔥 استخدام safeGetDouble / safeGetString
                      final stock = product.safeGetDouble('stock');
                      final unit = product.safeGetString('unit', defaultValue: 'قطعة');
                      return ListTile(
                        leading: const Icon(Icons.warning, color: Colors.orange),
                        title: Text(product.safeGetString('name')),
                        subtitle: Text('المتوفر: $stock $unit'),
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
}

// 🔑 _AddProductDialog لا تحتاج لتعديلات داخلية في المنطق
class _AddProductDialog extends StatefulWidget {
  @override
  _AddProductDialogState createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _buyPriceController = TextEditingController();
  final _sellPriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _minStockController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedCategory = 'مشروبات';
  String _selectedUnit = 'قطعة';

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _buyPriceController.dispose();
    _sellPriceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: AlertDialog(
        title: const Text('إضافة منتج جديد'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم المنتج',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _barcodeController,
                  decoration: const InputDecoration(
                    labelText: 'الباركود (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'الفئة',
                    border: OutlineInputBorder(),
                  ),
                  items: ['مشروبات', 'مأكولات', 'حلويات', 'قرطاسية', 'أخرى']
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedCategory = value!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _buyPriceController,
                        decoration: const InputDecoration(
                          labelText: 'سعر الشراء',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _sellPriceController,
                        decoration: const InputDecoration(
                          labelText: 'سعر البيع',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        decoration: const InputDecoration(
                          labelText: 'الكمية الحالية',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedUnit,
                        decoration: const InputDecoration(
                          labelText: 'الوحدة',
                          border: OutlineInputBorder(),
                        ),
                        items: ['قطعة', 'كيلو', 'لتر', 'علبة', 'كرتونة']
                            .map((unit) => DropdownMenuItem(value: unit, child: Text(unit)))
                            .toList(),
                        onChanged: (value) => setState(() => _selectedUnit = value!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _minStockController,
                  decoration: const InputDecoration(
                    labelText: 'الحد الأدنى للمخزون',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) => value?.isEmpty == true ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'الوصف (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.pop(context, {
                  'name': _nameController.text,
                  'barcode': _barcodeController.text,
                  'category': _selectedCategory,
                  // نستخدم double.parse() هنا لأنه تم التحقق من عدم فراغ الحقل في Validator
                  'buyPrice': double.parse(_buyPriceController.text),
                  'sellPrice': double.parse(_sellPriceController.text),
                  'stock': double.parse(_stockController.text),
                  'minStock': double.parse(_minStockController.text),
                  'unit': _selectedUnit,
                  'description': _descriptionController.text,
                });
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }
}

// 🔑 _UpdateStockDialog يستخدم SabaBizObject الآن
class _UpdateStockDialog extends StatefulWidget {
  final SabaBizObject product;

  const _UpdateStockDialog({required this.product});

  @override
  _UpdateStockDialogState createState() => _UpdateStockDialogState();
}

class _UpdateStockDialogState extends State<_UpdateStockDialog> {
  final _quantityController = TextEditingController();
  final _costController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedType = 'purchase';

  @override
  void dispose() {
    _quantityController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 استخدام safeGetDouble / safeGetString
    final currentStock = widget.product.safeGetDouble('stock');
    final unit = widget.product.safeGetString('unit', defaultValue: 'قطعة');

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      
      child: AlertDialog(
        title: Text('تحديث مخزون ${widget.product.safeGetString('name')}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('المخزون الحالي: $currentStock $unit'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: const InputDecoration(
                labelText: 'نوع العملية',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'purchase', child: Text('مشتريات')),
                DropdownMenuItem(value: 'adjustment', child: Text('تعديل يدوي')),
              ],
              onChanged: (value) => setState(() => _selectedType = value!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantityController,
              decoration: InputDecoration(
                labelText: 'الكمية (+/-)',
                border: const OutlineInputBorder(),
                helperText: 'استخدم - للخصم من المخزون',
              ),
              keyboardType: TextInputType.number,
            ),
            if (_selectedType == 'purchase') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _costController,
                decoration: const InputDecoration(
                  labelText: 'إجمالي التكلفة',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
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
              final quantity = double.tryParse(_quantityController.text) ?? 0;
              final cost = double.tryParse(_costController.text) ?? 0;
              
              if (quantity != 0) {
                Navigator.pop(context, {
                  'type': _selectedType,
                  'quantity': quantity,
                  'cost': cost,
                  'notes': _notesController.text,
                });
              }
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
  }
}
