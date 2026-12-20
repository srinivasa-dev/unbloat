import 'package:material_ui/material_ui.dart';

import 'core/app_constants.dart';
import 'core/app_controller.dart';
import 'core/models/cleanup_item.dart';
import 'theme/unbloat_theme.dart';
import 'ui/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  runApp(UnbloatApp(controller: controller));
  controller.initialize();
}

class UnbloatApp extends StatelessWidget {
  const UnbloatApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final darkColors =
            controller.settings.darkVariant == DarkVariant.pureBlack
            ? UnbloatColors.pureBlack
            : UnbloatColors.slateDark;

        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          themeMode: toFlutterThemeMode(controller.settings.themePreference),
          theme: buildUnbloatTheme(UnbloatColors.light, Brightness.light),
          darkTheme: buildUnbloatTheme(darkColors, Brightness.dark),
          home: AppShell(controller: controller),
        );
      },
    );
  }
}
