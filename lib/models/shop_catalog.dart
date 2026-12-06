import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum ShopCategory { trail, gear, pet, furniture, badge, roomTheme }

class ShopItem {
  const ShopItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.price,
    required this.accent,
    this.spriteIndex = 0,
    this.isHeadGear = true,
  });

  final String id;
  final ShopCategory category;
  final String title;
  final String subtitle;
  final String emoji;
  final int price;
  final Color accent;
  final int spriteIndex;
  final bool isHeadGear; // true = hat on head, false = backpack/wings on back
}

class MistakeRecord {
  const MistakeRecord({
    required this.id,
    required this.topicId,
    required this.topicTitle,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.hint,
    required this.explanation,
  });

  final String id;
  final String topicId;
  final String topicTitle;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String hint;
  final String explanation;

  String get correctAnswer =>
      (correctIndex >= 0 && correctIndex < options.length)
          ? options[correctIndex]
          : '';

  Map<String, dynamic> toJson() => {
        'id': id,
        'topicId': topicId,
        'topicTitle': topicTitle,
        'prompt': prompt,
        'options': options,
        'correctIndex': correctIndex,
        'hint': hint,
        'explanation': explanation,
      };

  factory MistakeRecord.fromJson(Map<String, dynamic> json) => MistakeRecord(
        id: (json['id'] as String?) ?? '',
        topicId: (json['topicId'] as String?) ?? '',
        topicTitle: (json['topicTitle'] as String?) ?? 'Matematika',
        prompt: (json['prompt'] as String?) ?? '',
        options: List<String>.from(json['options'] as List? ?? const []),
        correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
        hint: (json['hint'] as String?) ?? '',
        explanation: (json['explanation'] as String?) ?? '',
      );
}

class ShopCatalog {
  static const List<ShopItem> trails = [
    ShopItem(
      id: 'star_trail',
      category: ShopCategory.trail,
      title: 'Jejak Bintang',
      subtitle: 'Percikan bintang emas saat lari',
      emoji: '✨',
      price: 40,
      accent: AppTheme.amber,
    ),
    ShopItem(
      id: 'rainbow_trail',
      category: ShopCategory.trail,
      title: 'Jejak Pelangi',
      subtitle: 'Partikel warna-warni ceria',
      emoji: '🌈',
      price: 80,
      accent: Color(0xFFEC4899),
    ),
    ShopItem(
      id: 'ice_trail',
      category: ShopCategory.trail,
      title: 'Kristal Es',
      subtitle: 'Kilau salju biru berkilau',
      emoji: '❄️',
      price: 120,
      accent: Color(0xFF06B6D4),
    ),
    ShopItem(
      id: 'crown_aura',
      category: ShopCategory.trail,
      title: 'Mahkota Aura',
      subtitle: 'Mahkota emas berkilau di atas hero',
      emoji: '👑',
      price: 150,
      accent: Color(0xFF8B5CF6),
    ),
  ];

  static const List<ShopItem> gears = [
    ShopItem(
      id: 'gear_pirate_hat',
      category: ShopCategory.gear,
      title: 'Topi Bajak Laut',
      subtitle: 'Topi kapten pulau berbintang emas',
      emoji: '🏴‍☠️',
      price: 45,
      accent: Color(0xFF0F172A),
      spriteIndex: 0,
      isHeadGear: true,
    ),
    ShopItem(
      id: 'gear_wizard_hat',
      category: ShopCategory.gear,
      title: 'Topi Penyihir',
      subtitle: 'Topi penyihir matematika berbintang',
      emoji: '🧙',
      price: 65,
      accent: Color(0xFF4F46E5),
      spriteIndex: 1,
      isHeadGear: true,
    ),
    ShopItem(
      id: 'gear_jetpack',
      category: ShopCategory.gear,
      title: 'Tas Jetpack',
      subtitle: 'Roket keren di punggung saat melompat',
      emoji: '🚀',
      price: 95,
      accent: Color(0xFFEF4444),
      spriteIndex: 2,
      isHeadGear: false,
    ),
    ShopItem(
      id: 'gear_crystal_wings',
      category: ShopCategory.gear,
      title: 'Sayap Kristal',
      subtitle: 'Sayap peri kristal berkilau di punggung',
      emoji: '🪽',
      price: 130,
      accent: Color(0xFF06B6D4),
      spriteIndex: 3,
      isHeadGear: false,
    ),
  ];

  static const List<ShopItem> pets = [
    ShopItem(
      id: 'pet_island_cat',
      category: ShopCategory.pet,
      title: 'Koko si Kucing',
      subtitle: 'Kucing pulau lucu yang ikut berlari',
      emoji: '🐱',
      price: 70,
      accent: Color(0xFFF97316),
      spriteIndex: 0,
    ),
    ShopItem(
      id: 'pet_baby_dragon',
      category: ShopCategory.pet,
      title: 'Puff si Naga',
      subtitle: 'Naga kecil hijau mengekor di belakangmu',
      emoji: '🐉',
      price: 110,
      accent: Color(0xFF10B981),
      spriteIndex: 1,
    ),
    ShopItem(
      id: 'pet_star_bot',
      category: ShopCategory.pet,
      title: 'Bit Robot Bintang',
      subtitle: 'Drone robot pintar melayang bersamamu',
      emoji: '🤖',
      price: 140,
      accent: Color(0xFF0EA5E9),
      spriteIndex: 2,
    ),
  ];

