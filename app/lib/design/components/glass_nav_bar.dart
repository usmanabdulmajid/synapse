library;

import '../../l10n/l10n.dart';
import '../tokens/color_tokens.dart';
import '../tokens/glass.dart';
import '../tokens/ink.dart';
import '../tokens/motion.dart';
import '../tokens/scales.dart';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

@immutable
final class GlassNavItem {
  const GlassNavItem({required this.icon, required this.label});

  final IconData icon;

  final String label;

  String get semanticsLabel => label;
}

const Key navDestinationsKey = Key('glass-nav-destinations');

class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAddNote,
    this.addTooltip,
    this.addSemanticsLabel,
    super.key,
  });

  final List<GlassNavItem> items;

  final int selectedIndex;

  final ValueChanged<int> onSelect;

  final VoidCallback onAddNote;

  final String? addTooltip;

  final String? addSemanticsLabel;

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
                    child: _NavSurface(
                      clip: _pill,
                      border: context.synapseColors.outlineHairline,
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
                  _NavSurface(
                    clip: _round,
                    fill: context.synapseColors.primary,

                    child: Semantics(
                      container: true,
                      button: true,
                      label: addSemanticsLabel ?? context.l10n.designNewNote,
                      onTap: onAddNote,
                      child: Tooltip(
                        message: addTooltip ?? context.l10n.designAddNote,
                        child: InkWell(
                          onTap: onAddNote,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: SynapseGlass.addButton,
                            height: SynapseGlass.addButton,
                            child: Center(
                              child: ExcludeSemantics(
                                child: _AddGlyph(
                                  color: context.synapseColors.onPrimary,
                                ),
                              ),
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
  const _AddGlyph({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Icon(LucideIcons.plus, size: SynapseGlass.icon, color: color);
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
    final colors = context.synapseColors;
    final foreground = widget.selected
        ? colors.primary
        : colors.onSurfaceVariant;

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
                        alignment: AlignmentDirectional.centerStart,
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

class _NavSurface extends StatelessWidget {
  const _NavSurface({
    required this.clip,
    required this.child,
    this.fill,
    this.border,
  });

  final BorderRadius clip;
  final Widget child;

  final Color? fill;

  final Color? border;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill ?? colors.surface,
        borderRadius: clip,
        border: border == null
            ? null
            : Border.all(color: border!, width: SynapseGlass.hairline),
      ),
      child: ClipRRect(borderRadius: clip, child: child),
    );
  }
}
