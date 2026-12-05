import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../data/curriculum_registry.dart';
import '../models/curriculum.dart';
import '../models/progress.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class ParentDashboardScreen extends StatelessWidget {
  const ParentDashboardScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mode Orang Tua'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.analytics_rounded), text: 'Laporan Belajar'),
              Tab(icon: Icon(Icons.tune_rounded), text: 'Atur Kelas & Materi'),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            return TabBarView(
              children: [
                _ReportTab(appState: appState),
                _CurriculumConfigTab(appState: appState),
              ],
            );
          },
        ),
      ),
    );
  }
}

// =============================================================================
// TAB 1: LAPORAN BELAJAR ORANG TUA
// =============================================================================
class _ReportTab extends StatelessWidget {
  const _ReportTab({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final masteryList = appState.getActiveGradeMastery();
    final activity7d = appState.last7DaysActivity;
    final maxDaily = activity7d.fold<int>(1, (m, e) => max(m, e.$2));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Active child & grade summary header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.inkDark,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school_rounded, color: AppTheme.oceanLight, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Laporan ${appState.settings.childName}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Kurikulum aktif: ${appState.activeGrade.name} (${appState.settings.difficulty.label})',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // KPI Grid (4 cols on PC/Tablet, 2 cols on Phone)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: isWide ? 4 : 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: isWide ? 1.55 : 1.9,
                  children: [
                    _kpiCard(
                      'Akurasi Total',
                      '${appState.overallAccuracy.toStringAsFixed(0)}%',
                      Icons.verified_rounded,
                      AppTheme.emerald,
                    ),
                    _kpiCard(
                      'Soal Dijawab',
                      '${appState.totalQuestionsAnswered}',
                      Icons.quiz_rounded,
                      AppTheme.sapphire,
                    ),
                    _kpiCard(
                      'Waktu Belajar',
                      '${appState.totalStudyMinutes} mnt',
                      Icons.schedule_rounded,
                      AppTheme.lavender,
                    ),
                    _kpiCard(
                      'Streak Harian',
                      '${appState.currentStreakDays} hari',
                      Icons.local_fire_department_rounded,
                      AppTheme.coral,
                    ),
                  ],
                ),
        const SizedBox(height: 14),

        // Automatic Parent Insight Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF7DD3FC)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.tips_and_updates_rounded, color: AppTheme.oceanDeep),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rekomendasi Belajar',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.oceanDeep,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appState.parentRecommendation,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppTheme.inkDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 7-day Activity Bar Chart
        const Text(
          'Aktivitas 7 Hari Terakhir (Soal)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: activity7d.map((entry) {
                final ratio = entry.$2 / maxDaily;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${entry.$2}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: max(8.0, 74 * ratio),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: entry.$2 > 0
                              ? AppTheme.oceanMid
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.$1,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Topic Mastery Breakdown
        Text(
          'Penguasaan Materi (${appState.activeGrade.name})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...masteryList.map((m) => _TopicMasteryCard(mastery: m)),

        const SizedBox(height: 18),
        const Text(
          'Riwayat Sesi Terbaru',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (appState.sessions.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'Belum ada riwayat misi. Setelah anak menyelesaikan misi di Mode Anak, laporan detail akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.inkMuted),
            ),
          )
        else
          ...appState.sessions.take(10).map(_buildSessionTile),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.inkDark,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionTile(SessionRecord s) {
    final topic = CurriculumRegistry.findTopic(s.topicId);
    final date =
        '${s.timestamp.day}/${s.timestamp.month} ${s.timestamp.hour.toString().padLeft(2, '0')}:${s.timestamp.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(
            topic?.icon ?? Icons.calculate_rounded,
            color: topic?.primaryColor ?? AppTheme.oceanMid,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${topic?.title ?? s.topicId} • Lv ${s.stageNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                Text(
                  '$date • ${s.correctAnswers}/${s.totalQuestions} benar • ${s.durationSeconds} dtk',
                  style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                ),
              ],
            ),
          ),
          Row(
            children: List.generate(3, (i) {
              return Icon(
                Icons.star_rounded,
                size: 16,
                color: i < s.starsEarned ? AppTheme.amber : const Color(0xFFE2E8F0),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _TopicMasteryCard extends StatelessWidget {
  const _TopicMasteryCard({required this.mastery});

  final TopicMastery mastery;

  @override
  Widget build(BuildContext context) {
    final topic = CurriculumRegistry.findTopic(mastery.topicId);
    if (topic == null) return const SizedBox.shrink();

    final statusColor = switch (mastery.statusLabel) {
      'Kuat' => AppTheme.emerald,
      'Berkembang' => AppTheme.amber,
      'Perlu Latihan' => Colors.redAccent,
      _ => AppTheme.inkMuted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(topic.icon, color: topic.primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  topic.title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  mastery.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: mastery.attempts == 0 ? 0 : mastery.accuracy / 100,
              minHeight: 7,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation(statusColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                mastery.attempts == 0
                    ? 'Belum ada percobaan'
                    : '${mastery.correct}/${mastery.attempts} benar (${mastery.accuracy.toStringAsFixed(0)}%)',
                style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
              ),
              if (mastery.attempts > 0)
                Text(
                  '~${mastery.avgSecondsPerQuestion.toStringAsFixed(1)} dtk/soal',
                  style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 2: PENGATURAN KELAS & MATERI
// =============================================================================
class _CurriculumConfigTab extends StatelessWidget {
  const _CurriculumConfigTab({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final settings = appState.settings;
    final activeGrade = appState.activeGrade;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Tingkat Kelas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pilih jenjang kurikulum yang dimainkan di Mode Anak (default: Kelas 5 SD).',
          style: TextStyle(fontSize: 12, color: AppTheme.inkMuted),
        ),
        const SizedBox(height: 10),
        ...CurriculumRegistry.grades.map((grade) {
          final selected = grade.id == settings.activeGradeId;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE0F2FE) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppTheme.oceanMid : const Color(0xFFE2E8F0),
                width: selected ? 2 : 1,
              ),
            ),
            child: ListTile(
              onTap: () => appState.setActiveGrade(grade.id),
              leading: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppTheme.oceanMid : AppTheme.inkMuted,
              ),
              title: Text(
                grade.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(grade.subtitle, style: const TextStyle(fontSize: 12)),
            ),
          );
        }),

        const SizedBox(height: 18),
        Text(
          'Topik Aktif (${activeGrade.name})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Aktifkan topik tertentu saja bila ingin anak fokus latihan materi ujian.',
          style: TextStyle(fontSize: 12, color: AppTheme.inkMuted),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: activeGrade.topics.map((topic) {
              final enabled = appState.isTopicEnabled(topic.id);
              return SwitchListTile(
                value: enabled,
                onChanged: (val) => appState.toggleTopic(topic.id, val),
                secondary: Icon(topic.icon, color: topic.primaryColor),
                title: Text(
                  topic.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(topic.islandName, style: const TextStyle(fontSize: 12)),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 18),
        const Text(
          'Tingkat Kesulitan & Target',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        SegmentedButton<DifficultyLevel>(
          segments: DifficultyLevel.values
              .map((d) => ButtonSegment(value: d, label: Text(d.label)))
              .toList(),
          selected: {settings.difficulty},
          onSelectionChanged: (set) {
            appState.updateSettings(settings.copyWith(difficulty: set.first));
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Soal per Misi', style: TextStyle(fontWeight: FontWeight.w700)),
                  DropdownButton<int>(
                    value: settings.questionsPerStage,
                    items: const [5, 8, 10]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n soal')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        appState.updateSettings(
                          settings.copyWith(questionsPerStage: v),
                        );
                      }
                    },
                  ),
                ],
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Target Harian', style: TextStyle(fontWeight: FontWeight.w700)),
                  DropdownButton<int>(
                    value: settings.dailyGoalQuestions,
                    items: const [5, 10, 15, 20]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n soal/hari')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        appState.updateSettings(
                          settings.copyWith(dailyGoalQuestions: v),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        const Text(
          'Keamanan & Data',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _changePinDialog(context),
                icon: const Icon(Icons.pin_rounded),
                label: const Text('Ubah PIN'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _confirmReset(context),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Reset Progres'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _changePinDialog(BuildContext context) async {
    final controller = TextEditingController();
    final newPin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah PIN Orang Tua'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(hintText: 'Masukkan 4 digit PIN baru'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.length == 4 && int.tryParse(text) != null) {
                Navigator.pop(ctx, text);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (newPin != null) {
      await appState.updateSettings(appState.settings.copyWith(parentPin: newPin));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN Orang Tua berhasil diperbarui.')),
        );
      }
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Semua Progres?'),
        content: const Text(
          'Semua bintang, lencana, dan riwayat laporan belajar anak akan dihapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Ya, Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await appState.resetProgress();
    }
  }
}
