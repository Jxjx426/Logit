import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:endless/models/transaction.dart';
import 'package:endless/database/database_helper.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  List<Transaction> _transactions = [];
  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    final data = await DatabaseHelper.instance.getAllTransactions();
    setState(() {
      _transactions = data;
      _isLoading = false;
    });
  }

  List<Transaction> _txForDay(DateTime day) => _transactions
      .where((t) =>
          t.date.year == day.year &&
          t.date.month == day.month &&
          t.date.day == day.day)
      .toList();

  double _totalForDay(DateTime day) =>
      _txForDay(day).fold(0.0, (s, t) => s + t.amount);

  double get _monthTotal => _daysInMonth(_focusedMonth)
      .fold(0.0, (s, d) => s + _totalForDay(d));

  List<DateTime> _daysInMonth(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0);
    return List.generate(
        last.day, (i) => DateTime(month.year, month.month, i + 1));
  }

  int _firstWeekdayOfMonth(DateTime month) =>
      (DateTime(month.year, month.month, 1).weekday - 1) % 7;

  IconData _categoryIcon(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.FOOD: return Icons.fastfood_rounded;
      case ExpenseCategory.TRANSPORT: return Icons.directions_bus_rounded;
      case ExpenseCategory.SHOPPING: return Icons.shopping_bag_rounded;
      case ExpenseCategory.OTHERS: return Icons.category_rounded;
    }
  }

  Color _categoryColor(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.FOOD: return Colors.orangeAccent;
      case ExpenseCategory.TRANSPORT: return Colors.blueAccent;
      case ExpenseCategory.SHOPPING: return Colors.pinkAccent;
      case ExpenseCategory.OTHERS: return Colors.grey;
    }
  }

  String _categoryLabel(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.FOOD: return '餐饮';
      case ExpenseCategory.TRANSPORT: return '交通';
      case ExpenseCategory.SHOPPING: return '购物';
      case ExpenseCategory.OTHERS: return '其他';
    }
  }

  void _showDayDetail(DateTime day) {
    setState(() => _selectedDay = day);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _DayDetailSheet(
        day: day,
        transactions: _txForDay(day),
        categoryIcon: _categoryIcon,
        categoryColor: _categoryColor,
        categoryLabel: _categoryLabel,
        onAdd: (tx) async {
          await DatabaseHelper.instance.insertTransaction(tx);
          await _loadTransactions();
          Navigator.pop(ctx);
          _showDayDetail(day);
        },
        onEdit: (tx) async {
          await DatabaseHelper.instance.updateTransaction(tx);
          await _loadTransactions();
          Navigator.pop(ctx);
          _showDayDetail(day);
        },
        onDelete: (id) async {
          await DatabaseHelper.instance.deleteTransaction(id);
          await _loadTransactions();
          Navigator.pop(ctx);
          _showDayDetail(day);
        },
      ),
    ).then((_) => setState(() => _selectedDay = null));
  }

  @override
  Widget build(BuildContext context) {
    final days = _daysInMonth(_focusedMonth);
    final firstWeekday = _firstWeekdayOfMonth(_focusedMonth);
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F0F),
        elevation: 0,
        centerTitle: true,
        title: const Text('Finance',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF62FCD7)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              child: Column(
                children: [
                  /// 月份切换
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _focusedMonth =
                              DateTime(_focusedMonth.year, _focusedMonth.month - 1)),
                          icon: const Icon(Icons.chevron_left_rounded,
                              color: Colors.white, size: 28),
                        ),
                        Text(
                          DateFormat('MMMM yyyy').format(_focusedMonth),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _focusedMonth =
                              DateTime(_focusedMonth.year, _focusedMonth.month + 1)),
                          icon: const Icon(Icons.chevron_right_rounded,
                              color: Colors.white, size: 28),
                        ),
                      ],
                    ),
                  ),

                  /// 星期标题
                  Row(
                    children: ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']
                        .map((d) => Expanded(
                              child: Center(
                                child: Text(d,
                                    style: TextStyle(
                                      color: (d == 'Sat' || d == 'Sun')
                                          ? Colors.redAccent.shade100
                                          : Colors.grey.shade500,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    )),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 8),

                  /// 日历格子
                  GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: firstWeekday + days.length,
                    itemBuilder: (context, index) {
                      if (index < firstWeekday) return const SizedBox();
                      final day = days[index - firstWeekday];
                      final isToday = day.year == today.year &&
                          day.month == today.month &&
                          day.day == today.day;
                      final isSelected = _selectedDay != null &&
                          _selectedDay!.year == day.year &&
                          _selectedDay!.month == day.month &&
                          _selectedDay!.day == day.day;
                      final total = _totalForDay(day);
                      final hasData = total > 0;

                      return GestureDetector(
                        onTap: () => _showDayDetail(day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF62FCD7).withOpacity(0.2)
                                : isToday
                                    ? const Color(0xFF62FCD7).withOpacity(0.08)
                                    : const Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isToday
                                  ? const Color(0xFF62FCD7)
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('${day.day}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isToday
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isToday
                                        ? const Color(0xFF62FCD7)
                                        : Colors.white,
                                  )),
                              if (hasData) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'RM${total.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      fontSize: 9,
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 4, height: 4,
                                  decoration: const BoxDecoration(
                                      color: Colors.redAccent,
                                      shape: BoxShape.circle),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  /// 本月总览
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('本月总花销',
                                style: TextStyle(color: Colors.grey, fontSize: 13)),
                            const SizedBox(height: 6),
                            Text(
                              'RM ${_monthTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF62FCD7),
                              ),
                            ),
                          ],
                        ),
                        const Icon(Icons.account_balance_wallet_rounded,
                            color: Color(0xFF62FCD7), size: 36),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ================================
// 单日详情底部抽屉
// ================================
class _DayDetailSheet extends StatefulWidget {
  final DateTime day;
  final List<Transaction> transactions;
  final IconData Function(ExpenseCategory) categoryIcon;
  final Color Function(ExpenseCategory) categoryColor;
  final String Function(ExpenseCategory) categoryLabel;
  final void Function(Transaction) onAdd;
  final void Function(Transaction) onEdit;
  final void Function(String) onDelete;

  const _DayDetailSheet({
    required this.day,
    required this.transactions,
    required this.categoryIcon,
    required this.categoryColor,
    required this.categoryLabel,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_DayDetailSheet> createState() => _DayDetailSheetState();
}

class _DayDetailSheetState extends State<_DayDetailSheet> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  ExpenseCategory _selectedCat = ExpenseCategory.FOOD;
  bool _showForm = false;
  Transaction? _editingTx; // 正在编辑的记录

  double get _dayTotal =>
      widget.transactions.fold(0.0, (s, t) => s + t.amount);

  void _startEdit(Transaction t) {
    setState(() {
      _editingTx = t;
      _titleCtrl.text = t.title;
      _amountCtrl.text = t.amount.toString();
      _selectedCat = t.category;
      _showForm = true;
    });
  }

  void _resetForm() {
    setState(() {
      _editingTx = null;
      _titleCtrl.clear();
      _amountCtrl.clear();
      _selectedCat = ExpenseCategory.FOOD;
      _showForm = false;
    });
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (title.isEmpty || amount == null) return;

    if (_editingTx != null) {
      widget.onEdit(Transaction(
        id: _editingTx!.id,
        title: title,
        category: _selectedCat,
        amount: amount,
        date: widget.day,
      ));
    } else {
      widget.onAdd(Transaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        category: _selectedCat,
        amount: amount,
        date: widget.day,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            /// 拖拽条
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(10)),
            ),

            /// 日期 + 总额 + 新增按钮
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('d MMMM yyyy, EEEE').format(widget.day),
                        style: TextStyle(
                            color: Colors.grey.shade400, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'RM ${_dayTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF62FCD7),
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      if (_showForm && _editingTx == null) {
                        _resetForm();
                      } else {
                        _resetForm();
                        setState(() => _showForm = true);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF62FCD7).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _showForm ? Icons.close_rounded : Icons.add_rounded,
                        color: const Color(0xFF62FCD7), size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            /// 新增/编辑表单
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: _showForm
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF252525),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            /// 分类选择
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: ExpenseCategory.values.map((cat) {
                                  final sel = _selectedCat == cat;
                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedCat = cat),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? widget.categoryColor(cat).withOpacity(0.2)
                                            : const Color(0xFF1E1E1E),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: sel
                                              ? widget.categoryColor(cat)
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(widget.categoryIcon(cat),
                                              color: widget.categoryColor(cat),
                                              size: 16),
                                          const SizedBox(width: 6),
                                          Text(
                                            widget.categoryLabel(cat),
                                            style: TextStyle(
                                              color: sel
                                                  ? widget.categoryColor(cat)
                                                  : Colors.grey,
                                              fontSize: 13,
                                              fontWeight: sel
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 12),

                            /// 项目名称
                            TextField(
                              controller: _titleCtrl,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: '项目名称',
                                hintStyle: TextStyle(color: Colors.grey.shade600),
                                filled: true,
                                fillColor: const Color(0xFF1E1E1E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 10),

                            /// 金额
                            TextField(
                              controller: _amountCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: '金额 (RM)',
                                hintStyle: TextStyle(color: Colors.grey.shade600),
                                filled: true,
                                fillColor: const Color(0xFF1E1E1E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 12),

                            /// 保存按钮
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton(
                                onPressed: _save,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF62FCD7),
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text(
                                  _editingTx != null ? '更新' : '保存',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            const Divider(color: Color(0xFF2A2A2A), height: 1),

            /// 交易列表
            Expanded(
              child: widget.transactions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_rounded,
                              color: Colors.grey.shade700, size: 48),
                          const SizedBox(height: 12),
                          Text('今天还没有花销记录',
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 14)),
                          const SizedBox(height: 6),
                          Text('点击右上角 + 添加',
                              style: TextStyle(
                                  color: Colors.grey.shade700, fontSize: 12)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      itemCount: widget.transactions.length,
                      itemBuilder: (context, i) {
                        final t = widget.transactions[i];
                        final color = widget.categoryColor(t.category);
                        return Dismissible(
                          key: Key(t.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.delete_rounded,
                                color: Colors.redAccent),
                          ),
                          onDismissed: (_) => widget.onDelete(t.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF252525),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(widget.categoryIcon(t.category),
                                      color: color, size: 18),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14)),
                                      const SizedBox(height: 2),
                                      Text(widget.categoryLabel(t.category),
                                          style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Text(
                                  '-RM ${t.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.redAccent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                /// 编辑按钮
                                GestureDetector(
                                  onTap: () => _startEdit(t),
                                  child: const Icon(Icons.edit_rounded,
                                      color: Colors.grey, size: 18),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}