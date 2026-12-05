import 'package:material_ui/material_ui.dart';

class MathCharacter {
  const MathCharacter({
    required this.index,
    required this.id,
    required this.name,
    required this.role,
    required this.tagline,
    required this.spriteSheetAsset,
    required this.badgeIcon,
    required this.color,
  });

  final int index;
  final String id;
  final String name;
  final String role;
  final String tagline;
  final String spriteSheetAsset;
  final IconData badgeIcon;
  final Color color;

  static const List<MathCharacter> all = [
    MathCharacter(
      index: 0,
      id: 'bima',
      name: 'Bima',
      role: 'Petualang Angka',
      tagline: 'Cepat menghitung & jago lompat pulau!',
      spriteSheetAsset: 'assets/sprites/explorer_states_spritesheet.png',
      badgeIcon: Icons.explore_rounded,
      color: Color(0xFF0D9488),
    ),
    MathCharacter(
      index: 1,
      id: 'lina',
      name: 'Lina',
      role: 'Penyihir Geometri',
      tagline: 'Ahli bangun datar, ruang & bintang ajaib!',
      spriteSheetAsset: 'assets/sprites/lina_states_spritesheet.png',
      badgeIcon: Icons.auto_awesome_rounded,
      color: Color(0xFF9333EA),
    ),
    MathCharacter(
      index: 2,
      id: 'robopi',
      name: 'Robo-Pi',
      role: 'Robot Matematika',
      tagline: 'Super teliti & penuh energi kalkulasi!',
      spriteSheetAsset: 'assets/sprites/robopi_states_spritesheet.png',
      badgeIcon: Icons.smart_toy_rounded,
      color: Color(0xFF0284C7),
    ),
  ];

  static MathCharacter byIndex(int index) {
    if (index < 0 || index >= all.length) return all.first;
    return all[index];
  }
}
