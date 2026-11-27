import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logit/models/transaction.dart';
import 'package:logit/storage/logit_store.dart';
import 'package:logit/theme/theme.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.importRevision = 0});

  final int importRevision;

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

  @override
  void didUpdateWidget(FinanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.importRevision != widget.importRevision) _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    try {
      final data = await LogitStore.instance.getAllTransactions();
      if (!mounted) return;
      setState(() {
        _transactions = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading transactions: $e')),
      );
    }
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
      case ExpenseCategory.FOOD: return kGold;
      case ExpenseCategory.TRANSPORT: return kCyan;
      case ExpenseCategory.SHOPPING: return kPink;
      case ExpenseCategory.OTHERS: return kPurple;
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

  Future<void> _changeDay(
    BuildContext sheet,
    DateTime day,
    Future<void> Function() change,
  ) async {
    try {
      await change();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the transaction change.')),
      );
      return;
    }
    await _loadTransactions();
    if (!mounted || !sheet.mounted || ModalRoute.of(sheet)?.isCurrent != true) {
      return;
    }
    Navigator.pop(sheet);
    _showDayDetail(day);
  }

  void _showDayDetail(DateTime day) {
    setState(() => _selectedDay = day);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: _DayDetailSheet(
          day: day,
          transactions: _txForDay(day),
          categoryIcon: _categoryIcon,
          categoryColor: _categoryColor,
          categoryLabel: _categoryLabel,
          onAdd: (tx) =>
              _changeDay(ctx, day, () => LogitStore.instance.insertTransaction(tx)),
          onEdit: (tx) =>
              _changeDay(ctx, day, () => LogitStore.instance.updateTransaction(tx)),
          onDelete: (id) =>
              _changeDay(ctx, day, () => LogitStore.instance.deleteTransaction(id)),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() => _selectedDay = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = _daysInMonth(_focusedMonth);
    final firstWeekday = _firstWeekdayOfMonth(_focusedMonth);
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: kBg,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: kPurple))
          : CustomScrollView(
              slivers: [
                /// 渐变 AppBar
                SliverAppBar(
                  expandedHeight: 120,
                  pinned: true,
                  backgroundColor: kBg,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF1A0533),
                            Color(0xFF0D0D1A),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💸  Finance',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  )),
                              const SizedBox(height: 4),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  colors: [kPurple, kCyan],
                                ).createShader(bounds),
                                child: Text(
                                  'RM ${_monthTotal.toStringAsFixed(2)}  本月花销',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
 
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                    child: Column(
                      children: [
                        /// 月份切换
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CosmicIconBtn(
                              icon: Icons.chevron_left_rounded,
                              onTap: () => setState(() => _focusedMonth =
                                  DateTime(_focusedMonth.year,
                                      _focusedMonth.month - 1)),
                            ),
                            Text(
                              DateFormat('MMMM yyyy').format(_focusedMonth),
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            CosmicIconBtn(
                              icon: Icons.chevron_right_rounded,
                              onTap: () => setState(() => _focusedMonth =
                                  DateTime(_focusedMonth.year,
                                      _focusedMonth.month + 1)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
 
                        /// 星期标题
                        Row(
                          children: ['M','T','W','T','F','S','S']
                              .asMap()
                              .entries
                              .map((e) => Expanded(
                                    child: Center(
                                      child: Text(e.value,
                                          style: TextStyle(
                                            color: (e.key >= 5)
                                                ? kPink.withOpacity(0.7)
                                                : const Color(0xFF5A5A8A),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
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
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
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
                                _selectedDay!.day == day.day &&
                                _selectedDay!.month == day.month;
                            final total = _totalForDay(day);
                            final hasData = total > 0;
 
                            return GestureDetector(
                              onTap: () => _showDayDetail(day),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  gradient: isToday
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFF6A1B9A),
                                            Color(0xFF4A148C)
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                      : isSelected
                                          ? LinearGradient(
                                              colors: [
                                                kPurple.withOpacity(0.3),
                                                kCyan.withOpacity(0.1),
                                              ],
                                            )
                                          : null,
                                  color: (!isToday && !isSelected)
                                      ? kCard
                                      : null,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isToday
                                        ? kPurple
                                        : hasData
                                            ? kPurple.withOpacity(0.3)
                                            : kBorder,
                                    width: isToday ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('${day.day}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isToday
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: isToday
                                              ? Colors.white
                                              : Colors.white70,
                                        )),
                                    if (hasData) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        'RM${total.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontSize: 8,
                                            color: kPink,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        width: 4, height: 4,
                                        decoration: const BoxDecoration(
                                            color: kPink,
                                            shape: BoxShape.circle),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
 
                        const SizedBox(height: 20),

                  const SizedBox(height: 24),

                  /// 本月总览
                        /// 本月总览卡
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1A1A3E), Color(0xFF0F0F2A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: kPurple.withOpacity(0.25)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('✨  本月总花销',
                                      style: TextStyle(
                                          color: Color(0xFF8888BB),
                                          fontSize: 13)),
                                  const SizedBox(height: 8),
                                  ShaderMask(
                                    shaderCallback: (bounds) =>
                                        const LinearGradient(
                                      colors: [kPurple, kCyan],
                                    ).createShader(bounds),
                                    child: Text(
                                      'RM ${_monthTotal.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: kPurple.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                    Icons.account_balance_wallet_rounded,
                                    color: kPurple, size: 28),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
  final Future<void> Function(Transaction) onAdd;
  final Future<void> Function(Transaction) onEdit;
  final Future<void> Function(String) onDelete;
 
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
  bool _isSaving = false;
  Transaction? _editingTx;
 
  double get _dayTotal =>
      widget.transactions.fold(0.0, (s, t) => s + t.amount);
 
  void _startEdit(Transaction t, ScrollController scrollController) {
    setState(() {
      _editingTx = t;
      _titleCtrl.text = t.title;
      _amountCtrl.text = t.amount.toString();
      _selectedCat = t.category;
      _showForm = true;
    });
    scrollController.animateTo(0,
        duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }
 
  void _toggleForm() {
    setState(() {
      _editingTx = null;
      _titleCtrl.clear();
      _amountCtrl.clear();
      _selectedCat = ExpenseCategory.FOOD;
      _showForm = !_showForm;
    });
  }
 
  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (_isSaving || title.isEmpty || amount == null || !amount.isFinite) return;
    final previous = _editingTx;
    final tx = Transaction(
      id: previous?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      category: _selectedCat,
      amount: amount,
      date: widget.day,
    );
    setState(() => _isSaving = true);
    try {
      await (previous == null ? widget.onAdd(tx) : widget.onEdit(tx));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
 
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: _showForm ? 0.92 : 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverList.list(children: [
            /// 拖拽条
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: kBorder,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
 
            /// 日期 + 总额 + 按钮
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('d MMMM yyyy, EEEE').format(widget.day),
                          style: const TextStyle(
                              color: Color(0xFF8888BB), fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [kPurple, kCyan],
                          ).createShader(bounds),
                          child: Text(
                            'RM ${_dayTotal.toStringAsFixed(2)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: _showForm ? 'Close editor' : 'Add transaction',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _toggleForm,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              kPurple.withOpacity(0.3),
                              kCyan.withOpacity(0.15),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kPurple.withOpacity(0.4)),
                        ),
                        child: Icon(
                          _showForm ? Icons.close_rounded : Icons.add_rounded,
                          color: kPurple,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
 
            /// 表单
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: _showForm
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: kCard2,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: kBorder),
                        ),
                        child: Column(
                          children: [
                            /// 分类选择
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: ExpenseCategory.values.map((cat) {
                                  final sel = _selectedCat == cat;
                                  final color = widget.categoryColor(cat);
                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedCat = cat),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? color.withOpacity(0.2)
                                            : kCard,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                        border: Border.all(
                                          color: sel
                                              ? color
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(widget.categoryIcon(cat),
                                              color: color, size: 16),
                                          const SizedBox(width: 6),
                                          Text(widget.categoryLabel(cat),
                                              style: TextStyle(
                                                color: sel
                                                    ? color
                                                    : const Color(0xFF8888BB),
                                                fontSize: 13,
                                                fontWeight: sel
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              )),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            CosmicTextField(
                                controller: _titleCtrl, hint: '项目名称'),
                            const SizedBox(height: 10),
                            CosmicTextField(
                                controller: _amountCtrl,
                                hint: '金额 (RM)',
                                isNumber: true),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF7B1FA2),
                                      Color(0xFF4A148C)
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ElevatedButton(
                                  onPressed: _isSaving ? null : _save,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  child: Text(
                                    _editingTx != null ? '✨  更新' : '✨  保存',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
 
            Divider(color: kBorder, height: 1),
          ]),
 
          /// 交易列表
          if (widget.transactions.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text('🌙', style: TextStyle(fontSize: 48)),
                    SizedBox(height: 12),
                    Text('今天还没有花销记录',
                        style: TextStyle(color: Color(0xFF8888BB), fontSize: 14)),
                    SizedBox(height: 6),
                    Text('点击右上角 + 添加',
                        style: TextStyle(color: Color(0xFF5A5A8A), fontSize: 12)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              sliver: SliverList.builder(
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
                        color: kPink.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child:
                          const Icon(Icons.delete_rounded, color: kPink),
                    ),
                    confirmDismiss: (_) async {
                      await widget.onDelete(t.id);
                      // A successful write opens a refreshed day sheet.
                      return false;
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: kCard2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                                widget.categoryIcon(t.category),
                                color: color, size: 18),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(t.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: Colors.white)),
                                const SizedBox(height: 2),
                                Text(widget.categoryLabel(t.category),
                                    style: const TextStyle(
                                        color: Color(0xFF8888BB),
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(
                            '-RM ${t.amount.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: kPink),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () => _startEdit(t, scrollController),
                            child: const Icon(Icons.edit_rounded,
                                color: Color(0xFF5A5A8A), size: 18),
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
    );
  }
}
