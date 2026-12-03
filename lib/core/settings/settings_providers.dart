import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Light / dark / system. M4 wires this to the Settings screen and saves it.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// null = follow the phone's language. M4 wires this to Settings.
final localeProvider = StateProvider<Locale?>((ref) => null);
