import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logit/storage/logit_store.dart';
import 'package:logit/models/calorie_cycle.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/theme/theme.dart';
import 'package:logit/screens/native_features.dart'
    if (dart.library.js_interop) 'package:logit/screens/web_features.dart'
    as platform;

class CaloriesScreen extends StatefulWidget {
  const CaloriesScreen({super.key, this.importRevision = 0, this.store});

  final int importRevision;
  final LogitStore? store;

  @override
  State<CaloriesScreen> createState() => _CaloriesScreenState();
}

class _CaloriesScreenState extends State<CaloriesScreen> {
  final _breakfastCtrl = TextEditingController();
  final _lunchCtrl = TextEditingController();
  final _dinnerCtrl = TextEditingController();
  final _snackCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();

  static const int _cycleLength = CalorieCycle.length;
  final int _targetDay = 10;

  List<CalorieRecord> _records = [];
  List<CalorieCycle> _cycles = [];
  int _todayIndex = 0;
  CalorieRecord? _todayRecord;
  DateTime? _lastLoadedDate;
  DateTime? _recordDay;
  int _loadSequence = 0;
  bool _recordsLoaded = false;
  bool _isSaving = false;

  DateTime get _today => DateTime.now();
  LogitStore get _store => widget.store ?? LogitStore.instance;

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

