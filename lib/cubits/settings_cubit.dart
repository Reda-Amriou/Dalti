import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/prefs.dart';

/// Client preferences (stored locally on the phone with shared_preferences).
class SettingsState {
  final ThemeMode themeMode;
  final String lang; // fr | ar | en
  final int alertThreshold; // alert when this many people are left ahead
  final bool smsFallback;
  final bool demoMode;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.lang = 'fr',
    this.alertThreshold = 3,
    this.smsFallback = true,
    this.demoMode = true,
  });

  bool get isRtl => lang == 'ar';
  Locale get locale => Locale(lang);

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? lang,
    int? alertThreshold,
    bool? smsFallback,
    bool? demoMode,
  }) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        lang: lang ?? this.lang,
        alertThreshold: alertThreshold ?? this.alertThreshold,
        smsFallback: smsFallback ?? this.smsFallback,
        demoMode: demoMode ?? this.demoMode,
      );
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({this.prefs})
      : super(prefs == null
            ? const SettingsState()
            : SettingsState(
                themeMode: prefs.themeMode,
                lang: prefs.language,
                alertThreshold: prefs.alertThreshold,
                smsFallback: prefs.smsFallback,
                demoMode: prefs.demoMode,
              ));

  final LocalPrefs? prefs;

  void setThemeMode(ThemeMode m) {
    prefs?.setThemeMode(m);
    emit(state.copyWith(themeMode: m));
  }

  void setLang(String l) {
    prefs?.setLanguage(l);
    emit(state.copyWith(lang: l));
  }

  void setAlertThreshold(int v) {
    prefs?.setAlertThreshold(v);
    emit(state.copyWith(alertThreshold: v));
  }

  void setSmsFallback(bool v) {
    prefs?.setSmsFallback(v);
    emit(state.copyWith(smsFallback: v));
  }

  void setDemoMode(bool v) {
    prefs?.setDemoMode(v);
    emit(state.copyWith(demoMode: v));
  }
}
