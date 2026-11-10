library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../tokens/color_tokens.dart';
import '../tokens/scales.dart';

class ScopeOption<T> {
  const ScopeOption({required this.label, required this.scope});

  final String label;

  final T scope;
}

class ScopeControl<T> extends StatelessWidget {
  const ScopeControl({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<ScopeOption<T>> options;

  final ScopeOption<T> selected;

  final ValueChanged<ScopeOption<T>> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return SizedBox(
      height: SynapseSizing.barSm,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.sm),
        itemCount: options.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: SynapseSpacing.sm),
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = identical(option, selected);
          return Center(
            child: MergeSemantics(
              child: Semantics(
                button: true,
                selected: isSelected,
                child: OutlinedButton(
                  onPressed: isSelected ? null : () => onSelected(option),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SynapseSpacing.md,
                    ),

                    backgroundColor: isSelected
                        ? colors.primaryContainer
                        : colors.surface,
                    foregroundColor: isSelected
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                    side: BorderSide(
                      color: isSelected
                          ? colors.primary
                          : colors.borderInteractive,
                    ),
                  ),

                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        const Icon(
                          LucideIcons.check,
                          size: SynapseSizing.glyphSm,
                        ),
                        const SizedBox(width: SynapseSpacing.xs),
                      ],
                      Text(option.label, style: theme.textTheme.labelMedium),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
