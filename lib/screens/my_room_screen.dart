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

/// Explorer's Customizable Pixel-Art Treehouse Room (Rumah Pohon Petualang).
class MyRoomScreen extends StatefulWidget {
  const MyRoomScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<MyRoomScreen> createState() => _MyRoomScreenState();
}

class _MyRoomScreenState extends State<MyRoomScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;
  double _time = 0;

  ui.Image? _roomBg;
  ui.Image? _furnitureSheet;
  ui.Image? _heroSheet;
  ui.Image? _gearSheet;
  ui.Image? _petsSheet;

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
      _roomBg = imgs[0];
      _furnitureSheet = imgs[1];
      _heroSheet = imgs[2];
      _gearSheet = imgs[3];
      _petsSheet = imgs[4];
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
    _roomBg?.dispose();
    _furnitureSheet?.dispose();
    _heroSheet?.dispose();
    _gearSheet?.dispose();
    _petsSheet?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        return Scaffold(
          appBar: AppBar(
            title: Text('Rumah ${state.settings.childName}'),
            actions: [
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
                  // Live Animated Pixel-Art Treehouse Room Canvas
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(0xFF92400E),
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: AnimatedBuilder(
                            animation: _paintTick,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _MyRoomPainter(
                                  roomBg: _roomBg,
                                  furnitureSheet: _furnitureSheet,
                                  heroSheet: _heroSheet,
                                  gearSheet: _gearSheet,
                                  petsSheet: _petsSheet,
                                  placedFurnitureIds: state.placedFurnitureIds,
                                  equippedGearId: state.equippedGearId,
                                  equippedPetId: state.equippedPetId,
                                  characterIndex: state.settings.avatarIndex,
                                  time: _time,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Active Loadout Summary Strip
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _pill(
                          '🎩 ${ShopCatalog.byId(state.equippedGearId)?.title ?? "Tanpa Aksesoris"}',
                          AppTheme.oceanMid,
                        ),
                        _pill(
                          '🐾 ${ShopCatalog.byId(state.equippedPetId)?.title ?? "Belum Ada Pet"}',
                          AppTheme.emerald,
                        ),
                        _pill(
                          '🛋️ ${state.placedFurnitureIds.length}/${ShopCatalog.furniture.length} Perabot',
                          AppTheme.amber,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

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
                        const SizedBox(height: 4),
                        const Text(
                          'Beli perabotan dengan koin bintang lalu tap untuk memasang atau menyimpannya di kamarmu!',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.inkMuted,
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

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _MyRoomPainter extends CustomPainter {
  _MyRoomPainter({
    required this.roomBg,
    required this.furnitureSheet,
    required this.heroSheet,
    required this.gearSheet,
    required this.petsSheet,
    required this.placedFurnitureIds,
    required this.equippedGearId,
    required this.equippedPetId,
    required this.characterIndex,
    required this.time,
  });

  final ui.Image? roomBg;
  final ui.Image? furnitureSheet;
  final ui.Image? heroSheet;
  final ui.Image? gearSheet;
  final ui.Image? petsSheet;
  final Set<String> placedFurnitureIds;
  final String equippedGearId;
  final String equippedPetId;
  final int characterIndex;
  final double time;

  // Measured opaque bottom pixel (maxY / 64) for each furniture sprite in
  // room_furniture_spritesheet.png so every piece sits FLUSH on the wood floor!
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
    // 1. Cozy Wooden Treehouse Backdrop (320x180)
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

    // 2. BACK WALL LAYER (aligned flush along wall-floor seam at y = 0.78..0.82,
    //    leaving the round ocean window & built-in plants completely unobstructed!)
    if (placedFurnitureIds.contains('furn_trophy_shelf')) {
      // Left wall alcove, cleanly grounded
      _drawGroundedFurniture(
        canvas,
        idx: 3,
        footCenter: Offset(w * 0.11, h * 0.80),
        drawW: unit * 0.92,
        drawH: unit * 0.98,
        shadowW: unit * 0.78,
      );
    }
    if (placedFurnitureIds.contains('furn_telescope')) {
      // Right edge of round window, pointing out at the sunny island sky!
      _drawGroundedFurniture(
        canvas,
        idx: 2,
        footCenter: Offset(w * 0.65, h * 0.81),
        drawW: unit * 0.80,
        drawH: unit * 0.84,
        shadowW: unit * 0.62,
      );
    }
    if (placedFurnitureIds.contains('furn_aquarium')) {
      // Right wooden wall with subtle cyan water glow on floor
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.88, h * 0.83),
          width: unit * 1.15,
          height: unit * 0.32,
        ),
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.16),
      );
      _drawGroundedFurniture(
        canvas,
        idx: 1,
        footCenter: Offset(w * 0.88, h * 0.83),
        drawW: unit * 0.96,
        drawH: unit * 0.94,
        shadowW: unit * 0.82,
      );
    }

    // 3. FLOOR RUG LAYER (perspective-foreshortened flat on the wood planks!)
    if (placedFurnitureIds.contains('furn_rainbow_rug')) {
      final rugRect = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.89),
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
          Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = const ColorFilter.mode(
              Color(0x18F59E0B),
              BlendMode.srcATop,
            ),
        );
      }
    }

    // 4. MIDGROUND STROLLING HERO + PIXEL-EXACT GEAR + PET FOLLOWER
    final floorY = h * 0.89;
    final walkPhase = sin(time * 0.72);
    final heroX = w * 0.50 + walkPhase * (w * 0.18);
    final facingRight = cos(time * 0.72) >= 0;
    final dir = facingRight ? 1.0 : -1.0;
    final heroSize = h * 0.38;
    const bootPadFrac = 13.0 / 92.0;
    final heroCenterY = floorY - heroSize * (0.5 - bootPadFrac);

    // Equipped Cute Pixel Pet Companion grounded 0px flush on wooden floor!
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

    // Hero contact shadow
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

    // Back gear (Jetpack / Crystal Wings) snugly behind character per-frame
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

    // Hero sprite (walk row = 1, 8 frames)
    if (heroSheet != null) {
      const cell = 92.0;
      canvas.drawImageRect(
        heroSheet!,
        Rect.fromLTWH(heroWalkFrame * cell, cell, cell, cell),
        Rect.fromCenter(center: Offset.zero, width: heroSize, height: heroSize),
        Paint()..filterQuality = FilterQuality.none,
      );
    }

    // Head gear (Pirate Hat / Wizard Hat) locked pixel-for-pixel to head per-frame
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

    // 5. FOREGROUND CORNER LAYER (adds cozy 2.5D room depth!)
    if (placedFurnitureIds.contains('furn_hammock')) {
      _drawGroundedFurniture(
        canvas,
        idx: 0,
        footCenter: Offset(w * 0.16, h * 0.94),
        drawW: unit * 1.18,
        drawH: unit * 0.96,
        shadowW: unit * 1.05,
      );
    }
    if (placedFurnitureIds.contains('furn_crystal_plant')) {
      // Soft golden star glow around crystal plant
      canvas.drawCircle(
        Offset(w * 0.90, h * 0.85),
        unit * 0.42,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(w * 0.90, h * 0.85),
            unit * 0.42,
            [
              const Color(0xFFFDE047).withValues(alpha: 0.28),
              Colors.transparent,
            ],
          ),
      );
      _drawGroundedFurniture(
        canvas,
        idx: 4,
        footCenter: Offset(w * 0.90, h * 0.95),
        drawW: unit * 0.78,
        drawH: unit * 0.82,
        shadowW: unit * 0.56,
      );
    }
  }

  /// Draws a furniture piece so its opaque bottom sits FLUSH at `footCenter.dy`,
  /// complete with a warm ambient color harmony tint and oval floor shadow!
  void _drawGroundedFurniture(
    Canvas canvas, {
    required int idx,
    required Offset footCenter,
    required double drawW,
    required double drawH,
    required double shadowW,
  }) {
    final sheet = furnitureSheet;
    if (sheet == null) return;

    // Grounded contact shadow on wooden planks
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(footCenter.dx, footCenter.dy + 1),
        width: shadowW,
        height: 8.5,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );

    final bottomOffset = drawH * _bottomFrac[idx];
    final top = footCenter.dy - bottomOffset;
    final left = footCenter.dx - drawW * 0.5;

    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(idx * 64.0, 0, 64, 64),
      Rect.fromLTWH(left, top, drawW, drawH),
      Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = const ColorFilter.mode(
          Color(0x14D97706), // subtle warm wood-room ambient blend
          BlendMode.srcATop,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _MyRoomPainter oldDelegate) => true;
}
