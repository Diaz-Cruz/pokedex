import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/debug/database_inspector.dart';
import '../../../../core/ui/insets.dart';
import '../../../../core/ui/window_size.dart';

class InspectorScreen extends ConsumerStatefulWidget {
  const InspectorScreen({super.key});

  @override
  ConsumerState<InspectorScreen> createState() => _InspectorScreenState();
}

class _InspectorScreenState extends ConsumerState<InspectorScreen> {
  static const _maxRows = 100;
  static const _examples = [
    'SELECT * FROM sync_metadata',
    'SELECT id, name FROM pokemon WHERE id = 25',
    "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
  ];

  final _sql = TextEditingController(text: _examples.first);
  Map<String, int>? _counts;
  List<Map<String, Object?>>? _rows;
  String? _message;
  String? _error;

  DatabaseInspector get _inspector => ref.read(databaseInspectorProvider);

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  @override
  void dispose() {
    _sql.dispose();
    super.dispose();
  }

  Future<void> _loadCounts() async {
    final counts = await _inspector.tableCounts();
    if (mounted) setState(() => _counts = counts);
  }

  // Un error de SQL se muestra como texto; no rompe la pantalla.
  Future<void> _run() async {
    FocusScope.of(context).unfocus();
    try {
      final rows = await _inspector.run(_sql.text);
      if (!mounted) return;
      setState(() {
        _error = null;
        _rows = rows;
        _message = rows.isEmpty
            ? 'Ejecutado. Sin filas que mostrar.'
            : rows.length > _maxRows
            ? 'Mostrando $_maxRows de ${rows.length} filas.'
            : '${rows.length} fila(s).';
      });
      await _loadCounts();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _rows = null;
        _message = null;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final counts = _counts;
    final rows = _rows;

    return Scaffold(
      appBar: AppBar(title: const Text('Inspector')),
      body: ReadableWidth(
        maxWidth: 960,
        child: ListView(
          padding: const EdgeInsets.all(Insets.m),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filas por tabla',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _loadCounts,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Actualizar'),
                ),
              ],
            ),
            if (counts == null)
              const LinearProgressIndicator()
            else
              for (final e in counts.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.key)),
                      Text('${e.value}', style: theme.textTheme.titleSmall),
                    ],
                  ),
                ),
            const Divider(height: 32),
            Text('Consola SQL', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _sql,
              minLines: 2,
              maxLines: 5,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'SELECT, UPDATE, DELETE…',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final (i, example) in _examples.indexed)
                  ActionChip(
                    label: Text('Ejemplo ${i + 1}'),
                    tooltip: example,
                    onPressed: () => _sql.text = example,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _run,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Ejecutar'),
              ),
            ),
            const SizedBox(height: 12),
            if (_error case final error?)
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            if (_message case final message?) Text(message),
            if (rows != null && rows.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    for (final column in rows.first.keys)
                      DataColumn(label: Text(column)),
                  ],
                  rows: [
                    for (final row in rows.take(_maxRows))
                      DataRow(
                        cells: [
                          for (final column in rows.first.keys)
                            DataCell(Text(_cell(row[column]))),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Los JSON guardados en una columna pueden ser muy largos.
String _cell(Object? value) {
  final text = '$value';
  return text.length > 60 ? '${text.substring(0, 60)}…' : text;
}
