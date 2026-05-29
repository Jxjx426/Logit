import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logit/models/run_log.dart';
import 'package:logit/database/database_helper.dart';

const kBg = Color(0xFF0D0D1A);
const kCard = Color(0xFF1A1A2E);
const kCard2 = Color(0xFF16213E);
const kPurple = Color(0xFFB388FF);
const kCyan = Color(0xFF80DEEA);
const kPink = Color(0xFFF48FB1);
const kGold = Color(0xFFFFD54F);
const kOrange = Color(0xFFFFAB76);
const kBorder = Color(0xFF2A2A4A);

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
      backgroundColor:  kCard,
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
                        color: kBorder,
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
                              primary: kPurple),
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
                      color: kCard2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: kPurple.withOpacity(0.4)),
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
                      child: _CosmicInputField(
                          controller: distCtrl,
                          label: '距离 (km)',
                          emoji: '🔥',
                          hint: '5.0'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CosmicInputField(
                          controller: durCtrl,
                          label: '时长 (min)',
                          emoji: '⏱️',
                          hint: '30'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
 
                _CosmicInputField(
                    controller: hrCtrl,
                    label: '平均心率 (bpm)',
                    emoji: '❤️',
                    hint: '155'),
                const SizedBox(height: 12),
 
                TextField(
                  controller: notesCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: '🌙  备注（今天感觉如何？）',
                    hintStyle: const TextStyle(
                        color: Color(0xFF5A5A8A), fontSize: 13),
                    filled: true,
                    fillColor: kCard2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kPurple),
                    ),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(height: 24),
 
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A1B9A), Color(0xFF1565C0)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        final dist =
                            double.tryParse(distCtrl.text.trim()) ?? 0;
                        final dur = int.tryParse(durCtrl.text.trim()) ?? 0;
                        final hr = int.tryParse(hrCtrl.text.trim()) ?? 0;
                        if (dist <= 0 || dur <= 0) return;
 
                        final pace = _calcPace(dist, dur);
                        final log = RunLog(
                          id: editing?.id ??
                              DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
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
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        editing != null ? '🚀  更新记录' : '🚀  保存跑步记录',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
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
                            Color(0xFF0A1628),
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
                              const Text('🏃  Running',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  )),
                              const SizedBox(height: 4),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  colors: [kCyan, kPurple],
                                ).createShader(bounds),
                                child: Text(
                                  '本月 ${_monthlyTotal.toStringAsFixed(1)} km  •  ${_runLogs.length} 次',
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
 
                /// 本月总览卡
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0A1628), Color(0xFF0F0F2A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kCyan.withOpacity(0.25)),
                      ),
                      child: Row(
                        children: [
                          const Text('🌌', style: TextStyle(fontSize: 36)),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('本月累计跑量',
                                  style: TextStyle(
                                      color: Color(0xFF8888BB),
                                      fontSize: 13)),
                              const SizedBox(height: 4),
                              ShaderMask(
                                shaderCallback: (b) =>
                                    const LinearGradient(
                                  colors: [kCyan, kPurple],
                                ).createShader(b),
                                child: Text(
                                  '${_monthlyTotal.toStringAsFixed(1)} km',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${_runLogs.length}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 24)),
                              const Text('次记录',
                                  style: TextStyle(
                                      color: Color(0xFF8888BB),
                                      fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
 
                /// 跑步记录列表
                _runLogs.isEmpty
                    ? SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🌠',
                                  style: TextStyle(fontSize: 60)),
                              const SizedBox(height: 16),
                              const Text('还没有跑步记录哦！',
                                  style: TextStyle(
                                      color: Color(0xFF8888BB),
                                      fontSize: 16)),
                              const SizedBox(height: 8),
                              const Text('点击下方按钮开始记录吧 ✨',
                                  style: TextStyle(
                                      color: Color(0xFF5A5A8A),
                                      fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final r = _runLogs[index];
                              return Dismissible(
                                key: Key(r.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: kPink.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(Icons.delete_rounded,
                                      color: kPink),
                                ),
                                onDismissed: (_) => _deleteRunLog(r.id),
                                child: _RunCard(
                                  runLog: r,
                                  onEdit: () => _showRunSheet(editing: r),
                                ),
                              );
                            },
                            childCount: _runLogs.length,
                          ),
                        ),
                      ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRunSheet(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        label: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6A1B9A), Color(0xFF1565C0)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.add_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('记录跑步',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
 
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
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          /// 头部
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
            decoration: BoxDecoration(
              color: kCyan.withOpacity(0.05),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Text('🌟', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(dateLabel,
                      style: const TextStyle(
                          color: Color(0xFF8888BB),
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ),
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: kPurple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: kPurple.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        color: kPurple, size: 14),
                  ),
                ),
              ],
            ),
          ),
 
          /// 指标
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatCell(emoji: '🔥',
                    value: runLog.distanceInKm.toStringAsFixed(2),
                    unit: 'km', label: '距离', color: kCyan),
                _divider(),
                _StatCell(emoji: '⏱️',
                    value: '${runLog.durationInMinutes}',
                    unit: 'min', label: '时长', color: kPurple),
                _divider(),
                _StatCell(emoji: '⚡',
                    value: runLog.pace.replaceAll(' /km', ''),
                    unit: '/km', label: '配速', color: kGold),
                _divider(),
                _StatCell(emoji: '❤️',
                    value: '${runLog.avgHeartRate}',
                    unit: 'bpm', label: '心率', color: kPink),
              ],
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _divider() => Container(
      height: 36, width: 1,
      color: kBorder);
}
 
class _StatCell extends StatelessWidget {
  final String emoji;
  final String value;
  final String unit;
  final String label;
  final Color color;
  const _StatCell({
    required this.emoji, required this.value,
    required this.unit, required this.label, required this.color,
  });
 
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(children: [
            TextSpan(text: value,
                style: TextStyle(color: color, fontSize: 15,
                    fontWeight: FontWeight.bold)),
            TextSpan(text: ' $unit',
                style: TextStyle(color: color.withOpacity(0.6), fontSize: 10)),
          ]),
        ),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(color: Color(0xFF5A5A8A), fontSize: 11)),
      ],
    );
  }
}
 
class _CosmicInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String emoji;
  final String hint;
  const _CosmicInputField({
    required this.controller, required this.label,
    required this.emoji, required this.hint,
  });
 
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$emoji  $label',
            style: const TextStyle(
                color: Color(0xFF8888BB), fontSize: 12,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF5A5A8A)),
            filled: true,
            fillColor: kCard2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kPurple),
            ),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}