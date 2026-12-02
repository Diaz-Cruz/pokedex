import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/service_status.dart';
import 'connectivity_banner_state.dart';
import 'freshness_text.dart';

class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectivityBannerProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final fresh = freshnessText(context, state.lastSuccessAt);
    final freshLine = fresh[0].toUpperCase() + fresh.substring(1);
    final syncing = state.isSyncing;

    // Cada estado tiene icono, texto y color propios; la segunda línea dice
    // de dónde salen los datos y de cuándo son.
    final (
      icon,
      title,
      detail,
      background,
      foreground,
    ) = switch (state.service) {
      ServiceStatus.offline => (
        Icons.cloud_off_outlined,
        'Sin conexión',
        'Datos locales · $fresh',
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
      ServiceStatus.unavailable => (
        Icons.warning_amber_rounded,
        'Servicio no disponible',
        'Red activa, API sin respuesta · '
            '${syncing ? 'reintentando' : 'datos locales'}',
        scheme.error,
        scheme.onError,
      ),
      ServiceStatus.checking => (
        Icons.sync,
        'Comprobando conexión…',
        freshLine,
        scheme.surfaceContainerHigh,
        scheme.onSurface,
      ),
      ServiceStatus.online when syncing => (
        Icons.sync,
        'Sincronizando…',
        'En línea · puedes seguir navegando',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      ServiceStatus.online => (
        Icons.cloud_done_outlined,
        'En línea',
        freshLine,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
    };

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
                if (syncing)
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
