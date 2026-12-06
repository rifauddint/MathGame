import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/math_character.dart';
import '../models/shop_catalog.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_gear_helper.dart';
import 'trophy_room_screen.dart';

/// Explorer's Customizable Pixel-Art Treehouse Room with:
/// - 3 Room Themes (Treehouse, Pirate Cabin, Space Station)
/// - Direct Drag-and-Drop Furniture Arrangement with Y-depth sorting!
class MyRoomScreen extends StatefulWidget {
  const MyRoomScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<MyRoomScreen> createState() => _MyRoomScreenState();
}

class _MyRoomScreenState extends State<MyRoomScreen>
    with SingleTickerProviderStateMixin {
  static const Map<String, Offset> _defaultPositions = {
    'furn_trophy_shelf': Offset(0.11, 0.80),
    'furn_telescope': Offset(0.65, 0.81),
    'furn_aquarium': Offset(0.88, 0.83),
    'furn_rainbow_rug': Offset(0.50, 0.89),
    'furn_hammock': Offset(0.16, 0.94),
    'furn_crystal_plant': Offset(0.90, 0.95),
  };

  late final Ticker _ticker;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;
  double _time = 0;

  final Map<String, ui.Image?> _roomBgs = {};
  ui.Image? _furnitureSheet;
  ui.Image? _heroSheet;
  ui.Image? _gearSheet;
  ui.Image? _petsSheet;

  String? _draggingFurnId;
  Offset? _dragPreviewPos;

  @override
  void initState() {
    super.initState();
    _loadAssets();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadAssets() async {
    Future<ui.Image?> loadImg(String path) async {
      try {
        final d = await rootBundle.load(path);
        final c = await ui.instantiateImageCodec(d.buffer.asUint8List());
        return (await c.getNextFrame()).image;
      } catch (_) {
        return null;
      }
    }

    final char = MathCharacter.byIndex(widget.appState.settings.avatarIndex);
    final imgs = await Future.wait([
      loadImg('assets/sprites/room_bg.png'),
      loadImg('assets/sprites/room_bg_pirate.png'),
      loadImg('assets/sprites/room_bg_space.png'),
      loadImg('assets/sprites/room_furniture_spritesheet.png'),
      loadImg(char.spriteSheetAsset),
      loadImg('assets/sprites/hero_gear_spritesheet.png'),
      loadImg('assets/sprites/pets_spritesheet.png'),
    ]);
    if (!mounted) {
      for (final img in imgs) {
        img?.dispose();
      }
      return;
    }
    setState(() {
      _roomBgs['theme_treehouse'] = imgs[0];
      _roomBgs['theme_pirate'] = imgs[1];
      _roomBgs['theme_space'] = imgs[2];
      _furnitureSheet = imgs[3];
      _heroSheet = imgs[4];
      _gearSheet = imgs[5];
      _petsSheet = imgs[6];
    });
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;
    _time += dt;
    _paintTick.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _paintTick.dispose();
    for (final img in _roomBgs.values) {
      img?.dispose();
    }
    _furnitureSheet?.dispose();
    _heroSheet?.dispose();
    _gearSheet?.dispose();
    _petsSheet?.dispose();
    super.dispose();
  }

  Offset _posFor(AppState state, String furnId) {
    if (_draggingFurnId == furnId && _dragPreviewPos != null) {
      return _dragPreviewPos!;
    }
    final saved = state.furniturePositions[furnId];
    if (saved != null && saved.length >= 2) {
      return Offset(saved[0], saved[1]);
    }
    return _defaultPositions[furnId] ?? const Offset(0.5, 0.86);
  }

  void _onPanStart(DragStartDetails details, Size canvasSize) {
    final state = widget.appState;
    if (state.placedFurnitureIds.isEmpty) return;
    final nx = (details.localPosition.dx / canvasSize.width).clamp(0.0, 1.0);
    final ny = (details.localPosition.dy / canvasSize.height).clamp(0.0, 1.0);

    String? bestId;
    double bestDist = 0.14;
    for (final id in state.placedFurnitureIds) {
      final p = _posFor(state, id);
      // Center of furniture is slightly above its floor foot point
      final center = Offset(p.dx, p.dy - 0.07);
      final d = (Offset(nx, ny) - center).distance;
      if (d < bestDist) {
        bestDist = d;
        bestId = id;
      }
    }
    if (bestId != null) {
      HapticFeedback.selectionClick();
      setState(() {
        _draggingFurnId = bestId;
        _dragPreviewPos = _posFor(state, bestId!);
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details, Size canvasSize) {
    if (_draggingFurnId == null) return;
    final nx = (details.localPosition.dx / canvasSize.width).clamp(0.08, 0.92);
    final ny = (details.localPosition.dy / canvasSize.height).clamp(0.76, 0.96);
    setState(() {
      _dragPreviewPos = Offset(nx, ny);
    });
  }

  Future<void> _onPanEnd() async {
    final id = _draggingFurnId;
    final pos = _dragPreviewPos;
    setState(() {
      _draggingFurnId = null;
      _dragPreviewPos = null;
    });
    if (id != null && pos != null) {
      SoundService.instance.playTap();
      await widget.appState.setFurniturePosition(id, pos.dx, pos.dy);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final activeBg =
            _roomBgs[state.equippedRoomThemeId] ?? _roomBgs['theme_treehouse'];
        final posMap = {
          for (final id in state.placedFurnitureIds) id: _posFor(state, id),
        };

        return Scaffold(
          appBar: AppBar(
            title: Text('Rumah ${state.settings.childName}'),
            actions: [
              if (state.furniturePositions.isNotEmpty)
                IconButton(
                  onPressed: () {
                    SoundService.instance.playTap();
                    state.resetFurniturePositions();
                  },
                  icon: const Icon(Icons.restart_alt_rounded),
                  tooltip: 'Reset Tata Letak',
                ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: TextButton.icon(
                  onPressed: () {
                    SoundService.instance.playTap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TrophyRoomScreen(appState: state),
                      ),
                    );
                  },
                  icon: const Icon(Icons.storefront_rounded, size: 18),
                  label: Text(
                    '🪙 ${state.totalCoins}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                children: [
                  // Live Interactive Pixel-Art Room Canvas (Supports Drag-and-Drop!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final sz = Size(c.maxWidth, c.maxHeight);
                          return GestureDetector(
                            onPanStart: (d) => _onPanStart(d, sz),
                            onPanUpdate: (d) => _onPanUpdate(d, sz),
                            onPanEnd: (_) => _onPanEnd(),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _draggingFurnId != null
                                        ? AppTheme.amber
                                        : const Color(0xFF92400E),
                                    width: 3,
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: AnimatedBuilder(
                                  animation: _paintTick,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _MyRoomPainter(
                                        roomBg: activeBg,
                                        roomThemeId: state.equippedRoomThemeId,
                                        furnitureSheet: _furnitureSheet,
                                        heroSheet: _heroSheet,
                                        gearSheet: _gearSheet,
                                        petsSheet: _petsSheet,
                                        placedFurnitureIds:
                                            state.placedFurnitureIds,
                                        furniturePositions: posMap,
                                        draggingFurnId: _draggingFurnId,
                                        equippedGearId: state.equippedGearId,
                                        equippedPetId: state.equippedPetId,
                                        characterIndex:
                                            state.settings.avatarIndex,
                                        time: _time,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Hint strip for Drag & Drop + Theme Switcher
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app_rounded,
                            size: 14, color: AppTheme.oceanMid),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _draggingFurnId != null
                                ? 'Geser ke tempat yang diinginkan lalu lepas!'
                                : 'Tip: Sentuh & geser langsung perabotan di gambar kamar!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.oceanMid,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Room Theme Selector Row (Treehouse + Pirate + Space)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _themeChip(
                            context,
                            state,
                            id: 'theme_treehouse',
                            label: '🌴 Rumah Pohon',
                            price: 0,
                          ),
                          for (final t in ShopCatalog.roomThemes) ...[
                            const SizedBox(width: 8),
                            _themeChip(
                              context,
                              state,
                              id: t.id,
                              label: '${t.emoji} ${t.title}',
                              price: t.price,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Interactive Furniture Decorator List
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      children: [
                        const Text(
                          'Dekorasi Rumah Pohon',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.inkDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 200,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.05,
                          ),
                          itemCount: ShopCatalog.furniture.length,
                          itemBuilder: (context, i) {
                            final item = ShopCatalog.furniture[i];
                            final owned = state.ownsShopItem(item.id);
                            final placed = state.isFurniturePlaced(item.id);
                            final canAfford = state.totalCoins >= item.price;

                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: placed
                                    ? item.accent.withValues(alpha: 0.10)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: placed
                                      ? item.accent
                                      : const Color(0xFFE2E8F0),
                                  width: placed ? 2 : 1.2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item.emoji,
                                    style: const TextStyle(fontSize: 30),
                                  ),
                                  Text(
                                    item.title,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () async {
                                        if (owned) {
                                          SoundService.instance.playTap();
                                          await state
                                              .toggleFurniturePlaced(item.id);
                                        } else {
                                          final ok =
                                              await state.purchaseShopItem(
                                            item.id,
                                            item.price,
                                          );
                                          if (ok) {
                                            SoundService.instance.playCoin();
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
                                        backgroundColor: placed
                                            ? item.accent
                                            : owned
                                                ? AppTheme.emerald
                                                : canAfford
                                                    ? AppTheme.oceanMid
                                                    : const Color(0xFF94A3B8),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: Text(
                                        placed
                                            ? 'Terpasang ✓'
                                            : owned
                                                ? 'Pasang'
                                                : '🪙 ${item.price}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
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
                      ],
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

  Widget _themeChip(
    BuildContext context,
    AppState state, {
    required String id,
    required String label,
    required int price,
  }) {
    final owned = price == 0 || state.ownsShopItem(id);
    final active = state.equippedRoomThemeId == id;
    return ActionChip(
      backgroundColor: active
          ? AppTheme.oceanMid
          : owned
              ? const Color(0xFFE0F2FE)
              : const Color(0xFFF1F5F9),
      label: Text(
        active
            ? '$label ✓'
            : owned
                ? label
                : '$label (🪙 $price)',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: active ? Colors.white : AppTheme.inkDark,
        ),
      ),
      onPressed: () async {
        if (owned) {
          SoundService.instance.playTap();
          await state.equipRoomTheme(id);
        } else {
          final ok = await state.purchaseShopItem(id, price);
          if (ok) {
            SoundService.instance.playCoin();
          } else if (context.mounted) {
            SoundService.instance.playWrong();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Koin belum cukup! Butuh $price koin.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      },
    );
  }
}

class _MyRoomPainter extends CustomPainter {
  _MyRoomPainter({
    required this.roomBg,
    required this.roomThemeId,
    required this.furnitureSheet,
    required this.heroSheet,
    required this.gearSheet,
    required this.petsSheet,
    required this.placedFurnitureIds,
    required this.furniturePositions,
    required this.draggingFurnId,
    required this.equippedGearId,
    required this.equippedPetId,
    required this.characterIndex,
    required this.time,
  });

  final ui.Image? roomBg;
  final String roomThemeId;
  final ui.Image? furnitureSheet;
  final ui.Image? heroSheet;
  final ui.Image? gearSheet;
  final ui.Image? petsSheet;
  final Set<String> placedFurnitureIds;
  final Map<String, Offset> furniturePositions;
  final String? draggingFurnId;
  final String equippedGearId;
  final String equippedPetId;
  final int characterIndex;
  final double time;

  static const List<double> _bottomFrac = [
    54.0 / 64.0, // 0: hammock
    57.0 / 64.0, // 1: aquarium
    55.0 / 64.0, // 2: telescope
    60.0 / 64.0, // 3: trophy_shelf
    60.0 / 64.0, // 4: crystal_plant
    57.0 / 64.0, // 5: rainbow_rug
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Cozy Room Backdrop (Treehouse / Pirate Cabin / Space Station)
    if (roomBg != null) {
      canvas.drawImageRect(
        roomBg!,
        Rect.fromLTWH(0, 0, roomBg!.width.toDouble(), roomBg!.height.toDouble()),
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..filterQuality = FilterQuality.none,
      );
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * 0.74),
        Paint()..color = const Color(0xFFD97706),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.74, size.width, size.height * 0.26),
        Paint()..color = const Color(0xFF92400E),
      );
    }

    final w = size.width;
    final h = size.height;
    final unit = h * 0.28;
    final heroFloorYNorm = 0.89;

    // 2. Always draw Rainbow Rug flat on the floor FIRST so hero walks on top of it!
    if (placedFurnitureIds.contains('furn_rainbow_rug')) {
      final rugPos = furniturePositions['furn_rainbow_rug'] ?? const Offset(0.50, 0.89);
      final rugRect = Rect.fromCenter(
        center: Offset(w * rugPos.dx, h * rugPos.dy),
        width: w * 0.36,
        height: h * 0.13,
      );
      canvas.drawOval(
        rugRect.inflate(2),
        Paint()..color = Colors.black.withValues(alpha: 0.18),
      );
      if (furnitureSheet != null) {
        canvas.drawImageRect(
          furnitureSheet!,
          const Rect.fromLTWH(5 * 64.0, 0, 64, 64),
          rugRect,
          Paint()..filterQuality = FilterQuality.none,
        );
      }
      if (draggingFurnId == 'furn_rainbow_rug') {
        canvas.drawOval(
          rugRect.inflate(4),
          Paint()
            ..color = AppTheme.amber
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }

    // Sort remaining placed furniture by Y coordinate so depth order is always natural!
    final otherFurn = placedFurnitureIds
        .where((id) => id != 'furn_rainbow_rug')
        .toList()
      ..sort((a, b) {
        final ya = furniturePositions[a]?.dy ?? 0.85;
        final yb = furniturePositions[b]?.dy ?? 0.85;
        return ya.compareTo(yb);
      });

    // 3. Draw furniture BEHIND hero (y <= heroFloorYNorm)
    for (final id in otherFurn) {
      final pos = furniturePositions[id] ?? const Offset(0.5, 0.84);
      if (pos.dy <= heroFloorYNorm) {
        _drawFurnitureById(canvas, id, Offset(w * pos.dx, h * pos.dy), unit);
      }
    }

    // 4. MIDGROUND STROLLING HERO + PIXEL-EXACT GEAR + CUTE GROUNDED PET
    final floorY = h * heroFloorYNorm;
    final walkPhase = sin(time * 0.72);
    final heroX = w * 0.50 + walkPhase * (w * 0.18);
    final facingRight = cos(time * 0.72) >= 0;
    final dir = facingRight ? 1.0 : -1.0;
    final heroSize = h * 0.38;
    const bootPadFrac = 13.0 / 92.0;
    final heroCenterY = floorY - heroSize * (0.5 - bootPadFrac);

    final petItem = ShopCatalog.byId(equippedPetId);
    if (petItem != null &&
        petItem.category == ShopCategory.pet &&
        petsSheet != null) {
      final isStarBot = petItem.spriteIndex == 2;
      final petX = heroX - dir * (heroSize * 0.62);
      final petSize = heroSize * 0.54;
      final bottomPadFrac = switch (petItem.spriteIndex) {
        0 => 8.0 / 64.0,
        1 => 6.0 / 64.0,
        _ => 14.0 / 64.0,
      };
      final trot = sin(time * 10.0);
      final hop = isStarBot ? (8.0 + sin(time * 4.5) * 4.0) : trot.abs() * 5.5;
      final petY = floorY - hop - petSize * (0.5 - bottomPadFrac);
      final shScale = (1.0 - hop / 40.0).clamp(0.6, 1.0);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(petX, floorY + 1),
          width: petSize * 0.56 * shScale,
          height: 6 * shScale,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.24 * shScale),
      );
      final petSrc = Rect.fromLTWH(petItem.spriteIndex * 64.0, 0, 64, 64);
      canvas.save();
      canvas.translate(petX, petY);
      if (!isStarBot) canvas.rotate(trot * 0.07);
      canvas.scale(dir, 1.0);
      canvas.drawImageRect(
        petsSheet!,
        petSrc,
        Rect.fromCenter(center: Offset.zero, width: petSize, height: petSize),
        Paint()..filterQuality = FilterQuality.none,
      );
      canvas.restore();
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(heroX, floorY + 1),
        width: heroSize * 0.44,
        height: 8,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    final heroWalkFrame = (time * 9).floor() % 8;

    canvas.save();
    canvas.translate(heroX, heroCenterY);
    canvas.scale(dir, 1.0);

    HeroGearRenderer.drawBackGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: heroSize,
      time: time,
      characterIndex: characterIndex,
      stateRow: 1,
      frameIndex: heroWalkFrame,
    );

    if (heroSheet != null) {
      const cell = 92.0;
      canvas.drawImageRect(
        heroSheet!,
        Rect.fromLTWH(heroWalkFrame * cell, cell, cell, cell),
        Rect.fromCenter(center: Offset.zero, width: heroSize, height: heroSize),
        Paint()..filterQuality = FilterQuality.none,
      );
    }

    HeroGearRenderer.drawHeadGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: heroSize,
      characterIndex: characterIndex,
      stateRow: 1,
      frameIndex: heroWalkFrame,
    );
    canvas.restore();

    // 5. Draw furniture IN FRONT OF hero (y > heroFloorYNorm)
    for (final id in otherFurn) {
      final pos = furniturePositions[id] ?? const Offset(0.5, 0.94);
      if (pos.dy > heroFloorYNorm) {
        _drawFurnitureById(canvas, id, Offset(w * pos.dx, h * pos.dy), unit);
      }
    }
  }

  void _drawFurnitureById(
    Canvas canvas,
    String id,
    Offset footCenter,
    double unit,
  ) {
    final (int idx, double dw, double dh, double sw) = switch (id) {
      'furn_hammock' => (0, unit * 1.18, unit * 0.96, unit * 1.05),
      'furn_aquarium' => (1, unit * 0.96, unit * 0.94, unit * 0.82),
      'furn_telescope' => (2, unit * 0.80, unit * 0.84, unit * 0.62),
      'furn_trophy_shelf' => (3, unit * 0.92, unit * 0.98, unit * 0.78),
      'furn_crystal_plant' => (4, unit * 0.78, unit * 0.82, unit * 0.56),
      _ => (4, unit * 0.80, unit * 0.80, unit * 0.60),
    };

    if (id == 'furn_aquarium') {
      canvas.drawOval(
        Rect.fromCenter(center: footCenter, width: unit * 1.15, height: unit * 0.30),
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.16),
      );
    } else if (id == 'furn_crystal_plant') {
      canvas.drawCircle(
        Offset(footCenter.dx, footCenter.dy - dh * 0.45),
        unit * 0.40,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(footCenter.dx, footCenter.dy - dh * 0.45),
            unit * 0.40,
            [
              const Color(0xFFFDE047).withValues(alpha: 0.28),
              Colors.transparent,
            ],
          ),
      );
    }

    final sheet = furnitureSheet;
    if (sheet == null) return;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(footCenter.dx, footCenter.dy + 1),
        width: sw,
        height: 8.5,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );

    final bottomOffset = dh * _bottomFrac[idx];
    final top = footCenter.dy - bottomOffset;
    final left = footCenter.dx - dw * 0.5;
    final dst = Rect.fromLTWH(left, top, dw, dh);

    final ambientColor = roomThemeId == 'theme_space'
        ? const Color(0x1438BDF8)
        : const Color(0x14D97706);

    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(idx * 64.0, 0, 64, 64),
      dst,
      Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = ColorFilter.mode(ambientColor, BlendMode.srcATop),
    );

    // Golden highlight border when actively dragging this furniture piece!
    if (draggingFurnId == id) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(dst.inflate(3), const Radius.circular(8)),
        Paint()
          ..color = AppTheme.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MyRoomPainter oldDelegate) => true;
}
