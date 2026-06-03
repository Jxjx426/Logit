import 'package:flutter/material.dart';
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

  final int _currentCycle = 3;
  final int _currentDay = 4;
  final int _cycleLength = 10;
  final double _startWeight = 41.5;
  final double _currentWeight = 41.1;
  final int _targetDay = 10;
  final double _targetIntake = 1600;
  final List<double> _previousDailyIntake = [1500, 1450, 1420];

  @override
  void dispose() {
    _breakfastCtrl.dispose();
    _lunchCtrl.dispose();
    _dinnerCtrl.dispose();
    _snackCtrl.dispose();
    super.dispose();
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

  double get _cycleAverage {
    final accumulated = _previousDailyIntake.fold(0.0, (sum, item) => sum + item);
    return (_todayTotal + accumulated) / _currentDay;
  }

  double get _averageDifference => _cycleAverage - _targetIntake;

  bool get _hasCalories => _todayTotal > 0;

  List<_CycleSummary> get _historyItems => const [
        _CycleSummary(
          title: 'Cycle #1',
          startWeight: '41.5kg',
          endWeight: '41.0kg',
          averageIntake: '1500 kcal',
        ),
        _CycleSummary(
          title: 'Cycle #2',
          startWeight: '41.0kg',
          endWeight: '40.8kg',
          averageIntake: '1450 kcal',
        ),
        _CycleSummary(
          title: 'Cycle #3',
          startWeight: 'In Progress',
          endWeight: '',
          averageIntake: '',
          inProgress: true,
        ),
      ];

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

  Widget _buildInfoCard({
    required String label,
    required String value,
    required String subtitle,
    required Color accent,
  }) {
    return Expanded(
      child: Container(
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
            Text(label,
                style: const TextStyle(
                  color: Color(0xFF8A8ACC),
                  fontSize: 12,
                )),
            const SizedBox(height: 12),
            Text(value,
                style: TextStyle(
                  color: accent,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(height: 6),
            Text(subtitle,
                style: const TextStyle(
                  color: Color(0xFF6D6E8B),
                  fontSize: 12,
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetLabel = _averageDifference <= 0
        ? '-${_averageDifference.abs().round()} kcal'
        : '+${_averageDifference.abs().round()} kcal';
    final targetColor = _averageDifference <= 0 ? const Color(0xFF80DEEA) : kOrange;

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
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (!_hasCalories) ...[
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
              Row(
                children: [
                  _buildInfoCard(
                    label: 'Average Intake',
                    value: '${_cycleAverage.round()} kcal',
                    subtitle: 'Current cycle average',
                    accent: kPurple,
                  ),
                  const SizedBox(width: 14),
                  _buildInfoCard(
                    label: 'Target',
                    value: '${_targetIntake.round()} kcal',
                    subtitle: targetLabel,
                    accent: targetColor,
                  ),
                ],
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
                          child: _buildWeightRow('Start Weight', '$_startWeight kg'),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _buildWeightRow('Current Weight', '$_currentWeight kg'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                            children: const [
                              Text('Difference',
                                  style: TextStyle(
                                    color: Color(0xFF8A8ACC),
                                    fontSize: 12,
                                  )),
                              SizedBox(height: 8),
                              Text('-0.4 kg',
                                  style: TextStyle(
                                    color: kCyan,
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
                                children: const [
                                  Text('41.5kg',
                                      style: TextStyle(
                                        color: Color(0xFFB0B1D7),
                                        fontWeight: FontWeight.w600,
                                      )),
                                  SizedBox(width: 6),
                                  Icon(Icons.arrow_downward_rounded,
                                      color: kCyan, size: 18),
                                  SizedBox(width: 6),
                                  Text('41.1kg',
                                      style: TextStyle(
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
