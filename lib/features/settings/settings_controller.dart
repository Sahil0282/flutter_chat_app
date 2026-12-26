import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme.dart';

/// Appearance choices, saved on the device.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs)
    : _themeMode = _readThemeMode(_prefs.getString(_themeKey)),
      _accent = _readAccent(_prefs.getString(_accentKey));

  static Future<SettingsController> load() async =>
      SettingsController(await SharedPreferences.getInstance());

  static const _themeKey = 'theme_mode';
  static const _accentKey = 'accent';

  final SharedPreferences _prefs;
  ThemeMode _themeMode;
  NatterAccent _accent;

  ThemeMode get themeMode => _themeMode;
  NatterAccent get accent => _accent;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setAccent(NatterAccent accent) async {
    if (accent == _accent) return;
    _accent = accent;
    notifyListeners();
    await _prefs.setString(_accentKey, accent.name);
  }

  static ThemeMode _readThemeMode(String? value) => ThemeMode.values.firstWhere(
    (m) => m.name == value,
    orElse: () => ThemeMode.system,
  );

  static NatterAccent _readAccent(String? value) => NatterAccent.values
      .firstWhere((a) => a.name == value, orElse: () => NatterAccent.persimmon);
}
