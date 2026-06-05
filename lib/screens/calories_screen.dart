import 'package:flutter/material.dart';
import 'package:logit/database/database_helper.dart';
import 'package:logit/models/calorie_record.dart';
import 'package:logit/theme/theme.dart';

class CaloriesScreen extends StatefulWidget {
  const CaloriesScreen({super.key});

  @override
  State<CaloriesScreen> createState() => _CaloriesScreenState();
}

class _CaloriesScreenState extends State<CaloriesScreen> {
  final _breakfastCtrl = TextEditingController();
  final _lunchCtrl = TextEditingController();
  final _dinnerCtrl = TextEditingController();
  final _snackCtrl = TextEditingController();

  final int _cycleLength = 10;
  final int _targetDay = 10;

  final _weightCtrl = TextEditingController();

  List<CalorieRecord> _records = [];
  CalorieRecord? _todayRecord;
  DateTime? _lastLoadedDate;

  DateTime get _today => DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadCalorieRecords();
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

  bool _datesEqual(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _loadCalorieRecords() async {
    final data = await DatabaseHelper.instance.getAllCalorieRecords();
    setState(() {
      _records = data;
      final todayMatch = _records.where((record) => _datesEqual(record.date, _today)).toList();
      _todayRecord = todayMatch.isNotEmpty ? todayMatch.first : null;
      _syncTodayControllers();
    });
  }

  void _syncTodayControllers() {
    if (_todayRecord != null) {
      _breakfastCtrl.text = _todayRecord!.breakfast.toStringAsFixed(0);
      _lunchCtrl.text = _todayRecord!.lunch.toStringAsFixed(0);
      _dinnerCtrl.text = _todayRecord!.dinner.toStringAsFixed(0);
      _snackCtrl.text = _todayRecord!.snack.toStringAsFixed(0);
      if (_todayRecord!.weight != null) {
        _weightCtrl.text = _todayRecord!.weight!.toStringAsFixed(1);
      } else {
        _weightCtrl.clear();
      }
    } else {
      _breakfastCtrl.clear();
      _lunchCtrl.clear();
      _dinnerCtrl.clear();
      _snackCtrl.clear();
      _weightCtrl.clear();
    }
  }

  double _valueFrom(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  double get _todayTotal {
    return _valueFrom(_breakfastCtrl) +
        _valueFrom(_lunchCtrl) +
        _valueFrom(_dinnerCtrl) +
        _valueFrom(_snackCtrl);
  }

  List<CalorieRecord> get _currentCycleRecords {
    final cycleStartIndex = (_records.length ~/ _cycleLength) * _cycleLength;
    return _records.skip(cycleStartIndex).take(_cycleLength).toList();
  }

  int get _currentCycle {
    return (_records.length ~/ _cycleLength) + 1;
  }

  int get _currentDay {
    final currentCycle = _currentCycleRecords;
    if (currentCycle.isEmpty) return 1;
    if (_todayRecord != null) {
      final todayIndex = currentCycle.indexWhere((record) => _datesEqual(record.date, _today));
      return todayIndex >= 0 ? todayIndex + 1 : currentCycle.length;
    }
    if (currentCycle.length >= _cycleLength) return 1;
    return currentCycle.length + 1;
  }

  double get _cycleAverage {
    final currentCycle = _currentCycleRecords;
    if (currentCycle.isEmpty) return 0;
    final total = currentCycle.fold(0.0, (sum, record) => sum + record.total);
    return total / currentCycle.length;
  }

  bool get _hasCalorieHistory => _records.isNotEmpty;

  String get _startWeightLabel {
    final currentCycle = _currentCycleRecords;
    final weightRecords = currentCycle.where((r) => r.weight != null).toList();
    if (weightRecords.isEmpty) return '--';
    return '${weightRecords.first.weight!.toStringAsFixed(1)} kg';
  }

  String get _currentWeightLabel {
    final weightRecords = _records.where((r) => r.weight != null).toList();
    if (weightRecords.isEmpty) return '--';
    return '${weightRecords.last.weight!.toStringAsFixed(1)} kg';
  }

  String get _weightDifferenceLabel {
    final currentWeight = _records.where((r) => r.weight != null).map((r) => r.weight!).toList();
    if (currentWeight.length < 2) return '--';
    final start = currentWeight.first;
    final current = currentWeight.last;
    final diff = current - start;
    final prefix = diff >= 0 ? '+' : '-';
    return '$prefix${diff.abs().toStringAsFixed(1)} kg';
  }

  List<_CycleSummary> get _historyItems {
    final cycleCount = (_records.length + _cycleLength - 1) ~/ _cycleLength;
    return List.generate(cycleCount, (index) {
      final chunk = _records.skip(index * _cycleLength).take(_cycleLength).toList();
      final weightRecords = chunk.where((record) => record.weight != null).toList();
      final startWeight = weightRecords.isNotEmpty ? '${weightRecords.first.weight!.toStringAsFixed(1)}kg' : '--';
      final endWeight = weightRecords.isNotEmpty ? '${weightRecords.last.weight!.toStringAsFixed(1)}kg' : '--';
      final average = chunk.isEmpty ? 0 : (chunk.fold(0.0, (sum, record) => sum + record.total) / chunk.length).round();
      final isCurrentCycle = index == cycleCount - 1 && chunk.length < _cycleLength;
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
    final breakfast = _valueFrom(_breakfastCtrl);
    final lunch = _valueFrom(_lunchCtrl);
    final dinner = _valueFrom(_dinnerCtrl);
    final snack = _valueFrom(_snackCtrl);
    final weight = double.tryParse(_weightCtrl.text.trim());
    final total = breakfast + lunch + dinner + snack;

    if (breakfast == 0 && lunch == 0 && dinner == 0 && snack == 0) {
      if (_todayRecord != null) {
        await DatabaseHelper.instance.deleteCalorieRecord(_todayRecord!.id);
      }
      setState(() {
        _todayRecord = null;
      });
      await _loadCalorieRecords();
      return;
    }

    final record = CalorieRecord(
      id: _todayRecord?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      date: _today,
      breakfast: breakfast,
      lunch: lunch,
      dinner: dinner,
      snack: snack,
      total: total,
      weight: weight,
    );

    if (_todayRecord != null) {
      await DatabaseHelper.instance.updateCalorieRecord(record);
    } else {
      await DatabaseHelper.instance.insertCalorieRecord(record);
    }

    await _loadCalorieRecords();
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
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
                child: Text(
                  'Cycle History',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _historyItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final item = _historyItems[index];
                    return _HistoryCard(item: item);
                  },
                ),
              ),
            ],
          ),
        );
      },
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
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
    // Auto-reload when date changes
    if (_lastLoadedDate == null || !_datesEqual(_lastLoadedDate!, _today)) {
      _lastLoadedDate = _today;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCalorieRecords();
      });
    }

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  GestureDetector(
                    onTap: _openHistorySheet,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kBorder),
                      ),
                      child: const Text('📜', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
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
                        Text('${(_currentDay / _cycleLength * 100).round()}%',
                            style: const TextStyle(
                              color: kCyan,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            )),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildProgressDots(),
                  ],
                ),
              ),
              const SizedBox(height: 24),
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
                    const Text('Today\'s Intake',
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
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
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _saveTodayRecord,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6A1B9A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _todayRecord != null ? 'Update today\'s intake' : 'Save today\'s intake',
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
              if (!_hasCalorieHistory) ...[
                const SizedBox(height: 24),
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
              ],
              const SizedBox(height: 24),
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
                          child: _buildWeightRow('Start Weight', _startWeightLabel),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _buildWeightRow('Current Weight', _currentWeightLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (_currentDay == 1 || _currentDay == _targetDay)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Today\'s Weight',
                              style: const TextStyle(
                                color: Color(0xFF8A8ACC),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              )),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _weightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: '0.0',
                              hintStyle: const TextStyle(color: Color(0xFF5A5A8A)),
                              filled: true,
                              fillColor: kCard2,
                              suffixText: 'kg',
                              suffixStyle: const TextStyle(color: Color(0xFF8A8ACC), fontSize: 13),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Weight Tracking',
                              style: const TextStyle(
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
                      ),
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
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF161839), Color(0xFF13131F)],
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
                              Text(_weightDifferenceLabel,
                                  style: TextStyle(
                                    color: _weightDifferenceLabel.startsWith('-') ? kCyan : kOrange,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  )),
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
                                  const Icon(Icons.arrow_downward_rounded,
                                      color: kCyan, size: 18),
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                )),
            const SizedBox(height: 10),
            Text('Average Intake: ${item.averageIntake}',
                style: const TextStyle(
                  color: Color(0xFF8A8ACC),
                  fontSize: 13,
                )),
          ] else ...[
            const Text('Keep going — this cycle is still unfolding.',
                style: TextStyle(
                  color: Color(0xFF8A8ACC),
                  fontSize: 13,
                )),
          ]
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
