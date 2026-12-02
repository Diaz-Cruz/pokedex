import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/service_status.dart';
import '../../core/ui/insets.dart';
import '../../core/ui/status_colors.dart';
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

    final ok = StatusColors.ok(scheme.brightness);
    final warning = StatusColors.warning(scheme.brightness);

    // El fondo es neutro: el estado lo dicen el icono, su color y el texto.
    // Solo «Servicio no disponible» pinta toda la franja, porque es el único
    // que debe alarmar. La segunda línea dice de dónde salen los datos.
    final (icon, title, detail, accent) = switch (state.service) {
      ServiceStatus.offline => (
        Icons.cloud_off_outlined,
        'Sin conexión',
        'Datos locales · $fresh',
        scheme.onSurfaceVariant,
      ),
      ServiceStatus.unavailable => (
        Icons.warning_amber_rounded,
        'Servicio no disponible',
        'Red activa, API sin respuesta · '
            '${syncing ? 'reintentando' : 'datos locales'}',
        scheme.onError,
      ),
      ServiceStatus.checking => (
        Icons.sync,
        'Comprobando conexión…',
        freshLine,
        warning,
      ),
      ServiceStatus.online when syncing => (
        Icons.sync,
        'Sincronizando…',
        'En línea · puedes seguir navegando',
        warning,
      ),
      ServiceStatus.online => (
        Icons.cloud_done_outlined,
        'En línea',
        freshLine,
        ok,
      ),
    };
    final alarm = state.service == ServiceStatus.unavailable;
    final background = alarm ? scheme.error : scheme.surfaceContainerLowest;
    final foreground = alarm ? scheme.onError : scheme.onSurface;
    final muted = alarm ? scheme.onError : scheme.onSurfaceVariant;

    // Barra de estado al pie, como la de un programa de escritorio: una
    // línea fina que no le quita sitio a la cabecera. Si el texto no cabe
    // (estado largo, letra ampliada), el detalle baja a una segunda línea.
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Estado de conexión: $title. $detail',
      child: ExcludeSemantics(
        child: Material(
          color: background,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // El borde superior hace de barra de progreso al sincronizar.
                if (syncing)
                  LinearProgressIndicator(
                    minHeight: 2,
                    color: alarm ? scheme.onError : scheme.primary,
                    backgroundColor: scheme.outlineVariant,
                  )
                else
                  Container(height: 1, color: scheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.m,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: accent, size: 18),
                      const SizedBox(width: Insets.s),
                      Expanded(
                        child: Wrap(
                          spacing: Insets.s,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              title,
                              style: textTheme.labelMedium?.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              detail,
                              style: textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
