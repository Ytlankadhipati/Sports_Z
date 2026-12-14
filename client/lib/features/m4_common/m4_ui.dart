import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sports_z/core/network/api_exception.dart';
import 'package:sports_z/features/m4_common/counterpart.dart';
import 'package:sports_z/shared/theme/app_theme.dart';

const m4Bottom = AppColors.darkWarmBottom;

extension M4ThemeContext on BuildContext {
  bool get isLight => Theme.of(this).brightness == Brightness.light;
  Color get m4TextPrimary => isLight ? AppColors.textPrimary : Colors.white;
  Color get m4TextSecondary =>
      isLight ? AppColors.textSecondary : Colors.white70;
  Color get m4TextMuted => isLight ? AppColors.textMuted : Colors.white54;
}

/// Shared dark page shell for all M4 screens (same look as Saved).
class M4Page extends StatelessWidget {
  const M4Page({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bgGradient = isLight
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.lightGold, Colors.white],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mustard900, m4Bottom],
          );
    final titleColor = isLight ? AppColors.deepAccent : Colors.white;
    final backIconColor = isLight ? AppColors.deepAccent : Colors.white;
    final subtitleColor = isLight ? AppColors.textSecondary : Colors.white60;

    return Scaffold(
      backgroundColor: isLight ? Colors.white : m4Bottom,
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 2),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back, color: backIconColor),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ...actions,
                  ],
                ),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    subtitle!,
                    style: TextStyle(color: subtitleColor, fontSize: 14),
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders loading / error (with retry) / data for any AsyncValue.
Widget m4Async<T>(
  AsyncValue<T> value, {
  required Widget Function(T data) data,
  required VoidCallback onRetry,
}) {
  return value.when(
    loading: () =>
        const Center(child: CircularProgressIndicator(color: AppColors.gold)),
    error: (error, _) => M4Message(
      icon: Icons.error_outline,
      text: apiErrorText(error),
      actionLabel: 'Retry',
      onAction: onRetry,
    ),
    data: data,
  );
}

class M4Message extends StatelessWidget {
  const M4Message({
    super.key,
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isLight ? AppColors.textMuted : Colors.white38,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isLight ? AppColors.textSecondary : Colors.white70,
                fontSize: 15,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class M4Card extends StatelessWidget {
  const M4Card({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: isLight
            ? AppColors.surface
            : Colors.white.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isLight
              ? const BorderSide(color: AppColors.border, width: 1)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }
}

class M4Avatar extends StatelessWidget {
  const M4Avatar(this.who, {super.key, this.radius = 22});
  final Counterpart who;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = who.photoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.mustard700,
      backgroundImage: (url != null && url.isNotEmpty)
          ? NetworkImage(url)
          : null,
      child: (url == null || url.isEmpty)
          ? Text(
              who.initials,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

class M4StatusChip extends StatelessWidget {
  const M4StatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'accepted' || 'active' => AppColors.success,
      'requested' => AppColors.goldBright,
      'declined' || 'ended' || 'revoked' || 'blocked' => AppColors.error,
      _ => Colors.white54,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class M4Pill extends StatelessWidget {
  const M4Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = context.isLight;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.gold,
        backgroundColor: isLight ? AppColors.surface : Colors.white12,
        labelStyle: TextStyle(
          color: selected
              ? (isLight ? AppColors.deepAccent : Colors.black)
              : (isLight ? AppColors.textPrimary : Colors.white70),
          fontWeight: FontWeight.w600,
        ),
        side: isLight
            ? BorderSide(color: selected ? AppColors.gold : AppColors.border)
            : BorderSide.none,
      ),
    );
  }
}

InputDecoration m4Input(String label, {String? hint, BuildContext? context}) {
  final isLight = context != null ? context.isLight : true;
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(
      color: isLight ? AppColors.textSecondary : Colors.white60,
    ),
    hintStyle: TextStyle(color: isLight ? AppColors.textMuted : Colors.white30),
    filled: true,
    fillColor: isLight
        ? AppColors.surface
        : Colors.white.withValues(alpha: 0.07),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isLight ? AppColors.border : Colors.transparent,
      ),
    ),
    counterStyle: TextStyle(
      color: isLight ? AppColors.textMuted : Colors.white38,
    ),
  );
}

ButtonStyle m4PrimaryButton() => ElevatedButton.styleFrom(
  backgroundColor: AppColors.gold,
  foregroundColor: Colors.black,
  minimumSize: const Size.fromHeight(50),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
);

void m4Snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs [action]; shows [success] on completion or the API error text on failure.
Future<bool> m4Run(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (success != null && context.mounted) m4Snack(context, success);
    return true;
  } catch (error) {
    if (context.mounted) m4Snack(context, apiErrorText(error));
    return false;
  }
}
