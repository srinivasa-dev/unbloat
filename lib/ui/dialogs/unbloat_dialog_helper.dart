import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/unbloat_theme.dart';

/// Displays an Unbloat modal dialog with a crisp frosted backdrop overlay,
/// clear dark/light scrim, and elevated surface separation.
Future<T?> showUnbloatDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final uc = context.uc;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: uc.dialogBarrier,
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (dialogContext, _, _) =>
        SafeArea(child: builder(dialogContext)),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 6 * animation.value,
          sigmaY: 6 * animation.value,
        ),
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}
