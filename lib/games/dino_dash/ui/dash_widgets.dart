import 'package:flutter/material.dart';

const kDashInk = Color(0xFF3A2A55);
const kDashYellow = Color(0xFFFFD23C);
const kDashGreen = Color(0xFF5BD06A);

/// White, rounded holder for the numbers at the top of the screen.
class DashPill extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const DashPill({super.key, required this.child, this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6)});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.93),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kDashInk, width: 3),
        ),
        child: child,
      );
}

/// Chunky toy button with a dark lower edge.
class DashButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback onTap;
  const DashButton({super.key, required this.icon, this.label, this.color = kDashYellow, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kDashInk, width: 3),
          boxShadow: const [BoxShadow(color: kDashInk, offset: Offset(0, 4))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(17),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: label == null ? 9 : 16, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: kDashInk, size: 26),
                  if (label != null) ...[
                    const SizedBox(width: 7),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label!,
                          style: const TextStyle(color: kDashInk, fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bar with two star marks, so children see how many coins are still missing.
class DashCoinBar extends StatelessWidget {
  final double value;
  final double twoStars;
  final double threeStars;
  const DashCoinBar({super.key, required this.value, required this.twoStars, required this.threeStars});

  @override
  Widget build(BuildContext context) {
    const width = 130.0;
    // The third star sits at the right end; more coins than that are a bonus.
    final fill = (value / threeStars).clamp(0.0, 1.0);
    final marks = [(0.0, true), (twoStars / threeStars, value >= twoStars), (1.0, value >= threeStars)];
    return SizedBox(
      width: width + 22,
      height: 26,
      child: Stack(
        children: [
          Positioned(
            left: 11,
            top: 8,
            child: Container(
              width: width,
              height: 10,
              decoration: BoxDecoration(color: const Color(0xFFD9D2E6), borderRadius: BorderRadius.circular(5)),
              alignment: Alignment.centerLeft,
              child: Container(
                width: width * fill,
                decoration: BoxDecoration(color: const Color(0xFFFFB51E), borderRadius: BorderRadius.circular(5)),
              ),
            ),
          ),
          for (final (at, reached) in marks)
            Positioned(
              left: at * width - 2,
              child: Icon(
                Icons.star_rounded,
                size: 26,
                color: reached ? const Color(0xFFFF9A1E) : const Color(0xFFB9AECB),
              ),
            ),
        ],
      ),
    );
  }
}
