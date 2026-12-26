import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/sound_service.dart';
import '../core/widgets/avatar_widget.dart';
import '../games/block_blast/rendering/block_blast_painter.dart';
import '../games/dino_dash/rendering/dash_hero.dart';
import '../games/meowdoku/rendering/meowdoku_painter.dart';
import '../games/monster_blast/models/monster_types.dart';
import '../games/monster_blast/rendering/monster_art.dart';

Future<void> showSkinShopDialog(
  BuildContext context,
  AppState appState,
  SoundService sound,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => _SkinShopContent(appState: appState, sound: sound),
  );
}

class _SkinShopContent extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const _SkinShopContent({required this.appState, required this.sound});

  @override
  State<_SkinShopContent> createState() => _SkinShopContentState();
}

class _SkinShopContentState extends State<_SkinShopContent>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final s = widget.appState;
        return Dialog(
          backgroundColor: AppColors.cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: AppColors.neonGold, width: 2),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 460),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.neonGold, size: 28),
                      const SizedBox(width: 10),
                      const Text(
                        'Skins & Themen',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.bgDeep,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.neonGold.withValues(alpha: 0.7)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.neonGold, size: 22),
                            const SizedBox(width: 4),
                            Text(
                              '${s.availableStars}',
                              style: const TextStyle(
                                color: AppColors.neonGold,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TabBar(
                    controller: _tabs,
                    indicatorColor: AppColors.neonGold,
                    labelColor: AppColors.neonGold,
                    unselectedLabelColor: AppColors.textSecondary,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                    tabs: const [
                      Tab(text: 'Avatare'),
                      Tab(text: 'Candy'),
                      Tab(text: 'Breaker'),
                      Tab(text: 'Katzen'),
                      Tab(text: 'Blöcke'),
                      Tab(text: 'Dinos'),
                      Tab(text: 'Monster'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        // Avatars
                        GridView.count(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.45,
                          children: AvatarId.values.map((av) {
                            final unlocked = s.unlockedAvatars.contains(av.id);
                            final selected = s.selectedAvatar == av;
                            final canBuy = s.availableStars >= av.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: av.cost,
                              canBuy: canBuy,
                              accent: av.accent,
                              label: av.label,
                              preview: AvatarWidget(avatar: av, size: 54),
                              onTap: () {
                                if (s.buyOrSelectAvatar(av)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Candy themes
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: CandyThemeId.values.map((t) {
                            final unlocked = s.unlockedCandyThemes.contains(t.id);
                            final selected = s.selectedCandyTheme == t;
                            final canBuy = s.availableStars >= t.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: t.cost,
                              canBuy: canBuy,
                              accent: t.accent,
                              label: t.label,
                              preview: Container(
                                width: 64,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: LinearGradient(colors: [t.bg, t.accent]),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
                                ),
                                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                              ),
                              onTap: () {
                                if (s.buyOrSelectCandyTheme(t)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Breaker skins
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: BreakerSkinId.values.map((sk) {
                            final unlocked = s.unlockedBreakerSkins.contains(sk.id);
                            final selected = s.selectedBreakerSkin == sk;
                            final canBuy = s.availableStars >= sk.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: sk.cost,
                              canBuy: canBuy,
                              accent: sk.primary,
                              label: sk.label,
                              preview: SizedBox(
                                width: 88,
                                height: 44,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: sk.secondary,
                                        boxShadow: [BoxShadow(color: sk.secondary, blurRadius: 8)],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: 72,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        gradient: LinearGradient(colors: [sk.primary, sk.secondary]),
                                        boxShadow: [BoxShadow(color: sk.primary.withValues(alpha: 0.7), blurRadius: 8)],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              onTap: () {
                                if (s.buyOrSelectBreakerSkin(sk)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Meowdoku cat skins
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: MeowSkinId.values.map((mk) {
                            final unlocked = s.unlockedMeowSkins.contains(mk.id);
                            final selected = s.selectedMeowSkin == mk;
                            final canBuy = s.availableStars >= mk.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: mk.cost,
                              canBuy: canBuy,
                              accent: mk.primary,
                              label: mk.label,
                              preview: SizedBox(
                                width: 56,
                                height: 56,
                                child: CustomPaint(painter: _CatPreviewPainter(mk)),
                              ),
                              onTap: () {
                                if (s.buyOrSelectMeowSkin(mk)) {
                                  unlocked ? widget.sound.playMeowHappy() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Block Blast skins
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: BlockSkinId.values.map((bs) {
                            final unlocked = s.unlockedBlockSkins.contains(bs.id);
                            final selected = s.selectedBlockSkin == bs;
                            final canBuy = s.availableStars >= bs.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: bs.cost,
                              canBuy: canBuy,
                              accent: bs.primary,
                              label: bs.label,
                              preview: SizedBox(
                                width: 58,
                                height: 34,
                                child: CustomPaint(painter: _BlockSkinPreviewPainter(bs)),
                              ),
                              onTap: () {
                                if (s.buyOrSelectBlockSkin(bs)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Dino Dash runners
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: DashSkinId.values.map((ds) {
                            final unlocked = s.unlockedDashSkins.contains(ds.id);
                            final selected = s.selectedDashSkin == ds;
                            final canBuy = s.availableStars >= ds.cost;
                            return _ShopCard(
                              selected: selected,
                              unlocked: unlocked,
                              cost: ds.cost,
                              canBuy: canBuy,
                              accent: ds.primary,
                              label: ds.label,
                              preview: SizedBox(
                                width: 62,
                                height: 66,
                                child: CustomPaint(painter: DashHeroPainter(ds)),
                              ),
                              onTap: () {
                                if (s.buyOrSelectDashSkin(ds)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
                        ),
                        // Monster Blast looks
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                          children: MonsterSkinId.values.map((ms) {
                            final unlocked = s.unlockedMonsterSkins.contains(ms.id);
                            return _ShopCard(
                              selected: s.selectedMonsterSkin == ms,
                              unlocked: unlocked,
                              cost: ms.cost,
                              canBuy: s.availableStars >= ms.cost,
                              accent: ms.primary,
                              label: ms.label,
                              preview: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final color in const [0, 2])
                                    SizedBox.square(
                                      dimension: 46,
                                      child: CustomPaint(painter: MonsterPiecePainter(PieceKind.cube, color: color, skin: ms)),
                                    ),
                                ],
                              ),
                              onTap: () {
                                if (s.buyOrSelectMonsterSkin(ms)) {
                                  unlocked ? widget.sound.playTap() : widget.sound.playPowerUp();
                                } else {
                                  widget.sound.playInvalid();
                                }
                              },
                            );
                          }).toList(),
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
}

class _ShopCard extends StatelessWidget {
  final bool selected;
  final bool unlocked;
  final int cost;
  final bool canBuy;
  final Color accent;
  final String label;
  final Widget preview;
  final VoidCallback onTap;

  const _ShopCard({
    required this.selected,
    required this.unlocked,
    required this.cost,
    required this.canBuy,
    required this.accent,
    required this.label,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.18) : AppColors.bgMid,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? accent : AppColors.cardBorder,
              width: selected ? 2.5 : 1.5,
            ),
          ),
          child: Row(
            children: [
              preview,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (selected)
                      Text(
                        'Aktiv',
                        style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w800),
                      )
                    else if (unlocked)
                      const Text(
                        'Auswählen',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: canBuy ? AppColors.neonGold : Colors.grey,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '$cost',
                            style: TextStyle(
                              color: canBuy ? AppColors.neonGold : Colors.grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatPreviewPainter extends CustomPainter {
  final MeowSkinId skin;
  _CatPreviewPainter(this.skin);

  @override
  void paint(Canvas canvas, Size size) {
    drawMeowCat(
      canvas,
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width * 0.45,
      skin: skin,
      happy: true,
    );
  }

  @override
  bool shouldRepaint(covariant _CatPreviewPainter oldDelegate) => oldDelegate.skin != skin;
}

class _BlockSkinPreviewPainter extends CustomPainter {
  final BlockSkinId skin;
  _BlockSkinPreviewPainter(this.skin);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height * 0.92;
    drawBlockCell(canvas, Rect.fromLTWH(0, 1, s, s), 1, skin);
    drawBlockCell(canvas, Rect.fromLTWH(s + 2, 1, s, s), 4, skin);
  }

  @override
  bool shouldRepaint(covariant _BlockSkinPreviewPainter oldDelegate) => oldDelegate.skin != skin;
}
