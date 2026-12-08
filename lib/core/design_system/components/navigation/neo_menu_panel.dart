import 'package:flutter/material.dart';

import '../../theme/saveup_colors.dart';
import '../../theme/saveup_shadows.dart';
import '../../tokens/app_borders.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_motion.dart';
import '../../tokens/app_radii.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// Opción del panel lateral `≡`.
class NeoMenuOption {
  const NeoMenuOption({
    required this.label,
    required this.icon,
    this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;

  /// `null` = opción deshabilitada.
  final VoidCallback? onTap;
  final Widget? badge;

  bool get enabled => onTap != null;
}

/// Panel lateral derecho con cabecera de usuario y secciones.
///
/// Reemplaza a `NeoMoreMenu` como menú de cuenta: se abre desde `≡`, ocupa la
/// altura completa y agrupa opciones generales, «Ajustes» y acciones
/// destructivas. Respeta `MediaQuery.disableAnimations`.
abstract final class NeoMenuPanel {
  static Future<void> show(
    BuildContext context, {
    required String name,
    required String email,
    String? avatarLabel,
    Widget? avatar,
    List<NeoMenuOption> options = const <NeoMenuOption>[],
    List<NeoMenuOption> settings = const <NeoMenuOption>[],
    List<NeoMenuOption> destructive = const <NeoMenuOption>[],
  }) {
    final Duration duration = AppMotion.respect(context, AppMotion.page);
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar menú',
      barrierColor: AppColors.ink.withValues(alpha: 0.5),
      transitionDuration: duration,
      pageBuilder: (BuildContext context, _, _) => _NeoMenuPanelBody(
        name: name,
        email: email,
        avatarLabel: avatarLabel,
        avatar: avatar,
        options: options,
        settings: settings,
        destructive: destructive,
      ),
      transitionBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            if (duration == Duration.zero) {
              return Align(alignment: Alignment.centerRight, child: child);
            }
            final Animation<Offset> slide =
                Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: AppMotion.curve),
                );
            return SlideTransition(
              position: slide,
              child: Align(alignment: Alignment.centerRight, child: child),
            );
          },
    );
  }
}

class _NeoMenuPanelBody extends StatelessWidget {
  const _NeoMenuPanelBody({
    required this.name,
    required this.email,
    required this.avatarLabel,
    required this.avatar,
    required this.options,
    required this.settings,
    required this.destructive,
  });

  final String name;
  final String email;
  final String? avatarLabel;
  final Widget? avatar;
  final List<NeoMenuOption> options;
  final List<NeoMenuOption> settings;
  final List<NeoMenuOption> destructive;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final SaveUpShadows shadows = theme.extension<SaveUpShadows>()!;
    final double width = (MediaQuery.sizeOf(context).width * 0.86).clamp(
      0.0,
      380.0,
    );
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        color: colors.menuPanel,
        border: Border(
          left: BorderSide(color: colors.border, width: AppBorders.bold),
        ),
        boxShadow: shadows.lg,
      ),
      child: Material(
        key: const ValueKey<String>('neo-menu-panel'),
        type: MaterialType.transparency,
        child: SafeArea(
          left: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Header(
                name: name,
                email: email,
                avatarLabel: avatarLabel,
                avatar: avatar,
              ),
              Divider(
                height: AppBorders.regular,
                thickness: AppBorders.regular,
                color: colors.border,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final NeoMenuOption option in options)
                        _MenuTile(option: option),
                      if (settings.isNotEmpty) ...<Widget>[
                        const _SectionLabel(label: 'Ajustes'),
                        for (final NeoMenuOption option in settings)
                          _MenuTile(option: option),
                      ],
                      if (destructive.isNotEmpty) ...<Widget>[
                        Divider(
                          height: AppSpacing.xl,
                          thickness: AppBorders.regular,
                          color: colors.border,
                        ),
                        for (final NeoMenuOption option in destructive)
                          _MenuTile(option: option, destructive: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.email,
    required this.avatarLabel,
    required this.avatar,
  });

  final String name;
  final String email;
  final String? avatarLabel;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaveUpColors colors = theme.extension<SaveUpColors>()!;
    final String initials = avatarLabel ?? _initials(name);
    final Widget avatarWidget =
        avatar ??
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: colors.border, width: AppBorders.regular),
          ),
          alignment: Alignment.center,
          child: initials.isEmpty
              ? Icon(Icons.person, size: 22, color: colors.onAccentSurface)
              : Text(
                  initials,
                  style: AppTypography.text(
                    size: 16,
                    weight: FontWeight.w700,
                    color: colors.onAccentSurface,
                  ),
                ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          avatarWidget,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar menú',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            color: colors.ink,
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.label(size: 11, color: colors.muted),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.option, this.destructive = false});

  final NeoMenuOption option;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final SaveUpColors colors = Theme.of(context).extension<SaveUpColors>()!;
    final bool enabled = option.enabled;
    final Color foreground = !enabled
        ? colors.muted
        : destructive
        ? colors.negativeText
        : colors.ink;
    return InkWell(
      onTap: enabled
          ? () {
              Navigator.of(context).pop();
              option.onTap!();
            }
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Icon(option.icon, size: 20, color: foreground),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  option.label,
                  style: AppTypography.text(
                    size: 15,
                    weight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
              if (option.badge != null) option.badge!,
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final List<String> parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return '';
  }
  final String first = parts.first.substring(0, 1);
  if (parts.length == 1) {
    return first.toUpperCase();
  }
  final String last = parts.last.substring(0, 1);
  return '$first$last'.toUpperCase();
}
