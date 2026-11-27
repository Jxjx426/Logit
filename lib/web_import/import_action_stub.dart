import 'package:flutter/widgets.dart';

class PwaImportAction extends StatelessWidget {
  const PwaImportAction({required this.onImported, super.key});
  final VoidCallback onImported;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
