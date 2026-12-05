import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/curriculum.dart';
import '../models/math_character.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/character_profile_dialog.dart';
import '../widgets/isometric_world_canvas.dart';
import '../widgets/pin_dialog.dart';
import 'gameplay_screen.dart';
import 'parent_dashboard_screen.dart';
import 'trophy_room_screen.dart';
import 'wonder_adventure_screen.dart';

class HomeWorldScreen extends StatefulWidget {
  const HomeWorldScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeWorldScreen> createState() => _HomeWorldScreenState();
}

class _HomeWorldScreenState extends State<HomeWorldScreen> {
  int _selectedIslandIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final topics = state.activeTopics;
        if (_selectedIslandIndex >= topics.length) {
          _selectedIslandIndex = 0;
        }
        final selectedTopic = topics[_selectedIslandIndex];
        final starsByTopic = {
          for (final t in topics) t.id: state.getTopicTotalStars(t.id),
        };
        final nextStage = state.getNextStageForTopic(selectedTopic.id);

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0EA5E9),
                  Color(0xFF0284C7),
                  Color(0xFF0369A1),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // 1. Top HUD (Child Profile, Grade Pill, Stars, Parent Mode)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _openProfileEditor(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: MathCharacter.byIndex(
                                        state.settings.avatarIndex,
                                      ).color,
                                      child: Icon(
                                        MathCharacter.byIndex(
                                          state.settings.avatarIndex,
                                        ).badgeIcon,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              state.settings.childName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                                color: AppTheme.inkDark,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.edit_rounded,
                                              size: 12,
                                              color: AppTheme.inkMuted,
                                            ),
                                          ],
                                        ),
                                        Text(
                                          state.activeGrade.name,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.oceanMid,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            _hudChip(
                              icon: Icons.star_rounded,
                              iconColor: AppTheme.amber,
                              label: '${state.totalStars}',
                              onTap: () => _openTrophyRoom(context),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _openParentMode(context),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.admin_panel_settings_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Orang Tua',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _DailyGoalStrip(
                          current: state.todayQuestionsCount,
                          goal: state.settings.dailyGoalQuestions,
                          streak: state.currentStreakDays,
                        ),
                      ],
                    ),
                  ),

                  // 2. Unobstructed Interactive 2.5D/3D Island World Map
                  // Placed inside Expanded so Island 1 is NEVER covered by the bottom card!
                  Expanded(
                    child: IsometricWorldCanvas(
                      topics: topics,
                      selectedIndex: _selectedIslandIndex,
                      starsByTopic: starsByTopic,
                      onSelectIsland: (idx) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedIslandIndex = idx);
                      },
                    ),
                  ),

                  // 3. Bottom Island Action Card (never overlaps islands)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: _SelectedIslandCard(
                      topic: selectedTopic,
                      appState: state,
                      nextStage: nextStage,
                      onStartStage: (stage) => _startStage(
                        context,
                        selectedTopic,
                        stage,
                      ),
                      onStartWonderStage: (stage) => _startWonderStage(
                        context,
                        selectedTopic,
                        stage,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _hudChip({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 19),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppTheme.inkDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startStage(BuildContext context, MathTopic topic, int stageNumber) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameplayScreen(
          appState: widget.appState,
          topic: topic,
          stageNumber: stageNumber,
        ),
      ),
    );
  }

  void _startWonderStage(BuildContext context, MathTopic topic, int stageNumber) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WonderAdventureScreen(
          appState: widget.appState,
          topic: topic,
          stageNumber: stageNumber,
        ),
      ),
    );
  }

  void _openProfileEditor(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (_) => CharacterProfileDialog(
        appState: widget.appState,
        onOpenTrophyRoom: () => _openTrophyRoom(context),
      ),
    );
  }

  void _openTrophyRoom(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TrophyRoomScreen(appState: widget.appState),
      ),
    );
  }

  Future<void> _openParentMode(BuildContext context) async {
    final ok = await ParentPinDialog.show(
      context,
      widget.appState.settings.parentPin,
    );
    if (ok && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ParentDashboardScreen(appState: widget.appState),
        ),
      );
    }
  }
}

class _DailyGoalStrip extends StatelessWidget {
  const _DailyGoalStrip({
    required this.current,
    required this.goal,
    required this.streak,
  });

  final int current;
  final int goal;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final progress = (current / (goal == 0 ? 1 : goal)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: AppTheme.amber, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Misi Harian',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    Text(
                      '$current / $goal soal',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.oceanMid,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: const AlwaysStoppedAnimation(AppTheme.emerald),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.coral.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '🔥 $streak hr',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.coral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedIslandCard extends StatelessWidget {
  const _SelectedIslandCard({
    required this.topic,
    required this.appState,
    required this.nextStage,
    required this.onStartStage,
    required this.onStartWonderStage,
  });

  final MathTopic topic;
  final AppState appState;
  final int nextStage;
  final ValueChanged<int> onStartStage;
  final ValueChanged<int> onStartWonderStage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: topic.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(topic.icon, color: topic.primaryColor, size: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.islandName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: topic.primaryColor,
                      ),
                    ),
                    Text(
                      topic.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    Text(
                      topic.shortDescription,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(topic.stageCount, (idx) {
              final stage = idx + 1;
              final stars = appState.getStageStars(topic.id, stage);
              final isNext = stage == nextStage;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onStartStage(stage),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: isNext
                          ? topic.primaryColor.withValues(alpha: 0.15)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: isNext ? topic.primaryColor : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Lv $stage',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isNext ? topic.primaryColor : AppTheme.inkDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (s) {
                            return Icon(
                              Icons.star_rounded,
                              size: 11,
                              color: s < stars
                                  ? AppTheme.amber
                                  : const Color(0xFFCBD5E1),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => onStartStage(nextStage),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: topic.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(
                    'Jembatan Lv $nextStage',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => onStartWonderStage(nextStage),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF9333EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    'Wonder 2.5D',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
