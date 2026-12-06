import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'my_room_screen.dart';

class TrophyRoomScreen extends StatefulWidget {
  const TrophyRoomScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<TrophyRoomScreen> createState() => _TrophyRoomScreenState();
}

class _TrophyRoomScreenState extends State<TrophyRoomScreen> {
  ShopCategory _selectedCategory = ShopCategory.gear;

  static const _tabs = [
    (ShopCategory.gear, '🎩 Aksesoris'),
    (ShopCategory.pet, '🐾 Pet'),
    (ShopCategory.furniture, '🛋️ Kamar'),
    (ShopCategory.roomTheme, '🖼️ Tema'),
    (ShopCategory.badge, '🪂 Badge'),
    (ShopCategory.trail, '✨ Jejak'),
  ];

  bool _isEquipped(AppState state, ShopItem item) {
    return switch (item.category) {
      ShopCategory.trail => state.equippedTrailId == item.id,
      ShopCategory.gear => state.equippedGearId == item.id,
      ShopCategory.pet => state.equippedPetId == item.id,
      ShopCategory.furniture => state.isFurniturePlaced(item.id),
      ShopCategory.badge => state.equippedBadgeId == item.id,
      ShopCategory.roomTheme => state.equippedRoomThemeId == item.id,
    };
  }

  Future<void> _toggleEquip(AppState state, ShopItem item) async {
    final active = _isEquipped(state, item);
    switch (item.category) {
      case ShopCategory.trail:
        await state.equipTrail(active ? 'none' : item.id);
        break;
      case ShopCategory.gear:
        await state.equipGear(active ? 'none' : item.id);
        break;
      case ShopCategory.pet:
        await state.equipPet(active ? 'none' : item.id);
        break;
      case ShopCategory.furniture:
        await state.toggleFurniturePlaced(item.id);
        break;
      case ShopCategory.badge:
        await state.equipBadge(active ? 'none' : item.id);
        break;
      case ShopCategory.roomTheme:
        await state.equipRoomTheme(active ? 'theme_treehouse' : item.id);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final badges = appState.badges;
        final items = ShopCatalog.byCategory(_selectedCategory);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Ruang Trofi & Toko Koin'),
            actions: [
              TextButton.icon(
                onPressed: () {
                  SoundService.instance.playTap();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MyRoomScreen(appState: appState),
                    ),
                  );
                },
                icon: const Icon(Icons.home_rounded, size: 18),
                label: const Text(
                  'Rumahku',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Explorer profile header
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.oceanMid, AppTheme.oceanLight],
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white,
                              child: Text('🧭', style: TextStyle(fontSize: 28)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appState.settings.childName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '${appState.activeGrade.name} • ${appState.totalStars} Bintang • ${appState.totalCoins} Koin',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => _editName(context),
                              icon: const Icon(Icons.edit_rounded,
                                  color: Colors.white),
                              tooltip: 'Ubah Nama',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Multi-Category Coin Shop Header
                      Row(
                        children: [
                          const Text(
                            'Toko Hadiah Koin',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.amber.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  size: 16,
                                  color: AppTheme.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${appState.totalCoins} Koin',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 5 Category Selector Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _tabs.map((t) {
                            final selected = _selectedCategory == t.$1;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  t.$2,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.inkDark,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppTheme.oceanMid,
                                backgroundColor: const Color(0xFFF1F5F9),
                                onSelected: (_) {
                                  SoundService.instance.playTap();
                                  setState(() => _selectedCategory = t.$1);
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Category Items Grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWide ? 4 : 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: isWide ? 0.90 : 0.94,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final item = items[i];
                          final owned = appState.ownsShopItem(item.id);
                          final equipped = _isEquipped(appState, item);
                          final canAfford = appState.totalCoins >= item.price;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: equipped
                                  ? item.accent.withValues(alpha: 0.10)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: equipped
                                    ? item.accent
                                    : owned
                                        ? AppTheme.emerald.withValues(alpha: 0.5)
                                        : const Color(0xFFE2E8F0),
                                width: equipped ? 2.2 : 1.2,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.emoji,
                                  style: const TextStyle(fontSize: 32),
                                ),
                                Column(
                                  children: [
                                    Text(
                                      item.title,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: AppTheme.inkDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.subtitle,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      if (owned) {
                                        SoundService.instance.playTap();
                                        await _toggleEquip(appState, item);
                                      } else {
                                        final ok =
                                            await appState.purchaseShopItem(
                                          item.id,
                                          item.price,
                                        );
                                        if (ok) {
                                          SoundService.instance.playCoin();
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '${item.emoji} ${item.title} berhasil dibeli & dipasang!',
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                              ),
                                            );
                                          }
                                        } else if (context.mounted) {
                                          SoundService.instance.playWrong();
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Koin belum cukup! Butuh ${item.price} koin.',
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: equipped
                                          ? item.accent
                                          : owned
                                              ? AppTheme.emerald
                                              : canAfford
                                                  ? AppTheme.oceanMid
                                                  : const Color(0xFF94A3B8),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      equipped
                                          ? 'Dipakai ✓'
                                          : owned
                                              ? 'Pasang'
                                              : '🪙 ${item.price}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Koleksi Lencana',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWide ? 3 : 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.15,
                        ),
                        itemCount: badges.length,
                        itemBuilder: (context, i) {
                          final b = badges[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: b.unlocked
                                  ? Colors.white
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: b.unlocked
                                    ? AppTheme.amber
                                    : const Color(0xFFE2E8F0),
                                width: b.unlocked ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Opacity(
                                  opacity: b.unlocked ? 1 : 0.3,
                                  child: Text(b.emoji,
                                      style: const TextStyle(fontSize: 34)),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  b.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: b.unlocked
                                        ? AppTheme.inkDark
                                        : AppTheme.inkMuted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  b.description,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _editName(BuildContext context) async {
    final appState = widget.appState;
    final controller =
        TextEditingController(text: appState.settings.childName);
    final nextName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama Petualang'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Masukkan nama anak'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (nextName != null && nextName.isNotEmpty) {
      await appState.updateSettings(
        appState.settings.copyWith(childName: nextName),
      );
    }
  }
}
