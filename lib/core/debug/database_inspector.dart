import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';

// Herramienta de la demostración: conteos por tabla y consola SQL.
class DatabaseInspector {
  DatabaseInspector(this._db);

  final AppDatabase _db;

  Future<Map<String, int>> tableCounts() async => {
    for (final t in _db.allTables)
      t.actualTableName:
          (await _db
                  .customSelect(
                    'SELECT COUNT(*) AS c FROM "${t.actualTableName}"',
                  )
                  .getSingle())
              .read<int>('c'),
  };

  // Las consultas devuelven filas; el resto, nada.
  Future<List<Map<String, Object?>>> run(String sql) async {
    final statement = sql.trim();
    final lower = statement.toLowerCase();
    if (lower.startsWith('select') ||
        lower.startsWith('pragma') ||
        lower.startsWith('explain')) {
      return [
        for (final row in await _db.customSelect(statement).get()) row.data,
      ];
    }
    await _db.customStatement(statement);
    // SQL escrito a mano no avisa a Drift: sin esto los watch() no emiten y
    // la pantalla seguiría mostrando el valor anterior.
    _db.markTablesUpdated(_db.allTables);
    return const [];
  }
}

final databaseInspectorProvider = Provider<DatabaseInspector>(
  (ref) => DatabaseInspector(ref.watch(appDatabaseProvider)),
);
