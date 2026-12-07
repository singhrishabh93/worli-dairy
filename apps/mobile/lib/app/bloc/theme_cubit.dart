import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/storage/local_store.dart';

/// Light / dark / system theme, persisted across launches.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._store) : super(_read(_store));

  final LocalStore _store;
  static const _key = 'theme_mode';

  static ThemeMode _read(LocalStore store) {
    switch (store.getString(_key)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> set(ThemeMode mode) async {
    emit(mode);
    await _store.setString(_key, mode.name);
  }

  /// Simple toggle used by the top-bar icon: light ⇄ dark.
  Future<void> toggle(Brightness current) async {
    await set(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
  }
}
