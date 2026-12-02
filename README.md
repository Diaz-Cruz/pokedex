# Pokédex

Pokédex offline-first en Flutter. Los datos vienen de PokeAPI (GraphQL), se guardan en una base local SQLite con Drift y la interfaz lee siempre de la base local.

Este README es el resumen. El detalle de cada decisión, las tablas columna a columna, las consultas y las pruebas están en la [documentación técnica](docs/documentacion-tecnica.md).

| Catálogo | Detalle | Filtro de tipo | Trivia |
| --- | --- | --- | --- |
| <img src="docs/capturas/catalogo.png" width="200"> | <img src="docs/capturas/detalle-tema-tipo.png" width="200"> | <img src="docs/capturas/filtro-tipos.png" width="200"> | <img src="docs/capturas/trivia-silueta.png" width="200"> |

## Qué hace

- **Catálogo** de los 1 025 Pokémon, con búsqueda por nombre, filtros por tipo y generación y orden por número, nombre o total de estadísticas. Todo funciona sin conexión y se recuerda entre sesiones.
- **Detalle** de cada Pokémon: estadísticas (barras o radar), habilidades, cadena evolutiva, debilidades y resistencias, movimientos por versión y método, formas, shiny, sprite animado y una tarjeta para compartir. Se descarga la primera vez que se abre y queda guardado.
- **Favoritos**, en su propia pestaña.
- **Trivia** «¿Quién es este Pokémon?»: siluetas, puntuación, ranking y logros; en español e inglés y sin conexión.
- **Indicador de conexión** global, al pie de todas las pantallas: estado, vigencia de los datos y sincronización.
- **Herramientas de evaluación** en Ajustes: simulador de API caída, comprobación de integridad e inspector de base de datos con consola SQL.

Sin conexión y con datos, la app funciona igual con lo guardado. Sin conexión y sin datos, lo explica y ofrece reintentar.

## Arquitectura

Organizada por funcionalidades (`catalog`, `favorites`, `trivia`, `settings`), cada una con tres capas. La regla es una: **el dominio no depende de nadie; todos dependen del dominio**.

| Capa | Responsabilidad | Nunca importa |
| --- | --- | --- |
| `domain` | Entidades, contratos y reglas de negocio, en Dart puro | Flutter, Drift, GraphQL, Riverpod |
| `data` | Drift, GraphQL, DTOs, mapeadores, repositorios | `presentation` |
| `presentation` | Pantallas, widgets y estado con Riverpod | `data`, Drift, GraphQL |

```mermaid
flowchart LR
    A[PokeAPI] -->|DTO validado| B[(SQLite)]
    B -->|watch| C[Entidad]
    C -->|provider| D[Pantalla]
```

- **Inversión de dependencias.** La presentación conoce solo la interfaz del repositorio; `main.dart` inyecta la implementación y es el único archivo que ve las dos capas. En las pruebas se sustituye por un repositorio falso.
- **Navegación** declarativa con `go_router`: cuatro pestañas con pila propia (`StatefulShellRoute`) y el detalle colgando de catálogo y de favoritos.
- **Errores en dos niveles.** `RemoteException` no sale de `data`; `Failure` es lo que entiende la interfaz. Los traduce una sola función con un `switch` exhaustivo sobre clases selladas.

