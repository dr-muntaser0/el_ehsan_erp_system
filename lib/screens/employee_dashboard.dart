import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import 'login_screen.dart';
import 'add_subscriber_screen.dart';
import 'dart:ui' as ui;
import 'pos_screen.dart'; // <--- تم إضافة استيراد شاشة المبيعات

// تعريف نوع المشترك ليكون Map<String, dynamic> ليتناسب مع Supabase
typedef Subscriber = Map<String, dynamic>;

// **ملاحظة:** لتبسيط الكود، قمنا بتغيير نوع البيانات في التاريخ من DateTime إلى String 
// حيث أن Supabase يقوم بإرجاع التواريخ كـ ISO 8601 String.

class EmployeeDashboard extends StatefulWidget {
  const EmployeeDashboard({super.key});

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard>
    with SingleTickerProviderStateMixin {
  
  // تغيير نوع الـ Future ليعمل مع Map<String, dynamic>
  Future<List<Subscriber>>? _subscribersFuture;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  late TabController _tabController;
  String _searchQuery = '';
  String _selectedStatusFilter = 'الكل';

  // إحصائيات
  int _totalSubscribers = 0;
  int _activeSubscribers = 0;
  int _expiredSubscribers = 0;
  int _expiringThisWeek = 0;

  // الوصول إلى عميل Supabase
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // تغيير الطول إلى 4
    _tabController = TabController(length: 4, vsync: this);
    _subscribersFuture = _fetchSubscribers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // دالة مساعدة لجلب التاريخ من الـ Map
  DateTime? _getEndDate(Subscriber s) {
    final dateString = s['end_date'] as String?;
    if (dateString == null) return null;
    try {
      return DateTime.parse(dateString);
    } catch (_) {
      return null;
    }
  }

  int _daysLeftFromDateTime(DateTime? endDate) {
    if (endDate == null) return 0;
    final now = DateTime.now();
    // استخدام difference.inDays ليكون متسقاً، مع الانتباه للوقت
    return endDate.difference(now).inDays; 
  }

  // **تعديل دالة جلب المشتركين لاستخدام Supabase**
  Future<List<Subscriber>> _fetchSubscribers() async {
    try {
      final response = await supabase
          .from('Subscribers') // اسم الجدول في Supabase
          .select()
          .order('end_date', ascending: true); // الترتيب
      
      // Supabase يرجع List<Map<String, dynamic>>
      final subscribers = List<Subscriber>.from(response);

      _updateStatistics(subscribers);
      return subscribers;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل جلب المشتركين: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return [];
    }
  }

  void _updateStatistics(List<Subscriber> subscribers) {
    setState(() {
      _totalSubscribers = subscribers.length;
      _activeSubscribers = subscribers.where((s) => s['status'] == 'active').length;
      _expiredSubscribers = subscribers.where((s) => s['status'] == 'expired').length;
      
      _expiringThisWeek = subscribers.where((s) {
        final endDate = _getEndDate(s);
        if (endDate == null) return false;
        final days = _daysLeftFromDateTime(endDate);
        return days >= 0 && days <= 7;
      }).length;
    });
  }

  void _updateUI() {
    setState(() {
      _subscribersFuture = _fetchSubscribers();
    });
  }

  List<Subscriber> _filterSubscribers(List<Subscriber> subscribers) {
    return subscribers.where((s) {
      final name = (s['name'] as String? ?? '').toLowerCase();
      final phone = s['phone'] as String? ?? '';
      final status = s['status'] as String? ?? '';
      final endDate = _getEndDate(s);
      
      bool matchesSearch = _searchQuery.isEmpty ||
          name.contains(_searchQuery.toLowerCase()) ||
          phone.contains(_searchQuery);
      
      bool matchesStatus = _selectedStatusFilter == 'الكل' ||
          (_selectedStatusFilter == 'نشط' && status == 'active') ||
          (_selectedStatusFilter == 'منتهي' && status == 'expired') ||
          (_selectedStatusFilter == 'قريب الانتهاء' &&
           _daysLeftFromDateTime(endDate) <= 7 &&
           _daysLeftFromDateTime(endDate) >= 0);
      
      return matchesSearch && matchesStatus;
    }).toList();
  }

  // **تعديل دالة تسجيل الخروج لاستخدام Supabase**
  Future<void> _logout() async {
    await supabase.auth.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  // **تعديل دالة تجديد الاشتراك لاستخدام Supabase**
  Future<void> _renewSubscription(Subscriber subscriber) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const _RenewSubscriptionDialog(),
    );

    if (result != null) {
      final currentEndDate = _getEndDate(subscriber) ?? DateTime.now();
      
      // ابدأ من اليوم إذا كان الاشتراك منتهيًا، أو من تاريخ الانتهاء الحالي إذا كان نشطًا
      DateTime newStartDate = currentEndDate.isAfter(DateTime.now())
          ? currentEndDate
          : DateTime.now();
          
      final newEndDate = newStartDate.add(Duration(days: result['days']));
      
      // تجهيز بيانات التحديث
      final currentHistory = subscriber['history'] as List<dynamic>? ?? [];
      currentHistory.add({
        'transaction_id': 'TXN_${DateTime.now().millisecondsSinceEpoch}',
        'type': 'تجديد',
        'date': DateTime.now().toIso8601String(),
        'amount': result['amount'],
        'end_date': newEndDate.toIso8601String(),
        'is_paid': true,
        'notes': 'تجديد اشتراك - ${result['type']}',
      });

      final updateData = {
        'end_date': newEndDate.toIso8601String(),
        'status': 'active',
        'last_updated': DateTime.now().toIso8601String(),
        'history': currentHistory,
      };

      // عملية التحديث في Supabase
      try {
        await supabase
            .from('Subscribers')
            .update(updateData)
            .eq('id', subscriber['id']) // يفترض وجود عمود 'id' كـ Primary Key
            .select();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم تجديد الاشتراك بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _updateUI();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل تجديد الاشتراك: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
  
  // **تعديل دالة دفع الدين لاستخدام Supabase**
  Future<void> _payDebt(Subscriber subscriber) async {
    final currentDebt = (subscriber['debts'] as num?)?.toDouble() ?? 0.0;

    if (currentDebt <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(
             content: Text('لا توجد ديون مستحقة على هذا المشترك.'),
             backgroundColor: Colors.blueGrey,
           ),
         );
        }
      return;
    }
    
    final paidAmount = await showDialog<double>(
      context: context,
      builder: (context) => _PayDebtDialog(currentDebt: currentDebt),
    );

    if (paidAmount != null && paidAmount > 0) {
      // تحديث قيمة الدين
      final newDebt = currentDebt - paidAmount;
      
      // إضافة إلى التاريخ
      final currentHistory = subscriber['history'] as List<dynamic>? ?? [];
      currentHistory.add({
        'transaction_id': 'DEBTPAY_${DateTime.now().millisecondsSinceEpoch}',
        'type': 'دفع دين',
        'date': DateTime.now().toIso8601String(),
        'amount': paidAmount,
        'debt_before': currentDebt,
        'debt_after': newDebt > 0 ? newDebt : 0.0,
        'is_paid': true,
        'notes': 'تسديد دين',
      });
      
      final updateData = {
        'debts': newDebt > 0 ? newDebt : 0.0,
        'last_updated': DateTime.now().toIso8601String(),
        'history': currentHistory,
      };

      // عملية التحديث في Supabase
      try {
        await supabase
            .from('Subscribers')
            .update(updateData)
            .eq('id', subscriber['id']) // يفترض وجود عمود 'id' كـ Primary Key
            .select();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تسجيل دفع مبلغ ${paidAmount.toStringAsFixed(2)} جنيه بنجاح.'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _updateUI();
      } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text('فشل تسجيل الدفع: $error'),
               backgroundColor: Colors.red,
             ),
           );
          }
      }
    }
  }
  
  Future<void> _showSubscriberDetails(Subscriber subscriber) async {
    await showDialog(
      context: context,
      builder: (context) => _SubscriberDetailsDialog(
        subscriber: subscriber,
        onDebtPaid: () => _payDebt(subscriber), 
      ),
    );
    _updateUI();
  }


  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة تحكم الموظف'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _updateUI,
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'logout') _logout();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'logout',
                  child: ListTile(
                    leading: Icon(Icons.logout),
                    title: Text('تسجيل الخروج'),
                  ),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'الرئيسية'),
              Tab(icon: Icon(Icons.people), text: 'المشتركين'),
              Tab(icon: Icon(Icons.shopping_cart), text: 'المبيعات'), 
              Tab(icon: Icon(Icons.bar_chart), text: 'الإحصائيات'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildDashboardTab(),
            _buildSubscribersTab(),
            const EnhancedPOSScreen(), // <--- شاشة المبيعات (يفترض أنها جاهزة)
            _buildStatisticsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            // يمكن تمرير Supabase client إلى AddSubscriberScreen إذا لزم الأمر
            final added = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddSubscriberScreen()),
            );
            if (added == true) _updateUI();
          },
          icon: const Icon(Icons.person_add),
          label: const Text('إضافة مشترك'),
          backgroundColor: Colors.indigo,
        ),
      ),
    );
  }
  
  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // بطاقات الإحصائيات السريعة
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.2,
            children: [
              _StatCard(
                title: 'إجمالي المشتركين',
                value: '$_totalSubscribers',
                icon: Icons.people,
                color: Colors.blue,
              ),
              _StatCard(
                title: 'المشتركين النشطين',
                value: '$_activeSubscribers',
                icon: Icons.check_circle,
                color: Colors.green,
              ),
              _StatCard(
                title: 'المنتهية صلاحيتهم',
                value: '$_expiredSubscribers',
                icon: Icons.cancel,
                color: Colors.red,
              ),
              _StatCard(
                title: 'قريب الانتهاء',
                value: '$_expiringThisWeek',
                icon: Icons.warning,
                color: Colors.orange,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // المشتركين قريبي الانتهاء
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'المشتركين قريبي الانتهاء (أقل من 7 أيام)',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<List<Subscriber>>(
                    future: _subscribersFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      final subscribers = snapshot.data ?? [];
                      final expiringSubscribers = subscribers.where((s) {
                        final endDate = _getEndDate(s);
                        if (endDate == null) return false;
                        final days = _daysLeftFromDateTime(endDate);
                        return days >= 0 && days <= 7;
                      }).take(5).toList();

                      if (expiringSubscribers.isEmpty) {
                        return const Text('لا يوجد مشتركين قريبي الانتهاء');
                      }

                      return Column(
                        children: expiringSubscribers.map((s) {
                          final name = s['name'] as String? ?? '—';
                          final days = _daysLeftFromDateTime(_getEndDate(s));
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.orange,
                              child: Text(
                                '$days',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(name),
                            subtitle: Text(days == 0 ? "ينتهي اليوم" : "باقي $days أيام"),
                            trailing: IconButton(
                              icon: const Icon(Icons.refresh, color: Colors.green),
                              onPressed: () => _renewSubscription(s),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscribersTab() {
    return Column(
      children: [
        // شريط البحث والفلترة
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.grey[50],
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'البحث بالاسم أو رقم الهاتف...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('فلترة حسب الحالة: '),
                  Expanded(
                    child: DropdownButton<String>(
                      value: _selectedStatusFilter,
                      isExpanded: true,
                      items: ['الكل', 'نشط', 'منتهي', 'قريب الانتهاء']
                          .map((status) => DropdownMenuItem(
                                value: status,
                                child: Text(status),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedStatusFilter = value ?? 'الكل';
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // قائمة المشتركين
        Expanded(
          child: FutureBuilder<List<Subscriber>>(
            future: _subscribersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('خطأ: ${snapshot.error}'));
              }

              final allSubscribers = snapshot.data ?? [];
              final filteredSubscribers = _filterSubscribers(allSubscribers);

              if (filteredSubscribers.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا يوجد مشتركين حسب معاييير البحث'),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredSubscribers.length,
                itemBuilder: (context, index) {
                  final s = filteredSubscribers[index];
                  final name = s['name'] as String? ?? '—';
                  final phone = s['phone'] as String? ?? '—';
                  final status = s['status'] as String? ?? 'غير محدد';
                  final endDate = _getEndDate(s);
                  final days = _daysLeftFromDateTime(endDate);

                  Color statusColor = Colors.grey;
                  String statusText = status;
                  if (status == 'active') {
                    if (days < 0) {
                      statusColor = Colors.red;
                      statusText = 'منتهي';
                    } else if (days <= 7) {
                      statusColor = Colors.orange;
                      statusText = 'قريب الانتهاء';
                    } else {
                      statusColor = Colors.green;
                      statusText = 'نشط';
                    }
                  } else if (status == 'expired') {
                    statusColor = Colors.red;
                    statusText = 'منتهي';
                  }

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: statusColor,
                        child: Text(
                          days <= 0 ? '0' : '$days',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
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
                          Text('الحالة: $statusText'),
                          Text('الانتهاء: ${endDate != null ? _dateFormat.format(endDate) : "غير محدد"}'),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (days <= 7 && days >= 0)
                            IconButton(
                              icon: const Icon(Icons.refresh, color: Colors.green),
                              onPressed: () => _renewSubscription(s),
                              tooltip: 'تجديد الاشتراك',
                            ),
                          IconButton(
                            icon: const Icon(Icons.info_outline),
                            onPressed: () => _showSubscriberDetails(s),
                            tooltip: 'عرض التفاصيل',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticsTab() {
    return FutureBuilder<List<Subscriber>>(
      future: _subscribersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final subscribers = snapshot.data ?? [];
        
        // حساب التوزيع حسب الأيام المتبقية
        final Map<String, int> daysDistribution = {
          '< 0': 0, // منتهي
          '0-7': 0, // قريب
          '8-30': 0,
          '> 30': 0,
        };
        
        for (final s in subscribers) {
          final days = _daysLeftFromDateTime(_getEndDate(s));
          if (days < 0) {
            daysDistribution['< 0'] = daysDistribution['< 0']! + 1;
          } else if (days <= 7) {
            daysDistribution['0-7'] = daysDistribution['0-7']! + 1;
          } else if (days <= 30) {
            daysDistribution['8-30'] = daysDistribution['8-30']! + 1;
          } else {
            daysDistribution['> 30'] = daysDistribution['> 30']! + 1;
          }
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الإحصائيات التفصيلية',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.indigo,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // إحصائيات عامة
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildStatRow('إجمالي المشتركين', '$_totalSubscribers'),
                      _buildStatRow('المشتركين النشطين', '$_activeSubscribers', color: Colors.green),
                      _buildStatRow('المنتهية صلاحيتهم', '$_expiredSubscribers', color: Colors.red),
                      _buildStatRow('قريب الانتهاء (أسبوع)', '$_expiringThisWeek', color: Colors.orange),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // توزيع المشتركين حسب الأيام المتبقية
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'توزيع المشتركين (حسب الأيام المتبقية)',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 16),
                      _buildStatRow('منتهي (< 0)', '${daysDistribution['< 0']}', color: Colors.red),
                      _buildStatRow('قريب الانتهاء (0-7)', '${daysDistribution['0-7']}', color: Colors.orange),
                      _buildStatRow('أقل من شهر (8-30)', '${daysDistribution['8-30']}', color: Colors.blue),
                      _buildStatRow('أكثر من شهر (> 30)', '${daysDistribution['> 30']}', color: Colors.green),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color ?? Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

// ويدجت مساعدة لبطاقة الإحصاء
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 36, color: color),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ويدجت مساعدة لتجديد الاشتراك
class _RenewSubscriptionDialog extends StatefulWidget {
  const _RenewSubscriptionDialog();

  @override
  State<_RenewSubscriptionDialog> createState() => _RenewSubscriptionDialogState();
}

class _RenewSubscriptionDialogState extends State<_RenewSubscriptionDialog> {
  String _selectedType = 'شهر'; // الافتراضي
  double _amount = 300.0; 
  int _days = 30;

  void _updateValues(String? type) {
    setState(() {
      _selectedType = type ?? 'شهر';
      if (_selectedType == 'شهر') {
        _amount = 300.0;
        _days = 30;
      } else if (_selectedType == 'شهرين') {
        _amount = 550.0;
        _days = 60;
      } else if (_selectedType == '3 أشهر') {
        _amount = 800.0;
        _days = 90;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: const Text('تجديد الاشتراك'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedType,
              decoration: const InputDecoration(
                labelText: 'نوع الاشتراك',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'شهر', child: Text('شهر (30 يوم)')),
                DropdownMenuItem(value: 'شهرين', child: Text('شهرين (60 يوم)')),
                DropdownMenuItem(value: '3 أشهر', child: Text('3 أشهر (90 يوم)')),
              ],
              onChanged: _updateValues,
            ),
            const SizedBox(height: 16),
            Text(
              'المبلغ المستحق: ${_amount.toStringAsFixed(2)} جنيه',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, {
              'type': _selectedType,
              'amount': _amount,
              'days': _days,
            }),
            child: const Text('تأكيد التجديد'),
          ),
        ],
      ),
    );
  }
}

// ويدجت مساعدة لدفع الدين
class _PayDebtDialog extends StatefulWidget {
  final double currentDebt;

  const _PayDebtDialog({required this.currentDebt});

  @override
  State<_PayDebtDialog> createState() => _PayDebtDialogState();
}

class _PayDebtDialogState extends State<_PayDebtDialog> {
  late TextEditingController _amountController;
  
  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.currentDebt.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب إدخال مبلغ صحيح أكبر من صفر')),
      );
      return;
    }
    if (amount > widget.currentDebt) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('المبلغ المدفوع أكبر من الدين المستحق: ${widget.currentDebt.toStringAsFixed(2)} جنيه')),
      );
      return;
    }
    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: const Text('دفع الدين المستحق'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'إجمالي الدين: ${widget.currentDebt.toStringAsFixed(2)} جنيه',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'المبلغ المراد دفعه',
                border: OutlineInputBorder(),
                suffixText: 'جنيه',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('تأكيد الدفع'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
        ],
      ),
    );
  }
}

// ويدجت مساعدة لعرض تفاصيل المشترك
class _SubscriberDetailsDialog extends StatelessWidget {
  final Subscriber subscriber; // تم تغيير النوع إلى Map
  final VoidCallback onDebtPaid;

  const _SubscriberDetailsDialog({
    required this.subscriber,
    required this.onDebtPaid,
  });

  Widget _buildDetailRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  // دالة مساعدة للحصول على تاريخ الانتهاء
  String _getFormattedEndDate(Subscriber s) {
    final dateString = s['end_date'] as String?;
    if (dateString == null) return "غير محدد";
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('yyyy-MM-dd').format(date);
    } catch (_) {
      return "تاريخ غير صالح";
    }
  }

  // دالة مساعدة لحساب الأيام المتبقية
  int _daysLeftFromDateTime(DateTime? endDate) {
    if (endDate == null) return 0;
    final now = DateTime.now();
    return endDate.difference(now).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final name = subscriber['name'] as String? ?? '—';
    final phone = subscriber['phone'] as String? ?? '—';
    final status = subscriber['status'] as String? ?? '—';
    final debts = (subscriber['debts'] as num?)?.toDouble() ?? 0.0;
    final endDate = subscriber['end_date'] as String?;
    final daysLeft = _daysLeftFromDateTime(endDate != null ? DateTime.tryParse(endDate) : null);
    final history = subscriber['history'] as List<dynamic>? ?? [];

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: AlertDialog(
        title: Text('تفاصيل المشترك: $name'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('الاسم', name),
              _buildDetailRow('الهاتف', phone),
              _buildDetailRow('الحالة', status == 'active' ? 'نشط' : 'منتهي', color: status == 'active' ? Colors.green : Colors.red),
              _buildDetailRow('تاريخ الانتهاء', _getFormattedEndDate(subscriber)),
              _buildDetailRow('الأيام المتبقية', daysLeft.toString(), color: daysLeft <= 7 ? Colors.orange : Colors.green),
              
              const Divider(),
              _buildDetailRow('الدين المستحق', '${debts.toStringAsFixed(2)} جنيه', color: debts > 0 ? Colors.red : Colors.green),

              if (debts > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // إغلاق شاشة التفاصيل أولاً
                      onDebtPaid(); // استدعاء دالة دفع الدين
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('دفع الدين'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                  ),
                ),
              
              const Divider(height: 24),

              Text('تاريخ المعاملات (${history.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),

              if (history.isEmpty)
                const Text('لا توجد معاملات سابقة.'),

              ...history.reversed.map((h) {
                final date = DateTime.tryParse(h['date'] as String? ?? '') ?? DateTime.now();
                return ListTile(
                  dense: true,
                  leading: Icon(
                    h['type'] == 'تجديد' ? Icons.refresh : Icons.money_off_csred,
                    color: h['type'] == 'تجديد' ? Colors.blue : Colors.red,
                  ),
                  title: Text(h['notes'] ?? h['type']),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(date)),
                  trailing: Text(
                    '${(h['amount'] as num?)?.toStringAsFixed(2) ?? '0.00'} جنيه',
                    style: TextStyle(
                      color: h['type'] == 'تجديد' ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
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
    );
  }
}
