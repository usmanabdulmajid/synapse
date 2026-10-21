library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../design/design.dart';

enum SettingsRowTone { normal, quiet, destructive }

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.showChevron = true,
    this.showBorder = true,
    this.tone = SettingsRowTone.normal,
    super.key,
  });

  final IconData icon;

  final String title;

  final String? subtitle;

  final VoidCallback? onTap;

  final Widget? trailing;

  final bool showChevron;

  final bool showBorder;

  final SettingsRowTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final quiet = tone == SettingsRowTone.quiet;
    final destructive = tone == SettingsRowTone.destructive;

    final iconColour = destructive ? colors.error : colors.onSurfaceVariant;
    final titleColour = destructive
        ? colors.error
        : quiet
        ? colors.onSurfaceVariant
        : colors.onCanvas;
    final titleStyle =
        (quiet ? theme.textTheme.bodyLarge : theme.textTheme.titleMedium)
            ?.copyWith(color: titleColour);

    final standalone =
        showBorder && !_SettingsGroupScope.suppressesRowBorder(context);
    final content = InkWell(
      onTap: onTap,

      borderRadius: standalone
          ? BorderRadius.circular(SynapseRadius.xxl)
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SynapseSizing.tapTargetMin,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SynapseSpacing.lg,
            vertical: SynapseSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: SynapseSizing.glyphMd, color: iconColour),
              const SizedBox(width: SynapseSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: titleStyle),
                    if (subtitle case final subtitle?) ...[
                      const SizedBox(height: SynapseSpacing.xs),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing case final trailing?) ...[
                const SizedBox(width: SynapseSpacing.md),
                trailing,
              ] else if (onTap != null && showChevron) ...[
                const SizedBox(width: SynapseSpacing.sm),
                Icon(
                  LucideIcons.chevron_right,
                  size: SynapseSizing.glyphSm,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!standalone) {
      return MergeSemantics(child: content);
    }

    return MergeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SynapseRadius.xxl),
          border: Border.all(
            color: colors.outlineHairline,
            width: SynapseGlass.hairline,
          ),
        ),
        child: content,
      ),
    );
  }
}

class _SettingsGroupScope extends InheritedWidget {
  const _SettingsGroupScope({required super.child});

  static bool suppressesRowBorder(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SettingsGroupScope>() != null;

  @override
  bool updateShouldNotify(_SettingsGroupScope oldWidget) => false;
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.synapseColors;

    return _SettingsGroupScope(
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SynapseRadius.xxl),
          side: BorderSide(
            color: colors.outlineHairline,
            width: SynapseGlass.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const _HairlineDivider(),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    this.description,
    super.key,
  });

  final String title;

  final String? description;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeading(title),
        if (description case final description?) ...[
          const SizedBox(height: SynapseSpacing.xs),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: SynapseSpacing.md),
        SettingsGroup(children: children),
      ],
    );
  }
}

class SettingsInfoSection extends StatelessWidget {
  const SettingsInfoSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeading(title),
        const SizedBox(height: SynapseSpacing.md),
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) const SizedBox(height: SynapseSpacing.md),
          children[index],
        ],
      ],
    );
  }
}

class SettingsSpinner extends StatelessWidget {
  const SettingsSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: SynapseSizing.glyphSm,
      height: SynapseSizing.glyphSm,
      child: CircularProgressIndicator(),
    );
  }
}

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: SynapseGlass.hairline,
      thickness: SynapseGlass.hairline,
      color: context.synapseColors.outlineHairline,
      indent: SynapseSpacing.lg + SynapseSizing.glyphMd + SynapseSpacing.md,
    );
  }
}

class SettingsSectionHeading extends StatelessWidget {
  const SettingsSectionHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return Semantics(
      container: true,
      header: true,
      label: title,
      child: ExcludeSemantics(
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
