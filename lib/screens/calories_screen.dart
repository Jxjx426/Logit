import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logit/storage/logit_store.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/theme/theme.dart';
import 'package:logit/screens/native_features.dart'
    if (dart.library.js_interop) 'package:logit/screens/web_features.dart'
    as platform;

class CaloriesScreen extends StatefulWidget {
  const CaloriesScreen({super.key, this.importRevision = 0});

  final int importRevision;

  @override
  State<CaloriesScreen> createState() => _CaloriesScreenState();
}

class _CaloriesScreenState extends State<CaloriesScreen> {
  final _breakfastCtrl = TextEditingController();
  final _lunchCtrl = TextEditingController();
  final _dinnerCtrl = TextEditingController();
  final _snackCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();

  final int _cycleLength = 10;
  final int _targetDay = 10;

  List<CalorieRecord> _records = [];
  CalorieRecord? _todayRecord;
  DateTime? _lastLoadedDate;
  bool _recordsLoaded = false;
  bool _isSaving = false;

  DateTime get _today => DateTime.now();

  @override
  void initState() {
    super.initState();
    _lastLoadedDate = _today;
    _loadCalorieRecords();
  }

  @override
  void didUpdateWidget(CaloriesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.importRevision != widget.importRevision) _loadCalorieRecords();
  }

  @override
  void dispose() {
    _breakfastCtrl.dispose();
    _lunchCtrl.dispose();
    _dinnerCtrl.dispose();
    _snackCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  bool _datesEqual(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _loadCalorieRecords() async {
    try {
      final data = await LogitStore.instance.getAllCalorieRecords();
      if (!mounted) return;
      setState(() {
        _records = data;
        final todayMatch =
            _records.where((r) => _datesEqual(r.date, _today)).toList();
        _todayRecord = todayMatch.isNotEmpty ? todayMatch.first : null;
        _syncTodayControllers();
        _recordsLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _recordsLoaded = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Could not load calorie records.'),
        action: SnackBarAction(label: 'Retry', onPressed: _loadCalorieRecords),
      ));
    }
  }

  String _inputValue(double value, int digits) {
    final rounded = value.toStringAsFixed(digits);
    return kIsWeb && double.parse(rounded) != value ? value.toString() : rounded;
  }

  void _syncTodayControllers() {
    if (_todayRecord != null) {
      _breakfastCtrl.text = _inputValue(_todayRecord!.breakfast, 0);
      _lunchCtrl.text = _inputValue(_todayRecord!.lunch, 0);
      _dinnerCtrl.text = _inputValue(_todayRecord!.dinner, 0);
      _snackCtrl.text = _inputValue(_todayRecord!.snack, 0);
      _weightCtrl.text = _todayRecord!.weight != null
          ? _inputValue(_todayRecord!.weight!, 1)
          : '';
    } else {
      _breakfastCtrl.clear();
      _lunchCtrl.clear();
      _dinnerCtrl.clear();
      _snackCtrl.clear();
      _weightCtrl.clear();
    }
  }

  double _valueFrom(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  double get _todayTotal =>
      _valueFrom(_breakfastCtrl) +
      _valueFrom(_lunchCtrl) +
      _valueFrom(_dinnerCtrl) +
      _valueFrom(_snackCtrl);

  List<CalorieRecord> get _currentCycleRecords {
    if (_records.isEmpty) return [];
  final cycleIndex = (_records.length - 1) ~/ _cycleLength;
  final cycleStartIndex = cycleIndex * _cycleLength;
  return _records.skip(cycleStartIndex).take(_cycleLength).toList();
  }

  int get _currentCycle {
  if (_records.isEmpty) return 1;
  return ((_records.length - 1) ~/ _cycleLength) + 1;
}

  int get _currentDay {
    final currentCycle = _currentCycleRecords;
    if (currentCycle.isEmpty) return 1;
    if (_todayRecord != null) {
      final idx = currentCycle
          .indexWhere((r) => _datesEqual(r.date, _today));
      return idx >= 0 ? idx + 1 : currentCycle.length;
    }
    if (currentCycle.length >= _cycleLength) return 1;
    return currentCycle.length + 1;
  }

  double get _cycleAverage {
    final c = _currentCycleRecords;
    if (c.isEmpty) return 0;
    return c.fold(0.0, (s, r) => s + r.total) / c.length;
  }

  bool get _hasCalorieHistory => _records.isNotEmpty;

  String get _startWeightLabel {
    final w = _currentCycleRecords.where((r) => r.weight != null).toList();
    return w.isEmpty ? '--' : '${w.first.weight!.toStringAsFixed(1)} kg';
  }

  String get _currentWeightLabel {
    final w = _records.where((r) => r.weight != null).toList();
    return w.isEmpty ? '--' : '${w.last.weight!.toStringAsFixed(1)} kg';
  }

  String get _weightDifferenceLabel {
    final weights =
        _records.where((r) => r.weight != null).map((r) => r.weight!).toList();
    if (weights.length < 2) return '--';
    final diff = weights.last - weights.first;
    final prefix = diff >= 0 ? '+' : '-';
    return '$prefix${diff.abs().toStringAsFixed(1)} kg';
  }

  List<_CycleSummary> get _historyItems {
    final cycleCount = (_records.length + _cycleLength - 1) ~/ _cycleLength;
    return List.generate(cycleCount, (index) {
      final chunk =
          _records.skip(index * _cycleLength).take(_cycleLength).toList();
      final weightRecords = chunk.where((r) => r.weight != null).toList();
      final startWeight = weightRecords.isNotEmpty
          ? '${weightRecords.first.weight!.toStringAsFixed(1)}kg'
          : '--';
      final endWeight = weightRecords.isNotEmpty
          ? '${weightRecords.last.weight!.toStringAsFixed(1)}kg'
          : '--';
      final average = chunk.isEmpty
          ? 0
          : (chunk.fold(0.0, (s, r) => s + r.total) / chunk.length).round();
      final isCurrentCycle =
          index == cycleCount - 1 && chunk.length < _cycleLength;
      return _CycleSummary(
        title: 'Cycle #${index + 1}',
        startWeight: isCurrentCycle ? 'In Progress' : startWeight,
        endWeight: isCurrentCycle ? '' : endWeight,
        averageIntake: isCurrentCycle ? '' : '$average kcal',
        inProgress: isCurrentCycle,
      );
    });
  }

  Future<void> _saveTodayRecord() async {
    if (!_recordsLoaded || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await _persistTodayRecord();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the calorie record.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _persistTodayRecord() async {
    final fields = [_breakfastCtrl, _lunchCtrl, _dinnerCtrl, _snackCtrl, _weightCtrl];
    if (kIsWeb && fields.any((field) {
      final text = field.text.trim();
      return text.isNotEmpty && double.tryParse(text)?.isFinite != true;
    })) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a number or leave the field empty.')),
      );
      return;
    }
    final breakfast = _valueFrom(_breakfastCtrl);
    final lunch = _valueFrom(_lunchCtrl);
    final dinner = _valueFrom(_dinnerCtrl);
    final snack = _valueFrom(_snackCtrl);
    final weight = double.tryParse(_weightCtrl.text.trim());
    final previous = _todayRecord;
    var total = breakfast + lunch + dinner + snack;
    if (kIsWeb && previous != null &&
        previous.breakfast == breakfast && previous.lunch == lunch &&
        previous.dinner == dinner && previous.snack == snack) {
      if (previous.weight == weight) return;
      total = previous.total;
    }

    // 卡路里和体重都没填才删除
    if (breakfast == 0 &&
        lunch == 0 &&
        dinner == 0 &&
        snack == 0 &&
        total == 0 &&
        weight == null) {
      if (_todayRecord != null) {
        await LogitStore.instance.deleteCalorieRecord(_todayRecord!.id);
        if (!mounted) return;
        setState(() => _todayRecord = null);
      }
      await _loadCalorieRecords();
      return;
    }

    final record = CalorieRecord(
      id: _todayRecord?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      date: _today,
      breakfast: breakfast,
      lunch: lunch,
      dinner: dinner,
      snack: snack,
      total: total,
      weight: weight,
    );

    if (_todayRecord != null) {
      await LogitStore.instance.updateCalorieRecord(record);
    } else {
      await LogitStore.instance.insertCalorieRecord(record);
    }

    await _loadCalorieRecords();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Saved!'),
          duration: Duration(seconds: 1),
          backgroundColor: Color(0xFF6A1B9A),
        ),
      );
    }
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Padding(
        padding:
            const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: kBorder,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Cycle History',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _historyItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) =>
                    _HistoryCard(item: _historyItems[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressDots() {
    return Row(
      children: List.generate(_cycleLength, (index) {
        final completed = index < _currentDay;
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            height: 10,
            decoration: BoxDecoration(
              color: completed ? kPurple : const Color(0xFF202241),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              color: Color(0xFF8A8ACC),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: const TextStyle(color: Color(0xFF5A5A8A)),
            filled: true,
            fillColor: kCard2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_lastLoadedDate == null ||
        !_datesEqual(_lastLoadedDate!, _today)) {
      _lastLoadedDate = _today;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCalorieRecords();
      });
    }

    final canTrackWeight =
        _currentDay == 1 || _currentDay == _targetDay;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// 标题行
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('🔥 Calories',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            )),
                        SizedBox(height: 8),
                        Text('Track your 10-day cycle in style',
                            style: TextStyle(
                              color: Color(0xFF8A8ACC),
                              fontSize: 14,
                            )),
                      ],
                    ),
                  ),
                  Tooltip(
                    message: kIsWeb
                        ? 'Open SnapCal website in a new tab'
                        : 'Open SnapCal',
                    child: TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () => platform.openSnapCal(context),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: kCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: kBorder),
                        ),
                        child: const Text(
                          kIsWeb ? '📸Cal ↗' : '📸Cal',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _openHistorySheet,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kBorder),
                      ),
                      child: const Text('📜',
                          style: TextStyle(fontSize: 22)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              /// Cycle 进度卡
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A0D3A), Color(0xFF0F112B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF2A2A4A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cycle #$_currentCycle',
                                style: const TextStyle(
                                  color: kPurple,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                )),
                            const SizedBox(height: 6),
                            Text('Day $_currentDay / $_cycleLength',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                )),
                          ],
                        ),
                        Text(
                          '${(_currentDay / _cycleLength * 100).round()}%',
                          style: const TextStyle(
                            color: kCyan,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildProgressDots(),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              /// 今日卡路里输入卡
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF420067), Color(0xFF0B1431)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFF302661)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Today's Intake",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 18),
                    _buildInputField('Breakfast', _breakfastCtrl),
                    const SizedBox(height: 16),
                    _buildInputField('Lunch', _lunchCtrl),
                    const SizedBox(height: 16),
                    _buildInputField('Dinner', _dinnerCtrl),
                    const SizedBox(height: 16),
                    _buildInputField('Snack', _snackCtrl),
                    const SizedBox(height: 24),

                    /// 总计显示
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF12132A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total',
                              style: TextStyle(
                                color: Color(0xFF8A8ACC),
                                fontSize: 14,
                              )),
                          Text('${_todayTotal.round()} kcal',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    /// 保存卡路里按钮
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _recordsLoaded && !_isSaving ? _saveTodayRecord : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6A1B9A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _todayRecord != null
                              ? "Update today's intake"
                              : "Save today's intake",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              /// 空状态提示
              if (!_hasCalorieHistory) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 38),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: kBorder),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.local_fire_department_rounded,
                          size: 56, color: kPurple),
                      SizedBox(height: 18),
                      Text('No calorie records yet.',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Start your 10-day challenge today ✨',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF8A8ACC),
                            fontSize: 14,
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              /// 平均摄入卡
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF120F2E), Color(0xFF17173B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF2A2A4A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Average Intake',
                        style: TextStyle(
                          color: Color(0xFF8A8ACC),
                          fontSize: 12,
                        )),
                    const SizedBox(height: 12),
                    Text('${_cycleAverage.round()} kcal',
                        style: const TextStyle(
                          color: kPurple,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 6),
                    const Text('Current cycle average',
                        style: TextStyle(
                          color: Color(0xFF6D6E8B),
                          fontSize: 12,
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              /// 体重进度卡
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('⚖ Weight Progress',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                            child: _buildWeightRow(
                                'Start Weight', _startWeightLabel)),
                        const SizedBox(width: 14),
                        Expanded(
                            child: _buildWeightRow(
                                'Current Weight', _currentWeightLabel)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    /// ✅ 体重输入区（Day 1 或 Day 10 才显示输入框）
                    if (canTrackWeight) ...[
                      const Text('Today\'s Weight',
                          style: TextStyle(
                            color: Color(0xFF8A8ACC),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          )),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: '0.0',
                          hintStyle:
                              const TextStyle(color: Color(0xFF5A5A8A)),
                          filled: true,
                          fillColor: kCard2,
                          suffixText: 'kg',
                          suffixStyle: const TextStyle(
                              color: Color(0xFF8A8ACC), fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                        ),
                      ),
                      const SizedBox(height: 12),

                      /// ✅ 独立的 Save Weight 按钮
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _recordsLoaded && !_isSaving ? _saveTodayRecord : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Save Weight',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      const Text('Weight Tracking',
                          style: TextStyle(
                            color: Color(0xFF8A8ACC),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          )),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: kCard2,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Weight tracking is available on Days 1 & $_targetDay',
                          style: const TextStyle(
                            color: Color(0xFF8A8ACC),
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    Text('Target Day',
                        style: const TextStyle(
                          color: Color(0xFF8A8ACC),
                          fontSize: 12,
                        )),
                    const SizedBox(height: 6),
                    Text('Day $_targetDay',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 20),

                    /// 差值卡
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF161839),
                            Color(0xFF13131F)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Difference',
                                  style: TextStyle(
                                    color: Color(0xFF8A8ACC),
                                    fontSize: 12,
                                  )),
                              const SizedBox(height: 8),
                              Text(
                                _weightDifferenceLabel,
                                style: TextStyle(
                                  color:
                                      _weightDifferenceLabel.startsWith('-')
                                          ? kCyan
                                          : kOrange,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Progress',
                                  style: TextStyle(
                                    color: Color(0xFF8A8ACC),
                                    fontSize: 12,
                                  )),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_startWeightLabel,
                                      style: const TextStyle(
                                        color: Color(0xFFB0B1D7),
                                        fontWeight: FontWeight.w600,
                                      )),
                                  const SizedBox(width: 6),
                                  const Icon(
                                      Icons.arrow_downward_rounded,
                                      color: kCyan,
                                      size: 18),
                                  const SizedBox(width: 6),
                                  Text(_currentWeightLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      )),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeightRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              color: Color(0xFF8A8ACC),
              fontSize: 12,
            )),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            )),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final _CycleSummary item;
  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF2A2A4A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(item.title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              if (item.inProgress)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A304C),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text('In Progress',
                      style: TextStyle(
                        color: kCyan,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!item.inProgress) ...[
            Text('${item.startWeight} → ${item.endWeight}',
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            const SizedBox(height: 10),
            Text('Average Intake: ${item.averageIntake}',
                style: const TextStyle(
                    color: Color(0xFF8A8ACC), fontSize: 13)),
          ] else ...[
            const Text('Keep going — this cycle is still unfolding.',
                style: TextStyle(
                    color: Color(0xFF8A8ACC), fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

class _CycleSummary {
  final String title;
  final String startWeight;
  final String endWeight;
  final String averageIntake;
  final bool inProgress;

  const _CycleSummary({
    required this.title,
    required this.startWeight,
    required this.endWeight,
    required this.averageIntake,
    this.inProgress = false,
  });
}
