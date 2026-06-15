import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logit/models/run_log.dart';
import 'package:logit/database/database_helper.dart';
import 'package:logit/theme/theme.dart';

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
    try {
      final data = await DatabaseHelper.instance.getAllRunLogs();
      setState(() {
        _runLogs = data;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading run logs: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading run logs: $e')),
        );
      }
    }
  }

  double get _monthlyTotal {
    final now = DateTime.now();
    return _runLogs
        .where((r) => r.date.year == now.year && r.date.month == now.month)
        .fold(0.0, (s, r) => s + r.distanceInKm);
  }

  String _calcPace(double distanceKm, int durationSeconds) {
    if (distanceKm <= 0 || durationSeconds <= 0) return '--:--';
  
    // 直接用总秒数除以公里数，得到每公里需要多少秒
    final secondsPerKm = durationSeconds / distanceKm;
    
    final mins = secondsPerKm ~/ 60;
    final secs = (secondsPerKm % 60).round();
    
    return "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  }

  void _showRunSheet({RunLog? editing}) {
    final distCtrl = TextEditingController(
        text: editing != null ? editing.distanceInKm.toString() : '');
    
    // Convert total minutes to MM:SS format
    final durationSeconds = editing?.durationInSeconds ?? 0;
    String durationString = '';
    if (editing != null && durationSeconds > 0) {
      final m = durationSeconds ~/ 60;
      final s = durationSeconds % 60;
      durationString = "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
    }

    final durCtrl = TextEditingController(text: durationString);
    final hrCtrl = TextEditingController(
        text: editing != null ? editing.avgHeartRate.toString() : '');
    final notesCtrl = TextEditingController(
      text: editing?.notes ?? '',
    );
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
                      child: CosmicInputField(
                          controller: distCtrl,
                          label: '距离 (km)',
                          emoji: '🔥',
                          hint: '5.0'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CosmicInputField(
                          controller: durCtrl,
                          label: '时长 (MM:SS)',
                          emoji: '⏱️',
                          hint: '30:45',
                          keyboardType: TextInputType.text),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                CosmicInputField(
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

                        // Parse MM:SS format to total minutes
                        int totalSeconds = 0;
                        final durText = durCtrl.text.trim();

                        if (durText.contains(':')) {
                          final parts = durText.split(':');
                          if (parts.length == 2) {
                            final minutes = int.tryParse(parts[0]) ?? 0;
                            final seconds = int.tryParse(parts[1]) ?? 0;
                            totalSeconds = (minutes * 60) + seconds; // 换算成总秒数
                          }
                        } else {
                          // 兼容防呆：如果用户只输入了纯数字，视为分钟
                          final minutes = int.tryParse(durText) ?? 0;
                          totalSeconds = minutes * 60;
                        }

                        final hr = int.tryParse(hrCtrl.text.trim()) ?? 0;
                        if (dist <= 0 || totalSeconds <= 0) return;
 
                        final pace = _calcPace(dist, totalSeconds);
                        final log = RunLog(
                          id: editing?.id ??
                              DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                          distanceInKm: dist,
                          durationInSeconds: totalSeconds,
                          pace: '$pace /km',
                          avgHeartRate: hr,
                          date: selectedDate,
                          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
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
    // 格式化时长显示
    final int totalSecs = runLog.durationInSeconds;
    final int mins = totalSecs ~/ 60;
    final int secs = totalSecs % 60;
    // 变成 "05:30" 这样的格式
    final durationLabel = "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  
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
                StatCell(emoji: '🔥',
                    value: runLog.distanceInKm.toStringAsFixed(2),
                    unit: 'km', label: '距离', color: kCyan),
                _divider(),
                StatCell(emoji: '⏱️',
                    value: durationLabel,
                    unit: 'min', label: '时长', color: kPurple),
                _divider(),
                StatCell(emoji: '⚡',
                    value: runLog.pace.replaceAll(' /km', ''),
                    unit: '/km', label: '配速', color: kGold),
                _divider(),
                StatCell(emoji: '❤️',
                    value: '${runLog.avgHeartRate}',
                    unit: 'bpm', label: '心率', color: kPink),
              ],
            ),
          ),
          if (runLog.notes != null && runLog.notes!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              decoration: BoxDecoration(
                color: kPink.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kPink.withOpacity(0.15)),
              ),
              child: Row(
                children: [
                  const Text('📝', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(runLog.notes!,
                        style: const TextStyle(
                            color: Color(0xFF8888BB), fontSize: 14)),
                  ),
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
