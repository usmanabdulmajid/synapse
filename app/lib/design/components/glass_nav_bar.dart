library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/glass.dart';
import '../tokens/scales.dart';
import '../tokens/state_layers.dart';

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
                      role: GlassRole.bar,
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
                    role: GlassRole.button,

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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;
    final scheme = Theme.of(context).colorScheme;

    final foreground = selected ? colors.primary : colors.onSurfaceVariant;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.semanticsLabel,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: SynapseGlass.itemMinWidth,
          minHeight: SynapseGlass.itemHeight,
        ),
        child: Material(
          color: selected
              ? scheme.primary.withValues(alpha: SynapseStateLayers.focus)
              : SynapseGlass.none,
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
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
                      item.icon,
                      size: SynapseGlass.icon,
                      color: foreground,
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: SynapseGlass.iconLabelGap),

                    ExcludeSemantics(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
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

class _GlassSurface extends StatelessWidget {
  const _GlassSurface({
    required this.clip,
    required this.role,
    required this.child,
  });

  final BorderRadius clip;

  final GlassRole role;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!SynapseGlass.enabled) return child;
    final scheme = Theme.of(context).colorScheme;

    return RepaintBoundary(
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: clip,
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: SynapseGlass.blurRadius(role),
                  sigmaY: SynapseGlass.blurRadius(role),
                ),
                child: SizedBox.expand(),
              ),
            ),
          ),

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: SynapseGlass.fill(scheme, role).color,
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
    );
  }
}