  Future<void> _loadCalorieRecords({
    bool preserveMealDraft = false,
    bool preserveWeightDraft = false,
    String? insertedId,
  }) async {
    final sequence = ++_loadSequence;
    try {
      final data = await _store.getAllCalorieRecords();
      if (!mounted || sequence != _loadSequence) return;
      setState(() {
        final today = _today;
        final index = data.indexWhere((r) => _datesEqual(r.date, today));
        final selected = index < 0 ? null : data[index];
        final previous = _todayRecord;
        final sameTarget = _recordDay != null && _datesEqual(_recordDay!, today) &&
            (selected?.id == previous?.id ||
                (previous == null && insertedId != null && selected?.id == insertedId));
        final wasDayOne = _currentDay == 1;
        _records = data;
        _todayRecord = selected;
        _recordDay = today;
        _lastLoadedDate = today;
        if (kIsWeb) {
          _cycles = CalorieCycle.fromOrderedRecords(data);
          // An unsaved day normally appends. Imported future days can follow it.
          final sortDate = today.toIso8601String();
          final later = index < 0 ? data.indexWhere((record) {
            final stored = record.storedDate ?? record.date.toIso8601String();
            return stored.compareTo(sortDate) > 0;
          }) : -1;
          _todayIndex = index >= 0 ? index : (later >= 0 ? later : data.length);
        }
        _syncTodayControllers(
          preserveMealDraft: preserveMealDraft && sameTarget,
          preserveWeightDraft: preserveWeightDraft && sameTarget && wasDayOne &&
              _currentDay == 1 && previous?.weight == selected?.weight,
        );
        _recordsLoaded = true;
      });
    } catch (_) {
      if (!mounted || sequence != _loadSequence) return;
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

  void _syncTodayControllers({
    required bool preserveMealDraft,
    required bool preserveWeightDraft,
  }) {
    final record = _todayRecord;
    if (!preserveMealDraft) {
      _breakfastCtrl.text = record == null ? '' : _inputValue(record.breakfast, 0);
      _lunchCtrl.text = record == null ? '' : _inputValue(record.lunch, 0);
      _dinnerCtrl.text = record == null ? '' : _inputValue(record.dinner, 0);
      _snackCtrl.text = record == null ? '' : _inputValue(record.snack, 0);
    }
    if (kIsWeb && _currentDay != 1) {
      _weightCtrl.clear();
    } else if (!preserveWeightDraft) {
      final weight = record?.weight;
      _weightCtrl.text = weight == null ? '' : _inputValue(weight, 1);
    }
  }

  double _valueFrom(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  double get _todayTotal =>
      _valueFrom(_breakfastCtrl) +
      _valueFrom(_lunchCtrl) +
      _valueFrom(_dinnerCtrl) +
      _valueFrom(_snackCtrl);

  CalorieCycle? get _webCycle {
    final index = _todayIndex ~/ _cycleLength;
    return index < _cycles.length ? _cycles[index] : null;
  }

  List<CalorieRecord> get _currentCycleRecords {
    if (kIsWeb) return _webCycle?.records ?? [];
    if (_records.isEmpty) return [];
    final cycleIndex = (_records.length - 1) ~/ _cycleLength;
    final cycleStartIndex = cycleIndex * _cycleLength;
    return _records.skip(cycleStartIndex).take(_cycleLength).toList();
  }

  int get _currentCycle {
    if (kIsWeb) return _todayIndex ~/ _cycleLength + 1;
    if (_records.isEmpty) return 1;
    return ((_records.length - 1) ~/ _cycleLength) + 1;
  }

  int get _currentDay {
    if (kIsWeb) return _todayIndex % _cycleLength + 1;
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
    if (kIsWeb) return _weightLabel(_webCycle?.startWeight, '--');
    final w = _currentCycleRecords.where((r) => r.weight != null).toList();
    return w.isEmpty ? '--' : '${w.first.weight!.toStringAsFixed(1)} kg';
  }

  String get _currentWeightLabel {
    if (kIsWeb) return _weightLabel(_webCycle?.endWeight, 'Pending');
    final w = _records.where((r) => r.weight != null).toList();
    return w.isEmpty ? '--' : '${w.last.weight!.toStringAsFixed(1)} kg';
  }

  String get _weightDifferenceLabel {
    if (kIsWeb) return _changeLabel(_webCycle?.weightChange);
    final weights =
        _records.where((r) => r.weight != null).map((r) => r.weight!).toList();
    if (weights.length < 2) return '--';
    final diff = weights.last - weights.first;
    final prefix = diff >= 0 ? '+' : '-';
    return '$prefix${diff.abs().toStringAsFixed(1)} kg';
  }

  List<_CycleSummary> get _historyItems {
    if (kIsWeb) {
      return [
        for (final cycle in _cycles)
          _CycleSummary(
            title: 'Cycle #${cycle.number}',
            startWeight: _weightLabel(cycle.startWeight, '--'),
            endWeight: _weightLabel(cycle.endWeight, 'Pending'),
            weightChange: _changeLabel(cycle.weightChange),
            averageIntake: '${(cycle.records.fold(0.0, (s, r) => s + r.total) / cycle.records.length).round()} kcal',
            inProgress: !cycle.isComplete,
            firstRecord: cycle.firstRecord,
          ),
      ];
    }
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
    if (kIsWeb && !_datesEqual(_recordDay!, _today)) {
      await _loadCalorieRecords();
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _persistTodayRecord();
    } catch (_) {
      if (kIsWeb) await _loadCalorieRecords(preserveMealDraft: true, preserveWeightDraft: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the calorie record.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _persistTodayRecord() async {
    final fields = [_breakfastCtrl, _lunchCtrl, _dinnerCtrl, _snackCtrl];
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
    final previous = _todayRecord;
    final weight = kIsWeb ? previous?.weight : double.tryParse(_weightCtrl.text.trim());
    final total = breakfast + lunch + dinner + snack;
    if (kIsWeb && previous != null &&
        previous.breakfast == breakfast && previous.lunch == lunch &&
        previous.dinner == dinner && previous.snack == snack) {
      return;
    }

    // 卡路里和体重都没填才删除
    if (breakfast == 0 &&
        lunch == 0 &&
        dinner == 0 &&
        snack == 0 &&
        total == 0 &&
        weight == null) {
      if (previous == null) return;
      if (!kIsWeb) {
        await _store.deleteCalorieRecord(previous.id);
        if (!mounted) return;
        setState(() => _todayRecord = null);
        await _loadCalorieRecords();
        return;
      }
    }

    final record = CalorieRecord(
      id: _todayRecord?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      date: kIsWeb && previous != null ? previous.date : _today,
      breakfast: breakfast,
      lunch: lunch,
      dinner: dinner,
      snack: snack,
      total: total,
      weight: weight,
    );

    if (previous != null) {
      if (kIsWeb) {
        await _store.updateCalorieIntake(record);
      } else {
        await _store.updateCalorieRecord(record);
      }
    } else {
      await _store.insertCalorieRecord(record);
    }

    await _loadCalorieRecords(
      preserveWeightDraft: kIsWeb,
      insertedId: previous == null ? record.id : null,
    );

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

  Future<void> _saveTodayWeight() async {
    if (!_recordsLoaded || _isSaving || _currentDay != 1) return;
    final today = _today;
    if (!_datesEqual(_recordDay!, today)) {
      await _loadCalorieRecords();
      return;
    }
    final weight = double.tryParse(_weightCtrl.text.trim());
    if (weight == null || !weight.isFinite || weight <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a weight greater than zero.')),
      );
      return;
    }
    final first = _todayRecord;
    final newId = first == null ? today.millisecondsSinceEpoch.toString() : null;
    setState(() => _isSaving = true);
    try {
      if (first == null) {
        await _store.insertCycleStartWeight(CalorieRecord(
          id: newId!,
          date: today,
          breakfast: 0, lunch: 0, dinner: 0, snack: 0, total: 0,
          weight: weight,
        ));
      } else {
        await _store.updateCycleStartWeight(first.id, weight, expectedWeight: first.weight);
      }
      await _loadCalorieRecords(preserveMealDraft: true, insertedId: newId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Day 1 weight saved.')),
        );
      }
    } catch (_) {
      await _loadCalorieRecords(preserveMealDraft: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Review the current Day 1 record and try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editHistoryWeight(BuildContext sheet, _CycleSummary cycle) async {
    final first = cycle.firstRecord!;
    final changed = await showDialog<bool>(
      context: sheet,
      builder: (_) => _DayOneWeightDialog(
        cycleTitle: cycle.title,
        firstRecord: first,
        onSave: (weight) => _store.updateCycleStartWeight(
          first.id, weight, expectedWeight: first.weight,
        ),
      ),
    );
    if (!mounted) return;
    await _loadCalorieRecords(
      preserveMealDraft: true,
      preserveWeightDraft: changed != true || first.id != _todayRecord?.id,
    );
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(builder: (sheet, refreshSheet) {
        final items = _historyItems;
        return Padding(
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
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final id = item.firstRecord?.id;
                  return _HistoryCard(
                    key: id == null ? null : ValueKey('cycle-summary-$id'),
                    item: item,
                    onEditWeight: id == null ? null : () async {
                      await _editHistoryWeight(sheet, item);
                      if (sheet.mounted) refreshSheet(() {});
                    },
                  );
                },
              ),
            ),
          ],
        ),
        );
      }),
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
          enabled: !kIsWeb || _recordsLoaded,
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
      if (kIsWeb) _recordsLoaded = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCalorieRecords();
      });
    }

    final canTrackWeight = kIsWeb
        ? _recordsLoaded && _currentDay == 1
        : _currentDay == 1 || _currentDay == _targetDay;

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
                  Tooltip(
                    message: 'Cycle History',
                    child: GestureDetector(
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
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF12132A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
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
                                kIsWeb ? 'End Weight' : 'Current Weight', _currentWeightLabel)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    /// ✅ 体重输入区（Day 1 或 Day 10 才显示输入框）
                    if (canTrackWeight) ...[
                      const Text(kIsWeb ? 'Day 1 weight' : 'Today\'s Weight',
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
                          onPressed: _recordsLoaded && !_isSaving
                              ? (kIsWeb ? _saveTodayWeight : _saveTodayRecord)
                              : null,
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
                          kIsWeb
                              ? 'Weight is recorded on Day 1 of each cycle.'
                              : 'Weight tracking is available on Days 1 & $_targetDay',
                          style: const TextStyle(
                            color: Color(0xFF8A8ACC),
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (!kIsWeb) ...[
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
                    ],

                    /// 差值卡
                    Container(
                      width: double.infinity,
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
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 12,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(kIsWeb ? 'Weight Change' : 'Difference',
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
                                      kIsWeb ? Icons.arrow_forward_rounded : Icons.arrow_downward_rounded,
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
  final VoidCallback? onEditWeight;
  const _HistoryCard({super.key, required this.item, this.onEditWeight});

  @override
  Widget build(BuildContext context) {
    final editLabel = item.firstRecord?.weight == null
        ? 'Add Day 1 weight' : 'Edit Day 1 weight';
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
          if (item.firstRecord != null) ...[
            for (final entry in [
              ('Start Weight', item.startWeight),
              ('End Weight', item.endWeight),
              ('Weight Change', item.weightChange!),
              ('Average Intake', item.averageIntake),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(entry.$1, style: const TextStyle(color: Color(0xFF8A8ACC)))),
                    Text(entry.$2),
                  ],
                ),
              ),
            Tooltip(
              message: '${item.title}: $editLabel',
              child: TextButton.icon(
                key: ValueKey('cycle-weight-${item.firstRecord!.id}'),
                onPressed: onEditWeight,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(editLabel),
              ),
            ),
          ] else if (!item.inProgress) ...[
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
  final CalorieRecord? firstRecord;
  final String? weightChange;

  const _CycleSummary({
    required this.title,
    required this.startWeight,
    required this.endWeight,
    required this.averageIntake,
    this.inProgress = false,
    this.firstRecord,
    this.weightChange,
  });
}

String _weightLabel(double? value, String missing) =>
    value == null ? missing : '${value.toStringAsFixed(1)} kg';

String _changeLabel(double? value) => value == null
    ? 'Pending'
    : '${value < 0 ? '-' : '+'}${value.abs().toStringAsFixed(1)} kg';

class _DayOneWeightDialog extends StatefulWidget {
  const _DayOneWeightDialog({
    required this.cycleTitle,
    required this.firstRecord,
    required this.onSave,
  });

  final String cycleTitle;
  final CalorieRecord firstRecord;
  final Future<void> Function(double) onSave;

  @override
  State<_DayOneWeightDialog> createState() => _DayOneWeightDialogState();
}

class _DayOneWeightDialogState extends State<_DayOneWeightDialog> {
  late final _input = TextEditingController(text: widget.firstRecord.weight?.toString() ?? '');
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final weight = double.tryParse(_input.text.trim());
    if (weight == null || !weight.isFinite || weight <= 0) {
      setState(() => _error = 'Enter a weight greater than zero.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await widget.onSave(weight);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save. Close the editor and check the current Day 1 record.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.cycleTitle),
        content: TextField(
          controller: _input,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Day 1 weight (kg)',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
        ],
      ),
    );
  }
}
