import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../storage/indexeddb_store.dart';
import 'v1_import.dart';

class PwaImportAction extends StatefulWidget {
  const PwaImportAction({required this.onImported, super.key});
  final VoidCallback onImported;

  @override
  State<PwaImportAction> createState() => _PwaImportActionState();
}

class _PwaImportActionState extends State<PwaImportAction> {
  final _picker = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,application/json'
    ..setAttribute('hidden', '');
  late final JSFunction _onChange;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _onChange = ((web.Event _) {
      final file = _picker.files?.item(0);
      if (file != null && !_busy) unawaited(_import(file));
    }).toJS;
    _picker.addEventListener('change', _onChange);
    web.document.body!.appendChild(_picker);
  }

  @override
  void dispose() {
    _picker.removeEventListener('change', _onChange);
    _picker.remove();
    super.dispose();
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _import(web.File file) async {
    setState(() => _busy = true);
    try {
      if (file.size > V1ImportData.maxBytes) {
        throw const FormatException('Choose a Logit JSON file under 16 MiB.');
      }
      final buffer = await file.arrayBuffer().toDart;
      final String text;
      try {
        text = utf8.decode(buffer.toDart.asUint8List());
      } on FormatException {
        throw const FormatException('Choose a UTF-8 JSON file.');
      }
      final data = V1ImportData.parse(text);
      if (!mounted) return;
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import records?'),
          content: Text(
            '${data.transactions.length} Finance · ${data.calorieRecords.length} Calories\n\n'
            'New records will be saved on this device. Identical records are skipped. '
            'If an existing ID has different data, the entire import is canceled.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (approved != true || !mounted) return;
      final result = await IndexedDbStore.instance.importV1(data);
      if (!mounted) return;
      widget.onImported();
      _notify(
        'Import complete. ${result.inserted} added · ${result.unchanged} already saved.',
      );
    } on FormatException catch (error) {
      _notify(error.message);
    } on ImportConflictException {
      _notify(
        'Import canceled. An existing ID has different data. No records were changed.',
      );
    } catch (_) {
      _notify(
        'Could not complete the import. Check available device storage and try again.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Import JSON',
    onPressed: _busy
        ? null
        : () {
            _picker.value = '';
            // iOS requires the picker to open synchronously from a user gesture.
            _picker.click();
          },
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    icon: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_busy)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            const Icon(Icons.file_upload_outlined, size: 22),
          const Text('Import', style: TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}