Más en [Arquitectura](docs/documentacion-tecnica.md#arquitectura) y [Estructura del proyecto](docs/documentacion-tecnica.md#estructura-del-proyecto).

## Persistencia local

SQLite con Drift, `schemaVersion` 4, una sola instancia de base para toda la app.

| Tablas | Contenido | Quién escribe |
| --- | --- | --- |
| `pokemon`, `types`, `pokemon_types` | Catálogo y sus tipos (N:M) | La sincronización |
| `pokemon_stats`, `abilities`, `pokemon_abilities`, `moves`, `pokemon_moves`, `evolution_nodes`, `type_efficacy` | Detalle | La sincronización |
| `sync_metadata` | Estado, avance, última sync y huella de cada recurso | La sincronización |
| `favorites`, `trivia_results`, `trivia_answers` | Datos del usuario | Solo el usuario |

- **La clave la decide el dueño del dato.** En el catálogo es el id de PokeAPI, así repetir el sync actualiza en vez de duplicar. En las partidas de trivia es autoincremental, porque solo existen en el teléfono.
- **Tipos normalizados**, no un texto `"fire,flying"`: filtrar por tipo es un join indexado.
- **Los datos del usuario van en tablas propias** que ningún sync ni restauración toca.
- **Se normaliza lo que se consulta**; lo que solo se muestra (grupos huevo, juegos) va como JSON en la fila.
- **Índices** para cada filtro y orden, con su `EXPLAIN QUERY PLAN` documentado. La búsqueda `LIKE '%texto%'` no usa índice a propósito: son unas mil filas.
- **Tres migraciones** (1→2 detalle, 2→3 huella, 3→4 trivia), cada una en su bloque y comprobada sobre una base real sin perder favoritos.
- **Imágenes** en caché de disco (3 000 archivos, 365 días) y 60 MB en memoria; se decodifican al tamaño al que se dibujan.

Más en [Persistencia local](docs/documentacion-tecnica.md#persistencia-local).

## Offline-first

La interfaz lee solo de la base local; la red solo escribe en ella. El contrato lo garantiza por su forma: las lecturas son `Stream` que salen de Drift y `refresh()` devuelve `Future<void>`. No hay camino por el que un dato remoto llegue a un widget sin pasar por SQLite.

Con datos locales nunca se muestra una pantalla de error: si falla la red, se sigue viendo lo guardado.

## GraphQL y paginación

- **Por qué GraphQL.** Con REST el catálogo costaría unas 2 000 peticiones; con GraphQL son 6, de 200 Pokémon cada una. El servidor permite 100 por hora.
- **Paginación** por offset/limit ordenando por id, con el total remoto para saber cuándo terminar.
- **Detalle en una sola petición** por Pokémon, que se guarda en una sola transacción. La respuesta (cientos de KB) se convierte fuera del hilo de la interfaz con `Isolate.run`.
- **DTOs que validan** forma y contenido: si un dato es inválido no se guarda nada parcial.
- **Timeout** de 20 s y seis tipos de fallo distintos, cada uno con su reacción.
- **Sin caché en el cliente GraphQL**: la única fuente de lectura es Drift.

Más en [Uso de GraphQL](docs/documentacion-tecnica.md#uso-de-graphql-y-estrategia-de-paginación).

## Sincronización

- **Unidireccional**, de PokeAPI a la base. Catálogo completo en segundo plano; detalle bajo demanda; eficacia de tipos una sola vez.
- **Vigencia de 24 horas** por recurso. Se dispara al arrancar, al reconectar y a mano (lo manual ignora la vigencia).
- **Idempotente.** Upsert sobre el id de PokeAPI, nunca `INSERT OR REPLACE`: repetir el sync deja lo mismo y no rompe favoritos.
- **Reanudable.** Cada página se guarda con su avance en la misma transacción; un sync cortado sigue donde iba.
- **Un sync por recurso** a la vez (single-flight).
- **Reintentos** solo ante fallos pasajeros (timeout, 5xx, 429): 4 intentos, esperas de 2, 4 y 8 s con ±20 % de azar.
- **Detección de alteraciones.** Cada recurso guarda la huella SHA-256 de su contenido. Si alguien cambia la base, la app lo detecta (al arrancar, al reconectar, al abrir un detalle y cada 2 minutos) y restaura desde PokeAPI. Comprobar es local y no gasta peticiones.

Más en [Estrategia de sincronización](docs/documentacion-tecnica.md#estrategia-de-sincronización), [ADR-001](docs/adr/001-base-local-fuente-de-verdad.md) y [ADR-002](docs/adr/002-deteccion-de-alteraciones.md).

## Conectividad

«Estar conectado» son tres preguntas: si hay red, si hay salida a Internet y si la API responde. El indicador **nunca dice «En línea» sin una respuesta real de PokeAPI**.

| Estado | Cuándo |
| --- | --- |
| Sin conexión | No hay salida a Internet |
| Servicio no disponible | Hay Internet, pero la API falló |
| Sincronizando… | En línea y con un sync en curso |
| En línea | La API respondió bien |

- **La salud de la API** sale de las peticiones reales, que pasan todas por una sola puerta (`GraphQLGateway`). No hay un temporizador preguntando: gastaría el límite.
- **La salida a Internet** se comprueba contra Cloudflare, no contra PokeAPI.
- **Histéresis de 2 s** para bajar a «Sin conexión»; volver es inmediato. Evita parpadeos con microcortes.
- **Al reconectar** se comprueba la API, se reanuda el sync y se verifica la integridad, sin tocar la app.
- **Cada estado tiene icono y texto**, no solo color, y se anuncia al lector de pantalla.

Más en [Gestión de conectividad](docs/documentacion-tecnica.md#gestión-de-conectividad).

## Herramientas de evaluación

En la pestaña **Ajustes**:

- **Simular API caída.** La puerta de GraphQL responde un 503 sin salir a la red. Es un 503 y no un corte de red porque lo que se demuestra es la API caída con red activa: recorre el mismo camino que un fallo real.
- **Comprobar integridad ahora.** La misma comprobación que la app hace sola, a demanda.
- **Inspector de base de datos.** Filas por tabla y consola SQL. Vive dentro de la app para que Drift se entere de los cambios y la pantalla los refleje.

Para ver una restauración: en el inspector, `UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25`; al abrir su detalle, el nombre vuelve a «Pikachu» solo y el favorito sigue.

Más en [Herramientas de evaluación](docs/documentacion-tecnica.md#herramientas-de-evaluación).

## Interfaz

| Teléfono en horizontal | Tableta |
| --- | --- |
| <img src="docs/capturas/responsivo-horizontal.png" width="400"> | <img src="docs/capturas/detalle-tableta.png" width="400"> |

- **Responsiva (RF-CAT-06)** por el ancho de la ventana, con las tres clases de Material 3: barra inferior o riel lateral, cuadrícula con las columnas que quepan y detalle en dos columnas desde 840 dp.
- **Tema** con superficies neutras fijas y un color de acento. El detalle lo reconstruye con el color del tipo del Pokémon (RF-CAT-07); hay tema oscuro (RF-COM-06).
- **Recursos gráficos** dentro de la app: 18 iconos de tipo (MIT) y la fuente Outfit (OFL), con sus licencias en `assets/`. El artwork y los sprites animados vienen de `PokeAPI/sprites` en GitHub y se guardan en caché.
- **Carga con esqueleto** en lugar de un indicador circular.

Más en [Funcionalidades implementadas](docs/documentacion-tecnica.md#funcionalidades-implementadas).

## Accesibilidad

| Requisito | Cómo se cumple |
| --- | --- |
| RNF-ACC-01 Semántica | Cada tarjeta se lee como una frase; imágenes y botones de icono con etiqueta; títulos como encabezados |
| RNF-ACC-02 Contraste 4,5:1 | Texto blanco o negro elegido con la fórmula WCAG: el mejor de los dos nunca baja de 4,58:1, con cualquier color |
| RNF-ACC-03 Objetivos de 48 dp | Controles de Material con zona táctil ampliada |
| RNF-ACC-04 Texto al 200 % | Sin alturas fijas; las tarjetas crecen con la letra |
| RNF-ACC-05 No solo color | Icono y texto en cada estado, tipo, acierto y logro |

Se verifica con pruebas automáticas (`test/accessibility/`): las tres comprobaciones de accesibilidad de Flutter y el dibujo con texto al doble, sobre catálogo, detalle, trivia y Ajustes, en tema claro y oscuro. Con «quitar animaciones» activo no hay esqueleto animado, entradas ni sprites animados.

Más en [Accesibilidad](docs/documentacion-tecnica.md#accesibilidad).

## Calidad y rendimiento

- `flutter analyze` sin avisos, con `strict-casts` y `strict-raw-types`; código formateado con `dart format`.
- 191 pruebas: esquema y migraciones, sincronización, reintentos, integridad, conectividad, navegación, trivia, contraste y accesibilidad.
- Comentarios que explican el porqué en los puntos que alguien podría «simplificar» y romper.
- Listas que construyen solo lo visible, consultas indexadas, SQLite y conversión de respuestas fuera del hilo de la interfaz, memoria de imágenes acotada.

## Decisiones de alcance

- **Trivia bilingüe, resto en español.** Lo obligatorio es la trivia (RF-TRV-06); la infraestructura para extenderlo está puesta.
- **Estadísticas en barras y en radar**, con un selector.
- **Sin mapa de regiones (RF-COM-07) ni filtro por habilidad (RF-FIL-02)**: recomendados, no implementados. Un filtro por habilidad solo encontraría los Pokémon ya abiertos y engañaría.
- **Tipos, habilidades y movimientos en inglés**, como los da la API.

## Limitaciones conocidas

- Los nombres especiales pierden símbolos: `mr-mime` sale «Mr Mime».
- La caché de imágenes está en el directorio de caché; Android puede vaciarlo si falta espacio.
- La salud de la API se conoce por la última petición real: si se cae sin que la app pida nada, el indicador tarda en enterarse.
- El timeout deja de esperar, pero no cancela la petición HTTP.
- Los sprites animados solo se ven sin conexión si ya se vieron, y no existen para todos los Pokémon.
- El reloj de la trivia no se pausa al cambiar de pestaña.

Lista completa en [Limitaciones conocidas](docs/documentacion-tecnica.md#limitaciones-conocidas).

## Comandos

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
flutter analyze
flutter test
flutter test -t network --run-skipped
flutter run
```

La prueba etiquetada `network` gasta una petición real de PokeAPI y se omite por defecto.
