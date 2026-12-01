import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Contrato propio delante del paquete: en las pruebas no hay sistema
// operativo y se sustituye por un mapa en memoria.
abstract interface class KeyValueStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
}

class SharedPreferencesStore implements KeyValueStore {
  final _prefs = SharedPreferencesAsync();

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => SharedPreferencesStore(),
);
