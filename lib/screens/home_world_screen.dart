import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../game/wonder_level_builder.dart';
import '../models/curriculum.dart';
import '../models/math_character.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/character_profile_dialog.dart';
import '../widgets/isometric_world_canvas.dart';
import '../widgets/pin_dialog.dart';
import 'duel_battle_screen.dart';
import 'endless_run_screen.dart';
import 'gameplay_screen.dart';
import 'meteor_catcher_screen.dart';
import 'mistake_review_screen.dart';
import 'my_room_screen.dart';
import 'parent_dashboard_screen.dart';
import 'time_attack_screen.dart';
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 760;

                  final mapWidget = IsometricWorldCanvas(
                    topics: topics,
                    selectedIndex: _selectedIslandIndex,
                    starsByTopic: starsByTopic,
                    onSelectIsland: (idx) {
                      HapticFeedback.selectionClick();
                      SoundService.instance.playJump();
                      setState(() => _selectedIslandIndex = idx);
                    },
                  );

                  final islandCard = _SelectedIslandCard(
                    topic: selectedTopic,
                    appState: state,
                    nextStage: nextStage,
                    onStartStage: (stage) {
                      SoundService.instance.playTap();
                      _startStage(context, selectedTopic, stage);
                    },
                    onStartWonderStage: (stage) {
                      SoundService.instance.playTap();
                      _startWonderStage(context, selectedTopic, stage);
                    },
                  );

                  final dailyStrip = _DailyGoalStrip(
                    current: state.todayQuestionsCount,
                    goal: state.settings.dailyGoalQuestions,
                    streak: state.currentStreakDays,
                    highScore: state.timeAttackHighScore,
                    mistakeCount: state.mistakes.length,
                    canClaimChest: state.canClaimDailyChest,
                    onClaimChest: () => _claimDailyChest(context),
                    onOpenTimeAttack: () {
                      SoundService.instance.playTap();
                      _openTimeAttack(context);
                    },
                    onOpenMyRoom: () {
                      SoundService.instance.playTap();
                      _openMyRoom(context);
                    },
                    onOpenDuel: () {
                      SoundService.instance.playTap();
                      _openDuel(context);
                    },
                    onOpenEndlessRun: () {
                      SoundService.instance.playTap();
                      _openEndlessRun(context);
                    },
                    onOpenMeteorCatcher: () {
                      SoundService.instance.playTap();
                      _openMeteorCatcher(context);
                    },
                    onOpenMistakes: () {
                      SoundService.instance.playTap();
                      _openMistakes(context);
                    },
                  );

                  if (isWide) {
                    // PC / Tablet Landscape: 2-Column Split Adventure Layout
                    return Row(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(child: mapWidget),
                              Positioned(
                                top: 14,
                                left: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0F172A).withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'Pulau Matematika Ajaib • ${state.activeGrade.name}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Right Mission Control Sidebar
                        Container(
                          width: constraints.maxWidth >= 1100 ? 390 : 350,
                          padding: const EdgeInsets.fromLTRB(8, 14, 16, 14),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildTopBar(context, state, compact: true),
                                const SizedBox(height: 12),
                                dailyStrip,
                                const SizedBox(height: 14),
                                islandCard,
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  // Phone Portrait: Unobstructed vertical Column layout
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildTopBar(context, state, compact: false),
                            const SizedBox(height: 8),
                            dailyStrip,
                          ],
                        ),
                      ),
                      Expanded(child: mapWidget),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                        child: islandCard,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, AppState state, {required bool compact}) {
    final soundOn = state.settings.soundEnabled;
    final activeChar = MathCharacter.byIndex(state.settings.avatarIndex);
    return Row(
      children: [
        Flexible(
          child: GestureDetector(
            onTap: () {
              SoundService.instance.playTap();
              _openProfileEditor(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
                    backgroundColor: activeChar.color,
                    child: Icon(
                      activeChar.badgeIcon,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                state.settings.childName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppTheme.inkDark,
                                ),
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.oceanMid,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Sound toggle button
        _iconHudBtn(
          icon: soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          color: soundOn ? AppTheme.oceanMid : AppTheme.inkMuted,
          tooltip: soundOn ? 'Matikan Suara' : 'Nyalakan Suara',
          onTap: () {
            final next = !soundOn;
            state.updateSettings(state.settings.copyWith(soundEnabled: next));
            if (next) SoundService.instance.playTap();
          },
        ),
        const SizedBox(width: 6),
        if (!compact) ...[
          _hudChip(
            icon: Icons.star_rounded,
            iconColor: AppTheme.amber,
            label: '${state.totalStars}',
            onTap: () {
              SoundService.instance.playTap();
              _openTrophyRoom(context);
            },
          ),
          const SizedBox(width: 6),
        ],
        Material(
          color: const Color(0xFF0F172A).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              SoundService.instance.playTap();
              _openParentMode(context);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 11, vertical: 9),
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
    );
  }

  Widget _iconHudBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: color, size: 19),
          ),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
            Icon(icon, color: iconColor, size: 18),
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

  void _openTimeAttack(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TimeAttackScreen(appState: widget.appState),
      ),
    );
  }

  void _openMyRoom(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyRoomScreen(appState: widget.appState),
      ),
    );
  }

  void _openDuel(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DuelBattleScreen(appState: widget.appState),
      ),
    );
  }

  void _openEndlessRun(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EndlessRunScreen(appState: widget.appState),
      ),
    );
  }

  void _openMeteorCatcher(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MeteorCatcherScreen(appState: widget.appState),
      ),
    );
  }

  void _openMistakes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MistakeReviewScreen(appState: widget.appState),
      ),
    );
  }

  Future<void> _claimDailyChest(BuildContext context) async {
    final reward = await widget.appState.claimDailyChest();
    if (reward <= 0 || !context.mounted) return;
    SoundService.instance.playVictory();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🎁 Peti Harta Harian!'),
        content: Text(
          'Selamat! Misi harianmu tercapai!\nKamu mendapatkan +$reward Koin Bintang 🪙 untuk belanja di Toko & menghias Rumahmu!',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keren!'),
          ),
        ],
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
    required this.highScore,
    required this.mistakeCount,
    required this.canClaimChest,
    required this.onClaimChest,
    required this.onOpenTimeAttack,
    required this.onOpenMyRoom,
    required this.onOpenDuel,
    required this.onOpenEndlessRun,
    required this.onOpenMeteorCatcher,
    required this.onOpenMistakes,
  });

  final int current;
  final int goal;
  final int streak;
  final int highScore;
  final int mistakeCount;
  final bool canClaimChest;
  final VoidCallback onClaimChest;
  final VoidCallback onOpenTimeAttack;
  final VoidCallback onOpenMyRoom;
  final VoidCallback onOpenDuel;
  final VoidCallback onOpenEndlessRun;
  final VoidCallback onOpenMeteorCatcher;
  final VoidCallback onOpenMistakes;

  @override
  Widget build(BuildContext context) {
    final progress = (current / (goal == 0 ? 1 : goal)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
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
                        const Flexible(
                          child: Text(
                            'Misi Harian',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.inkDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$current/$goal',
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
                        valueColor:
                            const AlwaysStoppedAnimation(AppTheme.emerald),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (canClaimChest)
                Material(
                  color: AppTheme.amber,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onClaimChest,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        '🎁 Klaim!',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF451A03),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _quickAction(
                label: 'Kilat 60d',
                emoji: '⚡',
                color: const Color(0xFF4F46E5),
                onTap: onOpenTimeAttack,
              ),
              _quickAction(
                label: 'Sky Run',
                emoji: '🏃',
                color: const Color(0xFF0284C7),
                onTap: onOpenEndlessRun,
              ),
              _quickAction(
                label: 'Meteor',
                emoji: '☄️',
                color: const Color(0xFF7C3AED),
                onTap: onOpenMeteorCatcher,
              ),
              _quickAction(
                label: 'Rumahku',
                emoji: '🏡',
                color: const Color(0xFF0D9488),
                onTap: onOpenMyRoom,
              ),
              _quickAction(
                label: 'Duel 2P',
                emoji: '⚔️',
                color: const Color(0xFFEA580C),
                onTap: onOpenDuel,
              ),
              if (mistakeCount > 0)
                _quickAction(
                  label: 'Sulit ($mistakeCount)',
                  emoji: '🎯',
                  color: const Color(0xFFDC2626),
                  onTap: onOpenMistakes,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAction({
    required String label,
    required String emoji,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Text(
            '$emoji $label',
            textAlign: TextAlign.center,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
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
                      maxLines: 2,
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
                          stage == 5 ? 'Lv 5 👑' : 'Lv $stage',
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
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.terrain_rounded,
                size: 14,
                color: topic.primaryColor,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Wonder Lv $nextStage: ${WonderLevelBuilder.difficultyLabel(nextStage)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: topic.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => onStartStage(nextStage),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: topic.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 10,
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(
                    'Jembatan Lv $nextStage',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 10,
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text(
                    'Wonder 2.5D',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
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
