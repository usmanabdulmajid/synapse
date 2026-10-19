library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/glass.dart';
import '../tokens/motion.dart';
import '../tokens/scales.dart';

@immutable
final class GlassNavItem {
  const GlassNavItem({required this.icon, required this.label});

  final IconData icon;

  final String label;

  String get semanticsLabel => label;
}

const Key navDestinationsKey = Key('glass-nav-destinations');

const bool lensAblated = bool.fromEnvironment('synapse.lens.ablate');

class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAddNote,
    this.addTooltip = 'Add note',
    this.addSemanticsLabel = 'New note',
    super.key,
  });

  final List<GlassNavItem> items;

  final int selectedIndex;

  final ValueChanged<int> onSelect;

  final VoidCallback onAddNote;

  final String addTooltip;

  final String addSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,

      child: Padding(
        padding: const EdgeInsets.all(SynapseGlass.gap),

        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: SynapseGlass.barWidth),
            child: SizedBox(
              height: SynapseGlass.barHeight,

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    key: navDestinationsKey,
                    child: _GlassSurface(
                      clip: _pill,
                      child: Padding(
                        padding: const EdgeInsets.all(SynapseGlass.barPadding),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Padding(
                                padding: EdgeInsets.only(
                                  right: i == items.length - 1
                                      ? SynapseSpacing.none
                                      : SynapseSpacing.xs,
                                ),
                                child: _NavItem(
                                  item: items[i],
                                  selected: i == selectedIndex,
                                  onTap: () => onSelect(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _GlassSurface(
                    clip: _round,

                    child: Semantics(
                      container: true,
                      button: true,
                      label: addSemanticsLabel,
                      onTap: onAddNote,
                      child: Tooltip(
                        message: addTooltip,
                        child: InkWell(
                          onTap: onAddNote,
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: SynapseGlass.addButton,
                            height: SynapseGlass.addButton,
                            child: Center(
                              child: ExcludeSemantics(child: _AddGlyph()),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const BorderRadius _pill = BorderRadius.all(
  Radius.circular(SynapseRadius.full),
);
const BorderRadius _round = BorderRadius.all(
  Radius.circular(SynapseRadius.full),
);

class _AddGlyph extends StatelessWidget {
  const _AddGlyph();

  @override
  Widget build(BuildContext context) =>
      Icon(LucideIcons.plus, size: SynapseGlass.icon);
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _label = AnimationController(
    vsync: this,
    duration: SynapseMotion.navLabel,
    value: widget.selected ? 1 : 0,
  );

  late final Animation<double> _progress = CurvedAnimation(
    parent: _label,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void didUpdateWidget(covariant _NavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    if (widget.selected) {
      _label.forward();
    } else {
      _label.reverse();
    }
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = SynapseGlass.foreground(Theme.of(context).brightness);

    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      label: widget.item.semanticsLabel,
      onTap: widget.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: SynapseGlass.itemMinWidth,
          minHeight: SynapseGlass.itemHeight,
        ),
        child: Material(
          color: SynapseGlass.none,
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SynapseGlass.itemPadding,
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      widget.item.icon,
                      size: SynapseGlass.icon,
                      color: foreground,
                    ),
                  ),

                  AnimatedBuilder(
                    animation: _label,
                    builder: (context, _) {
                      if (_label.isDismissed) return const SizedBox.shrink();
                      return SizeTransition(
                        axis: Axis.horizontal,
                        sizeFactor: _progress,
                        alignment: Alignment.centerLeft,
                        child: FadeTransition(
                          opacity: _progress,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(-0.12, 0),
                              end: Offset.zero,
                            ).animate(_progress),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: SynapseGlass.iconLabelGap,
                                ),

                                ExcludeSemantics(
                                  child: Text(
                                    widget.item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: foreground,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassSurface extends StatelessWidget {
  const _GlassSurface({required this.clip, required this.child});

  final BorderRadius clip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (lensAblated) return child;

    final scheme = Theme.of(context).colorScheme;

    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipPath(
              clipper: _OutsidePane(radius: clip),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: clip,
                  boxShadow: [
                    BoxShadow(
                      color: SynapseGlass.shadow(scheme),
                      blurRadius: SynapseGlass.shadowBlur,
                      offset: const Offset(0, SynapseGlass.shadowOffsetY),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: clip,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: SynapseGlass.blurRadius,
                      sigmaY: SynapseGlass.blurRadius,
                    ),
                    child: SizedBox.expand(),
                  ),
                ),
              ),

              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: SynapseGlass.fill(scheme).color,
                    borderRadius: clip,
                  ),
                ),
              ),

              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: clip,
                      border: Border.all(
                        color: SynapseGlass.border(scheme),
                        width: SynapseGlass.hairline,
                      ),
                    ),
                  ),
                ),
              ),

              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: clip,
                      border: Border(
                        top: BorderSide(
                          color: SynapseGlass.highlight(scheme),
                          width: SynapseGlass.hairline,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              child,
            ],
          ),
        ],
      ),
    );
  }
}

class _OutsidePane extends CustomClipper<Path> {
  const _OutsidePane({required this.radius});

  final BorderRadius radius;

  @override
  Path getClip(Size size) {
    final pane = Path()..addRRect(radius.toRRect(Offset.zero & size));
    final outside = Path()
      ..addRect((Offset.zero & size).inflate(SynapseGlass.shadowBlur * 3));
    return Path.combine(PathOperation.difference, outside, pane);
  }

  @override
  bool shouldReclip(covariant _OutsidePane oldClipper) =>
      oldClipper.radius != radius;
}
