import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/pokemon_detail.dart';
import '../format/pokemon_format.dart';
import 'pokemon_card.dart';

class ShareCardButton extends StatelessWidget {
  const ShareCardButton({super.key, required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Compartir Pokémon Card',
      icon: const Icon(Icons.share_outlined),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        // Por encima de la barra de pestañas.
        useRootNavigator: true,
        builder: (_) => _SharePreview(detail: detail),
      ),
    );
  }
}

// La tarjeta se muestra antes de compartir: para fotografiar un widget tiene
// que estar dibujado y con su imagen cargada.
class _SharePreview extends StatefulWidget {
  const _SharePreview({required this.detail});

  final PokemonDetail detail;

  @override
  State<_SharePreview> createState() => _SharePreviewState();
}

class _SharePreviewState extends State<_SharePreview> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // Triple resolución para que no se vea pixelada en otros teléfonos.
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      final fileName = 'pokemon_${widget.detail.speciesId}.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes!.buffer.asUint8List(),
              mimeType: 'image/png',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          text:
              '${formatApiName(widget.detail.name)} '
              '${formatDexNumber(widget.detail.speciesId)}',
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: _cardKey,
              child: PokemonCard(detail: widget.detail),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _sharing ? null : _share,
              icon: const Icon(Icons.share),
              label: const Text('Compartir imagen'),
            ),
          ],
        ),
      ),
    );
  }
}
