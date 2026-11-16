import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/network_status.dart';
import 'connectivity_banner_state.dart';
import 'freshness_text.dart';

class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectivityBannerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (icon, title, background, foreground) = switch (state.network) {
      NetworkStatus.online => (
        Icons.cloud_done_outlined,
        'En línea',
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      NetworkStatus.offline => (
        Icons.cloud_off_outlined,
        'Sin conexión',
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
      NetworkStatus.checking => (
        Icons.sync,
        'Comprobando conexión…',
        scheme.surfaceContainerHigh,
        scheme.onSurface,
      ),
    };
    final detail = freshnessText(
      context,
      state.lastSuccessAt,
      syncing: state.isSyncing,
    );

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Estado de conexión: $title. $detail',
      child: ExcludeSemantics(
        child: Material(
          color: background,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: foreground, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: textTheme.labelLarge?.copyWith(
                                color: foreground,
                              ),
                            ),
                            Text(
                              detail,
                              style: textTheme.bodySmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.isSyncing)
                  LinearProgressIndicator(
                    minHeight: 2,
                    color: foreground,
                    backgroundColor: Colors.transparent,
                  )
                else
                  const SizedBox(height: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
