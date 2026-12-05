import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/math_character.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class CharacterProfileDialog extends StatefulWidget {
  const CharacterProfileDialog({
    super.key,
    required this.appState,
    this.onOpenTrophyRoom,
  });

  final AppState appState;
  final VoidCallback? onOpenTrophyRoom;

  @override
  State<CharacterProfileDialog> createState() => _CharacterProfileDialogState();
}

class _CharacterProfileDialogState extends State<CharacterProfileDialog>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _nameController;
  late final AnimationController _walkAnim;
  late int _selectedIndex;
  final Map<int, ui.Image> _characterSheets = {};

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.appState.settings.avatarIndex
        .clamp(0, MathCharacter.all.length - 1);
    _nameController = TextEditingController(
      text: widget.appState.settings.childName,
    );
    _walkAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..repeat();
    _loadCharSheets();
  }

  Future<void> _loadCharSheets() async {
    for (final char in MathCharacter.all) {
      try {
        final data = await rootBundle.load(char.spriteSheetAsset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        if (mounted) {
          setState(() => _characterSheets[char.index] = frame.image);
        } else {
          frame.image.dispose();
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _walkAnim.dispose();
    for (final img in _characterSheets.values) {
      img.dispose();
    }
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final trimmed = _nameController.text.trim();
    final nextName = trimmed.isEmpty ? 'Petualang' : trimmed;
    await widget.appState.updateSettings(
      widget.appState.settings.copyWith(
        childName: nextName,
        avatarIndex: _selectedIndex,
      ),
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = MathCharacter.byIndex(_selectedIndex);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: selected.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(selected.badgeIcon, color: selected.color),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profil & Pilih Karakter',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.inkDark,
                          ),
                        ),
                        Text(
                          'Ganti nama dan karakter petualang matematikamu',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Live animated character preview stage
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      selected.color.withValues(alpha: 0.12),
                      selected.color.withValues(alpha: 0.24),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected.color.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _walkAnim,
                      builder: (context, _) {
                        final frame = (_walkAnim.value * 8).floor() % 8;
                        return SizedBox(
                          width: 82,
                          height: 82,
                          child: CustomPaint(
                            painter: _CharacterPreviewPainter(
                              sheet: _characterSheets[_selectedIndex],
                              frameIndex: frame,
                              fallbackColor: selected.color,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: selected.color,
                            ),
                          ),
                          Text(
                            selected.role,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.inkDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selected.tagline,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3 selectable Math Characters
              Row(
                children: MathCharacter.all.map((char) {
                  final isSelected = char.index == _selectedIndex;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedIndex = char.index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? char.color.withValues(alpha: 0.14)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? char.color
                                : const Color(0xFFE2E8F0),
                            width: isSelected ? 2.2 : 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 58,
                              height: 58,
                              child: CustomPaint(
                                painter: _CharacterPreviewPainter(
                                  sheet: _characterSheets[char.index],
                                  frameIndex: 0,
                                  fallbackColor: char.color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              char.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: isSelected
                                    ? char.color
                                    : AppTheme.inkDark,
                              ),
                            ),
                            Text(
                              char.role.split(' ').first,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Name input field
              TextField(
                controller: _nameController,
                maxLength: 18,
                decoration: InputDecoration(
                  labelText: 'Nama Petualang',
                  hintText: 'Masukkan namamu...',
                  counterText: '',
                  prefixIcon: const Icon(Icons.badge_rounded),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  if (widget.onOpenTrophyRoom != null) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onOpenTrophyRoom!();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.emoji_events_rounded,
                          color: AppTheme.amber, size: 18),
                      label: const Text('Trofi'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selected.color,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: const Text('Simpan Profil'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharacterPreviewPainter extends CustomPainter {
  _CharacterPreviewPainter({
    required this.sheet,
    required this.frameIndex,
    required this.fallbackColor,
  });

  final ui.Image? sheet;
  final int frameIndex;
  final Color fallbackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = sheet;
    if (s == null) {
      canvas.drawCircle(
        size.center(Offset.zero),
        size.shortestSide * 0.36,
        Paint()..color = fallbackColor,
      );
      return;
    }

    // All 3 unified 92x92 mannequin sheets store the 8-frame walk cycle on Row 1
    const cell = 92.0;
    final src = Rect.fromLTWH((frameIndex % 8) * cell, cell, cell, cell);
    canvas.drawImageRect(
      s,
      src,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _CharacterPreviewPainter oldDelegate) {
    return oldDelegate.sheet != sheet || oldDelegate.frameIndex != frameIndex;
  }
}