  static const List<ShopItem> furniture = [
    ShopItem(
      id: 'furn_rainbow_rug',
      category: ShopCategory.furniture,
      title: 'Karpet Pelangi',
      subtitle: 'Karpet hangat penuh warna di lantai kamar',
      emoji: '🧶',
      price: 35,
      accent: Color(0xFFEC4899),
      spriteIndex: 5,
    ),
    ShopItem(
      id: 'furn_crystal_plant',
      category: ShopCategory.furniture,
      title: 'Tanaman Kristal',
      subtitle: 'Pot bunga bintang bercahaya di sudut kamar',
      emoji: '🪴',
      price: 45,
      accent: Color(0xFF10B981),
      spriteIndex: 4,
    ),
    ShopItem(
      id: 'furn_hammock',
      category: ShopCategory.furniture,
      title: 'Kasur Gantung',
      subtitle: 'Tempat tidur santai gaya pulau tropis',
      emoji: '🛏️',
      price: 60,
      accent: Color(0xFFF59E0B),
      spriteIndex: 0,
    ),
    ShopItem(
      id: 'furn_trophy_shelf',
      category: ShopCategory.furniture,
      title: 'Rak Buku & Piala',
      subtitle: 'Rak koleksi buku matematika & piala emas',
      emoji: '📚',
      price: 75,
      accent: Color(0xFF92400E),
      spriteIndex: 3,
    ),
    ShopItem(
      id: 'furn_telescope',
      category: ShopCategory.furniture,
      title: 'Teleskop Bintang',
      subtitle: 'Meneropong langit malam dari jendela kamar',
      emoji: '🔭',
      price: 90,
      accent: Color(0xFF3B82F6),
      spriteIndex: 2,
    ),
    ShopItem(
      id: 'furn_aquarium',
      category: ShopCategory.furniture,
      title: 'Akuarium Tropis',
      subtitle: 'Akuarium biru bercahaya dengan ikan lucu',
      emoji: '🐠',
      price: 110,
      accent: Color(0xFF06B6D4),
      spriteIndex: 1,
    ),
  ];

  static const List<ShopItem> badges = [
    ShopItem(
      id: 'badge_parachute',
      category: ShopCategory.badge,
      title: 'Topi Parasut',
      subtitle: 'Tahan lompat untuk melayang pelan di udara',
      emoji: '🪂',
      price: 55,
      accent: Color(0xFF0EA5E9),
    ),
    ShopItem(
      id: 'badge_magnet',
      category: ShopCategory.badge,
      title: 'Magnet Koin',
      subtitle: 'Tarik koin di sekitar otomatis ke arahmu',
      emoji: '🧲',
      price: 75,
      accent: Color(0xFFEF4444),
    ),
    ShopItem(
      id: 'badge_shield',
      category: ShopCategory.badge,
      title: 'Perisai Gelembung',
      subtitle: 'Kebal 1× tabrakan musuh/duri tiap zona',
      emoji: '🛡️',
      price: 95,
      accent: Color(0xFF8B5CF6),
    ),
    ShopItem(
      id: 'badge_dash',
      category: ShopCategory.badge,
      title: 'Sepatu Dash',
      subtitle: 'Lari 15% lebih cepat & lompat lebih jauh',
      emoji: '⚡',
      price: 85,
      accent: Color(0xFFF59E0B),
    ),
  ];

  static const List<ShopItem> roomThemes = [
    ShopItem(
      id: 'theme_pirate',
      category: ShopCategory.roomTheme,
      title: 'Kabin Bajak Laut',
      subtitle: 'Kamar kapal bajak laut kayu mahoni & jendela laut',
      emoji: '🏴‍☠️',
      price: 90,
      accent: Color(0xFF92400E),
    ),
    ShopItem(
      id: 'theme_space',
      category: ShopCategory.roomTheme,
      title: 'Kamar Luar Angkasa',
      subtitle: 'Stasiun ruang angkasa dengan jendela galaksi bintang',
      emoji: '🚀',
      price: 130,
      accent: Color(0xFF4F46E5),
    ),
  ];

  static String roomBgAsset(String themeId) {
    return switch (themeId) {
      'theme_pirate' => 'assets/sprites/room_bg_pirate.png',
      'theme_space' => 'assets/sprites/room_bg_space.png',
      _ => 'assets/sprites/room_bg.png',
    };
  }

  static List<ShopItem> get all => [
        ...trails,
        ...gears,
        ...pets,
        ...furniture,
        ...badges,
        ...roomThemes,
      ];

  static ShopItem? byId(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }

  static List<ShopItem> byCategory(ShopCategory cat) {
    return switch (cat) {
      ShopCategory.trail => trails,
      ShopCategory.gear => gears,
      ShopCategory.pet => pets,
      ShopCategory.furniture => furniture,
      ShopCategory.badge => badges,
      ShopCategory.roomTheme => roomThemes,
    };
  }
}
