library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import 'appearance_providers.dart';
import 'settings_rows.dart';

class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SettingsSectionHeading('Appearance'),
        const SizedBox(height: SynapseSpacing.xs),
        Text(
          'Choose how Synapse looks',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SynapseSpacing.md),
        const ThemeModeSwitcher(),
      ],
    );
  }
}

class ThemeModeSwitcher extends ConsumerWidget {
  const ThemeModeSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.synapseColors;
    final mode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final radius = BorderRadius.circular(SynapseRadius.xxl);

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: colors.surface)),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in _AppearanceOption.values)
                  Expanded(
                    child: _Segment(
                      option: option,
                      selected: option.mode == mode,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .select(option.mode),
                    ),
                  ),
              ],
            ),
          ),

          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: colors.outlineHairline,
                    width: SynapseGlass.hairline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _AppearanceOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final radius = _radiusFor(option.mode);
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    final iconColour = selected ? colors.onPrimary : colors.onSurfaceVariant;

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : SynapseMotion.themeChange;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: option.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surface,

            borderRadius: radius,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: RoundedRectangleBorder(borderRadius: radius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SynapseSizing.tapTargetMin,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SynapseSpacing.xs,
                      vertical: SynapseSpacing.sm,
                    ),

                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: SynapseSpacing.sm,
                      runSpacing: SynapseSpacing.xs,
                      children: [
                        Icon(
                          option.icon,
                          size: SynapseSizing.glyphMd,
                          color: iconColour,
                        ),
                        Text(
                          option.label,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

BorderRadius _radiusFor(ThemeMode mode) => switch (mode) {
  ThemeMode.system => BorderRadius.horizontal(
    left: Radius.circular(SynapseRadius.xxl),
  ),
  ThemeMode.light => BorderRadius.zero,
  ThemeMode.dark => BorderRadius.horizontal(
    right: Radius.circular(SynapseRadius.xxl),
  ),
};

enum _AppearanceOption {
  system(label: 'System', icon: LucideIcons.smartphone, mode: ThemeMode.system),
  light(label: 'Light', icon: LucideIcons.sun, mode: ThemeMode.light),
  dark(label: 'Dark', icon: LucideIcons.moon, mode: ThemeMode.dark);

  const _AppearanceOption({
    required this.label,
    required this.icon,
    required this.mode,
  });

  final String label;
  final IconData icon;
  final ThemeMode mode;
}
