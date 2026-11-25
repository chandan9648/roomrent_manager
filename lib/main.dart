import 'package:flutter/material.dart';
import 'screens/startup_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_exit_scope.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RoomRentApp());
}

class RoomRentApp extends StatefulWidget {
  const RoomRentApp({super.key, this.home = const StartupScreen()});
  final Widget home;
  @override
  State<RoomRentApp> createState() => _RoomRentAppState();
}

class _RoomRentAppState extends State<RoomRentApp> {
  late final ThemeController _theme = ThemeController();
  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ThemeScope(
        controller: _theme,
        child: ListenableBuilder(
            listenable: _theme,
            builder: (context, child) => MaterialApp(
                  title: 'RoomRent Manager',
                  debugShowCheckedModeBanner: false,
                  theme: buildAppTheme(Brightness.light),
                  darkTheme: buildAppTheme(Brightness.dark),
                  themeMode: _theme.mode,
                  home: AppExitScope(child: widget.home),
                )),
      );
}
