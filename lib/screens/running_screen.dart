import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:endless/models/run_log.dart';
import 'package:endless/database/database_helper.dart';

class RunningScreen extends StatefulWidget {
  const RunningScreen({super.key});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  List<RunLog> _runLogs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRunLogs();
  }

  Future<void> _loadRunLogs() async {
    final data = await DatabaseHelper.instance.getAllRunLogs();
    setState(() {
      _runLogs = data;
      _isLoading = false;
    });
  }

  double get _monthlyTotal {
    final now = DateTime.now();
    return _runLogs
        .where((r) => r.date.year == now.year && r.date.month == now.month)
        .fold(0.0, (s, r) => s + r.distanceInKm);
  }

  String _calcPace(double distanceKm, int durationMinutes) {
    if (distanceKm <= 0) return '--:--';
    final secondsPerKm = (durationMinutes * 60) / distanceKm;
    final mins = secondsPerKm ~/ 60;
    final secs = (secondsPerKm % 60).round();
    return "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  }

  void _showRunSheet({RunLog? editing}) {
    final distCtrl = TextEditingController(
        text: editing != null ? editing.distanceInKm.toString() : '');
    final durCtrl = TextEditingController(
        text: editing != null ? editing.durationInMinutes.toString() : '');
    final hrCtrl = TextEditingController(
        text: editing != null ? editing.avgHeartRate.toString() : '');
    final notesCtrl = TextEditingController();
    DateTime selectedDate = editing?.date ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                /// 拖拽条
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade700,
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Text(editing != null ? '✏️' : '🏃',
                        style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Text(
                      editing != null ? '编辑跑步记录' : '记录新的跑步',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                /// 日期选择
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                              primary: Color(0xFFFFB347)),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) setSheet(() => selectedDate = picked);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF252525),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.orangeAccent.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            color: Colors.orangeAccent, size: 18),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('d MMMM yyyy, EEEE').format(selectedDate),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                /// 距离 + 时长
                Row(
                  children: [
                    Expanded(
                      child: _InputField(
                          controller: distCtrl,
                          label: '距离 (km)',
                          emoji: '🔥',
                          hint: '5.0',
                          isNumber: true),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InputField(
                          controller: durCtrl,
                          label: '时长 (min)',
                          emoji: '⏱️',
                          hint: '30',
                          isNumber: true),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                /// 心率
                _InputField(
                    controller: hrCtrl,
                    label: '平均心率 (bpm)',
                    emoji: '❤️',
                    hint: '155',
                    isNumber: true),
                const SizedBox(height: 12),

                /// 备注
                TextField(
                  controller: notesCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: '✍️  备注（今天感觉如何？）',
                    hintStyle: TextStyle(
                        color: Colors.grey.shade600, fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFF252525),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(height: 24),

                /// 保存
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      final dist = double.tryParse(distCtrl.text.trim()) ?? 0;
                      final dur = int.tryParse(durCtrl.text.trim()) ?? 0;
                      final hr = int.tryParse(hrCtrl.text.trim()) ?? 0;
                      if (dist <= 0 || dur <= 0) return;

                      final pace = _calcPace(dist, dur);
                      final log = RunLog(
                        id: editing?.id ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        distanceInKm: dist,
                        durationInMinutes: dur,
                        pace: '$pace /km',
                        avgHeartRate: hr,
                        date: selectedDate,
                      );

                      if (editing != null) {
                        await DatabaseHelper.instance.updateRunLog(log);
                      } else {
                        await DatabaseHelper.instance.insertRunLog(log);
                      }
                      await _loadRunLogs();
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      editing != null ? '💾  更新记录' : '💾  保存跑步记录',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteRunLog(String id) async {
    await DatabaseHelper.instance.deleteRunLog(id);
    await _loadRunLogs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F0F),
        elevation: 0,
        centerTitle: true,
        title: const Text('Running',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRunSheet(),
        backgroundColor: Colors.orangeAccent,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded),
        label: const Text('记录跑步',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.orangeAccent))
          : Column(
              children: [
                /// 本月跑量
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.orangeAccent.withOpacity(0.2),
                        Colors.deepOrange.withOpacity(0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.orangeAccent.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Text('🏅', style: TextStyle(fontSize: 36)),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('本月累计跑量',
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(
                            '${_monthlyTotal.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.orangeAccent,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${_runLogs.length} 次',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18)),
                          const Text('跑步记录',
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),

                /// 列表
                Expanded(
                  child: _runLogs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🏃',
                                  style: TextStyle(fontSize: 60)),
                              const SizedBox(height: 16),
                              const Text('还没有跑步记录哦！',
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 16)),
                              const SizedBox(height: 8),
                              Text('点击下方按钮开始记录吧 ✨',
                                  style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 13)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding:
                              const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: _runLogs.length,
                          itemBuilder: (context, index) {
                            final r = _runLogs[index];
                            return Dismissible(
                              key: Key(r.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                margin: const EdgeInsets.only(bottom: 14),
                                padding:
                                    const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color:
                                      Colors.redAccent.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(Icons.delete_rounded,
                                    color: Colors.redAccent),
                              ),
                              onDismissed: (_) => _deleteRunLog(r.id),
                              child: _RunCard(
                                runLog: r,
                                onEdit: () => _showRunSheet(editing: r),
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

/// 跑步记录卡片
class _RunCard extends StatelessWidget {
  final RunLog runLog;
  final VoidCallback onEdit;

  const _RunCard({required this.runLog, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        DateFormat('d MMM yyyy  •  EEEE').format(runLog.date);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          /// 卡片头
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withOpacity(0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Text('🏃', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(dateLabel,
                      style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ),
                /// 编辑按钮
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        color: Colors.grey, size: 16),
                  ),
                ),
              ],
            ),
          ),

          /// 四大指标
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatCell(
                    emoji: '🔥',
                    value: runLog.distanceInKm.toStringAsFixed(2),
                    unit: 'km',
                    label: '距离',
                    color: const Color(0xFF62FCD7)),
                _divider(),
                _StatCell(
                    emoji: '⏱️',
                    value: '${runLog.durationInMinutes}',
                    unit: 'min',
                    label: '时长',
                    color: Colors.blueAccent),
                _divider(),
                _StatCell(
                    emoji: '⚡',
                    value: runLog.pace.replaceAll(' /km', ''),
                    unit: '/km',
                    label: '配速',
                    color: Colors.yellowAccent),
                _divider(),
                _StatCell(
                    emoji: '❤️',
                    value: '${runLog.avgHeartRate}',
                    unit: 'bpm',
                    label: '心率',
                    color: Colors.redAccent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
      height: 40,
      width: 1,
      color: Colors.white.withOpacity(0.06));
}

class _StatCell extends StatelessWidget {
  final String emoji;
  final String value;
  final String unit;
  final String label;
  final Color color;

  const _StatCell({
    required this.emoji,
    required this.value,
    required this.unit,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(children: [
            TextSpan(
                text: value,
                style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            TextSpan(
                text: ' $unit',
                style: TextStyle(
                    color: color.withOpacity(0.7), fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 4),
        Text(label,
            style:
                TextStyle(color: Colors.grey.shade500, fontSize: 11)),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String emoji;
  final String hint;
  final bool isNumber;

  const _InputField({
    required this.controller,
    required this.label,
    required this.emoji,
    required this.hint,
    this.isNumber = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$emoji  $label',
            style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade700),
            filled: true,
            fillColor: const Color(0xFF252525),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}