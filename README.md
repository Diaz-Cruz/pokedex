# Pokédex

Pokédex offline-first en Flutter. Los datos vienen de PokeAPI (GraphQL), se guardan en una base local SQLite con Drift y la interfaz lee siempre de la base local.

## Descripción

La app muestra el catálogo de Pokémon en una lista: imagen, número (`#025`), nombre y tipos de cada uno.

- **Con conexión.** Abre al instante y descarga el catálogo en segundo plano. La lista aparece con los primeros 200 y sigue creciendo mientras se navega. Deslizar hacia abajo fuerza una actualización.
- **Sin conexión, con datos.** Muestra el catálogo guardado. Las imágenes ya vistas salen de la caché en disco; las que nunca se descargaron muestran un icono de respaldo.
- **Sin conexión, sin datos.** Explica que aún no hay Pokémon descargados y ofrece «Reintentar».

| Catálogo en línea | Sin conexión, con datos | Sin conexión y sin datos | Sincronizando |
| --- | --- | --- | --- |
| <img src="docs/capturas/catalogo.png" width="200"> | <img src="docs/capturas/indicador-sin-conexion.png" width="200"> | <img src="docs/capturas/sin-conexion.png" width="200"> | <img src="docs/capturas/indicador-sincronizando.png" width="200"> |

Una barra inferior da acceso a cuatro pestañas: Catálogo, Favoritos, Trivia y Ajustes. Tocar un Pokémon del catálogo abre su detalle completo: estadísticas, habilidades, evoluciones, debilidades, movimientos, formas, shiny, favorito y una tarjeta para compartir. El catálogo se puede buscar por nombre, filtrar por tipo y generación y ordenar, todo sin conexión, y recuerda esas elecciones entre sesiones. Favoritos tiene su propia pestaña. Trivia es un juego de siluetas con puntuación, ranking y logros, en español e inglés, que funciona sin conexión. Ajustes reúne las herramientas de evaluación.

En lo alto de todas las pantallas hay un indicador con el estado de la conexión, de cuándo son los datos y si se está sincronizando.

La pantalla no toma decisiones: recibe un `CatalogViewState` ya calculado y lo traduce a widgets con un `switch` exhaustivo. La lista usa `ListView.builder`, que construye solo las filas visibles. Cada fila tiene una sola etiqueta de accesibilidad ("Número 25, Pikachu, tipo Electric") y los chips de tipo llevan siempre el nombre, no solo el color.

## Arquitectura

El proyecto está organizado por funcionalidades. Cada funcionalidad tiene tres capas y la regla es una sola: **el dominio no depende de nadie; todos dependen del dominio**.

| Capa | Responsabilidad | Puede importar | Nunca importa |
| --- | --- | --- | --- |
| `domain` | Qué es un Pokémon para la app, qué operaciones existen (contratos) y las reglas de negocio | Solo Dart puro | Flutter, Drift, GraphQL, Riverpod |
| `data` | Cómo se obtienen y guardan los datos: Drift, GraphQL, DTOs, mapeadores, implementación de repositorios | `domain`, Drift, GraphQL | `presentation` |
| `presentation` | Qué ve el usuario: widgets, pantallas, providers de estado | `domain`, Flutter, Riverpod | `data`, Drift, GraphQL |

La pantalla necesita datos que salen de Drift, pero no puede importar Drift. Se resuelve con inversión de dependencias:

1. El dominio declara la interfaz `PokemonRepository`.
2. La capa `data` la implementa con `PokemonRepositoryImpl`, que por dentro usa Drift.
3. La presentación solo conoce la interfaz.
4. Un provider de Riverpod decide qué implementación se inyecta. Es el único punto que conoce la clase concreta.

Así la dependencia de `data` apunta hacia `domain`. Cambiar Drift por otra base solo toca `data` y un provider, y en los tests el repositorio se sustituye sobrescribiendo el provider.

### Recorrido de un dato

Un mismo Pokémon tiene tres formas, una por capa: `PokemonDto` (como llega de la API), `PokemonRow` / `CatalogEntryRow` (como está guardado en SQLite) y `Pokemon` (lo que la app entiende). Si PokeAPI renombra un campo cambia solo el DTO; si cambian las tablas, solo la fila y su mapeador. La entidad y la interfaz no se enteran.

```mermaid
flowchart LR
    subgraph Escritura
        A[PokeAPI] -->|fromJson| B[PokemonDto]
        B -->|toCompanion| C[Companion]
        C -->|savePage| D[(SQLite)]
    end
    subgraph Lectura
        D -->|watch del join| E[CatalogEntryRow]
        E -->|toEntity| F[Pokemon]
        F -->|StreamProvider| G[CatalogViewState]
        G -->|ref.watch| H[Pantalla]
    end
```

Ninguna flecha va de PokeAPI a la pantalla sin pasar por SQLite.

### Navegación

La navegación es declarativa, con `go_router`: todas las pantallas están en un mapa de rutas con direcciones, en `lib/app/router.dart`. Para ir a una pantalla se va a su dirección (`context.go('/favorites')`); la pantalla visible es una función de la dirección actual.

```mermaid
flowchart TD
    A[MaterialApp.router<br>builder: indicador global al pie] --> B[AppShell<br>NavigationBar · StatefulShellRoute]
    B --> C[/catalog<br>Catálogo/]
    B --> D[/favorites<br>Favoritos/]
    B --> E[/trivia<br>Trivia/]
    B --> F[/settings<br>Ajustes/]
    C --> G[pokemon/:id<br>Detalle]
    D --> H[pokemon/:id<br>Detalle]
```

- **Shell.** `AppShell` no es una pantalla de contenido: dibuja la navegación (barra inferior o riel lateral, según el ancho) y coloca la pestaña activa.
- **Una pila por pestaña.** Cada pestaña es una rama de `StatefulShellRoute.indexedStack` con su propia pila, y sus pantallas siguen vivas aunque no se vean. Al cambiar de pestaña y volver se conserva la pantalla abierta y la posición de scroll. Tocar la pestaña activa vuelve a su pantalla inicial.
- **El detalle cuelga de dos ramas.** Se llega a él desde el catálogo y desde favoritos. Si colgara solo del catálogo, tocar un favorito sacaría al usuario de su pestaña. La misma pantalla se declara en `/catalog/pokemon/:id` y en `/favorites/pokemon/:id`.
- **El detalle recibe el id, no el objeto.** Leerá sus datos de la base observando ese id, igual que el catálogo. Pasar el `Pokemon` por la ruta mostraría una copia que no se actualiza con el sync.
- **Direcciones inválidas.** El `:id` llega como texto y se valida con `int.tryParse`; `/catalog/pokemon/abc` o una dirección fuera del mapa muestran una pantalla de "no existe", sin excepción.
- **El router vive en un provider.** `GoRouter` guarda el estado de la navegación. Creado dentro de un `build`, cada reconstrucción de la app (por ejemplo, al cambiar la conexión) crearía uno nuevo y devolvería al usuario al catálogo. `routerProvider` no es `autoDispose`: hay uno solo para toda la vida de la app.
- **La fila no sabe a dónde navega.** `PokemonTile` recibe `onTap` desde fuera, porque la misma fila irá a una dirección distinta según la pestaña que la use.

Los estados vacíos de Favoritos y de la trivia usan `EmptyStateView`, en `core/ui`, el mismo que usa el catálogo.

| Paquete | Rol | Por qué este | Alternativa descartada |
| --- | --- | --- | --- |
| `go_router` | Navegación declarativa por rutas | Lo mantiene el equipo de Flutter; `StatefulShellRoute` resuelve pestañas con pila propia en pocas líneas; rutas con parámetros (`/pokemon/:id`) | `Navigator.push` con un `IndexedStack` a mano: sin mapa de rutas y con la pila de cada pestaña gestionada manualmente |

### Raíz de composición

La presentación necesita un `PokemonRepository` pero no puede importar `PokemonRepositoryImpl`, que vive en `data`. Por eso declara `pokemonRepositoryProvider` sin implementación (lanza un error si nadie lo configura) y `main.dart` lo sobrescribe con la implementación real. `main.dart` es el único archivo que importa `data` y `presentation` a la vez. En las pruebas el mismo provider se sobrescribe con un repositorio falso.

### Modelo de errores

Hay dos niveles. `RemoteException` (en `core/network`) habla de HTTP y GraphQL y no sale de la capa `data`. `Failure` (en `core/error`) es lo que entienden el dominio y la interfaz. La función `toFailure` (en `core/error`), que usan los repositorios del catálogo y del detalle, traduce de uno a otro con un `switch` exhaustivo sobre una clase sellada: si se añade un tipo nuevo de excepción y no se trata, el proyecto no compila.

| `RemoteException` | `Failure` |
| --- | --- |
| `NoNetworkException` | `NetworkFailure` |
| `RemoteTimeoutException` | `TimeoutFailure` |
| `RateLimitedException` | `RateLimitFailure` |
| `ServerErrorException` | `ServerFailure` |
| `GraphQLQueryException`, `InvalidDataException` | `InvalidDataFailure` |
| cualquier otro error | `UnexpectedFailure` |

Los fallos no llevan texto: el mensaje que ve el usuario lo decide la presentación.

## Estructura del proyecto

```
assets/
  types/                       iconos de los 18 tipos (SVG) y su licencia
  fonts/                       fuente Outfit y su licencia
lib/
  main.dart                    ProviderScope + runApp
  app/                         MaterialApp.router, indicador de conectividad
    router.dart                mapa de rutas
    app_shell.dart             barra inferior o riel lateral, según el ancho
  core/
    ui/                        tema, espaciado, contraste, tamaños de ventana, entrada animada, Pokébola y estado vacío
    storage/                   almacén clave–valor para preferencias (KeyValueStore)
    database/                  tablas Drift, AppDatabase y su provider único
    sync/                      estado de la sincronización (SyncStatus) y reintentos con backoff
    network/                   cliente GraphQL, puerta única (GraphQLGateway), salud de la API y URL de sprites
    connectivity/              monitor de Internet y estado del servicio (ServiceStatus)
    images/                    caché de imágenes en disco y qué imágenes hay guardadas (ImageStore)
    debug/                     simulador de API caída e inspector de base
    error/                     tipos de error (Failure) y toFailure
  l10n/                        textos de la trivia (ARB) y clase generada
  features/
    catalog/
      domain/                  entidades Pokemon y PokemonDetail, contratos y cálculo de debilidades
      data/
        dto/                   respuestas GraphQL tipadas
        datasources/           fuente remota (GraphQL) y local (Drift)
        mappers/               DTO → tabla → entidad
        catalog_sync_service   sync del catálogo por páginas
        detail_sync_service    sync del detalle bajo demanda
        integrity/             huella SHA-256 de un contenido
        integrity_service      detección y restauración de datos alterados
        pokemon_repository_impl, pokemon_detail_repository_impl
      presentation/
        providers/             estado Riverpod, consulta del catálogo con debounce
        format/                texto para mostrar: nombres, estadísticas, triggers, etapas
        navigation/            ruta del detalle dentro de la pestaña actual
        screens/               catálogo y detalle
        widgets/               tarjeta, cuadrícula y su esqueleto de carga, imagen, chip e icono de tipo, Pokémon Card
          detail/              una sección del detalle por archivo
    favorites/                 repositorio y fuente local de favoritos, pantalla y botón de favorito
    trivia/                    reglas, preguntas y logros (domain), pool y resultados (data), partida y pantalla (presentation)
    settings/                  herramientas de prueba e inspector de base de datos
test/
  accessibility/               táctiles, etiquetas, contraste y texto al 200 % por pantalla
  app/                         pruebas del indicador y de la navegación
  core/                        pruebas del esquema, reintentos, estado del servicio, contraste e inspector
  features/                    pruebas por funcionalidad: catálogo, favoritos y trivia
  l10n/                        pruebas de los textos en los dos idiomas
```

Qué va en `core/` y qué va en `features/`: si algo solo lo usa el catálogo, vive en `features/catalog`; si lo usan dos funcionalidades o la app entera, vive en `core`. `core/` no guarda lógica propia de una funcionalidad.

Se organiza por funcionalidades y no por capas globales para que todo lo del catálogo esté en una sola carpeta. Favoritos, trivia y ajustes son carpetas hermanas que no tocan a las demás. El detalle vive dentro de `features/catalog` porque comparte entidad y fuente de datos con el catálogo. El router vive en `app/` por la misma razón que el indicador: conoce pantallas de varias funcionalidades, y `app/` es la capa que las compone.

## Persistencia local

Base SQLite gestionada con Drift, `schemaVersion` 4. Una sola instancia de `AppDatabase` para toda la app, expuesta por `appDatabaseProvider`: Drift notifica los cambios por instancia, así que con dos instancias lo que escribe una no haría re-emitir los `watch()` de la otra.

### Tablas

**`pokemon`** — catálogo. Dato de PokeAPI, reescribible por la sincronización.

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `id` | INTEGER, PK | Id de PokeAPI |
| `name` | TEXT | Nombre tal como lo da la API; el formato es trabajo de la presentación |
| `generation_id` | INTEGER, nullable | Filtro por generación |
| `base_stat_total` | INTEGER, nullable | Orden por estadísticas, precalculado para poder usar índice |
| `sprite_url` | TEXT, nullable | URL de la imagen |
| `updated_at` | DATETIME | Cuándo se escribió localmente; base de la vigencia de los datos |

Índices: `idx_pokemon_name` (búsqueda), `idx_pokemon_generation` (filtro), `idx_pokemon_bst` (orden).

**`types`** — catálogo de tipos.

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `id` | INTEGER, PK | Id de PokeAPI |
| `name` | TEXT, UNIQUE | Nombre del tipo |

**`pokemon_types`** — tabla intermedia de la relación N:M entre Pokémon y tipos.

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `pokemon_id` | INTEGER, FK → `pokemon.id` | Lado Pokémon |
| `type_id` | INTEGER, FK → `types.id` | Lado tipo |
| `slot` | INTEGER | 1 = tipo primario, 2 = secundario |

PK compuesta `(pokemon_id, type_id)`: un Pokémon no puede tener el mismo tipo dos veces. Índice `idx_pokemon_types_type` sobre `type_id`: la PK compuesta está ordenada primero por `pokemon_id`, sirve para "tipos de un Pokémon" pero no para "Pokémon de un tipo" (prefijo izquierdo).

**`favorites`** — dato del usuario. La sincronización nunca lo toca.

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `pokemon_id` | INTEGER, PK + FK → `pokemon.id` | Un Pokémon es favorito o no lo es |
| `created_at` | DATETIME | Orden de la pantalla de favoritos |

**`sync_metadata`** — una fila por recurso sincronizable.

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `resource_key` | TEXT, PK | `'catalog'` en el avance |
| `status` | TEXT | `idle`, `syncing`, `waitingRetry`, `completed`, `failed` |
| `next_offset` | INTEGER, default 0 | Por dónde reanudar si la sincronización se interrumpe |
| `remote_total` | INTEGER, nullable | Cuántos Pokémon hay en PokeAPI |
| `last_success_at` | DATETIME, nullable | Última sincronización completa |
| `content_hash` | TEXT, nullable | Huella SHA-256 del contenido la última vez que se verificó (desde la v3) |

**`trivia_results`** y **`trivia_answers`** — datos del usuario, como los favoritos (desde la v4). Ningún sync ni restauración los escribe, y no entran en ninguna huella de integridad: no hay versión remota con la que compararlos.

| Tabla | Columna | Tipo | Motivo |
| --- | --- | --- | --- |
| `trivia_results` | `id` | INTEGER, PK autoincremental | La partida solo existe en el teléfono |
| | `score` | INTEGER | Orden del ranking (índice `idx_trivia_score`) |
| | `correct_answers`, `total_questions` | INTEGER | Aciertos y preguntas: de aquí salen los logros |
| | `played_at` | DATETIME | Fecha en el ranking; desempata a igual puntuación |
| `trivia_answers` | `id` | INTEGER, PK autoincremental | |
| | `trivia_result_id` | INTEGER, FK → `trivia_results.id` | A qué partida pertenece |
| | `pokemon_id` | INTEGER, FK → `pokemon.id` | Qué Pokémon salió en la pregunta |
| | `correct` | BOOLEAN | Si se acertó |

### Decisiones

1. **La PK es el id de PokeAPI, no un autoincremental.** Con autoincremental cada sincronización crearía una fila nueva para el mismo Pokémon. Con el id remoto, volver a insertar choca con la fila existente y se convierte en una actualización. La identidad la define la fuente autoritativa.
2. **Los tipos van normalizados, no como texto `"electric,flying"`.** Filtrar por tipo con una columna de texto obliga a leer y partir el texto de cada fila; con la tabla intermedia es un join indexado.
3. **Los favoritos viven en su propia tabla.** Una columna `is_favorite` en `pokemon` podría ser sobrescrita por cada actualización del catálogo. Separados, la sincronización escribe en `pokemon` y nunca en `favorites`.

`PRAGMA foreign_keys = ON` se ejecuta en `beforeOpen`: SQLite no aplica las claves foráneas por defecto y la configuración es por conexión, no se guarda en el archivo. Sin esa instrucción la base acepta favoritos de Pokémon inexistentes.

### Modelo de datos v2: el detalle

La versión 2 añade todo lo que necesita la pantalla de detalle. Casi todo cuelga de la fila `pokemon`; la excepción es `evolution_nodes`, que se relaciona por `evolution_chain_id` porque una cadena evolutiva es de la especie, no de un Pokémon concreto.

Columnas nuevas de `pokemon`, todas opcionales o con valor por defecto (las filas que ya existían no tienen esos datos):

| Columna | Tipo | Motivo |
| --- | --- | --- |
| `species_id` | INTEGER, nullable | Especie a la que pertenece; es el número de Pokédex nacional, también en las formas |
| `is_default` | BOOLEAN, default true | Distingue la forma por defecto de las alternativas (Alola, Galar, mega…) |
| `height_dm`, `weight_hg` | INTEGER, nullable | Altura en decímetros y peso en hectogramos, tal como los da la API |
| `shiny_url` | TEXT, nullable | Imagen shiny |
| `evolution_chain_id` | INTEGER, nullable | Cadena evolutiva de su especie |
| `egg_groups_json`, `games_json` | TEXT, nullable | Listas en JSON |

Tablas nuevas:

| Tabla | Contenido | Clave primaria |
| --- | --- | --- |
| `pokemon_stats` | Las 6 estadísticas base de un Pokémon | `(pokemon_id, stat_name)` |
| `abilities` | Catálogo de habilidades con su efecto resumido | `id` |
| `pokemon_abilities` | Habilidades de un Pokémon, con `slot` y si es oculta | `(pokemon_id, ability_id)` |
| `moves` | Catálogo de movimientos | `id` |
| `pokemon_moves` | Qué movimiento aprende, en qué versión, por qué método y a qué nivel | `(pokemon_id, move_id, version_group, learn_method, level)` |
| `evolution_nodes` | Una fila por especie: de quién evoluciona y cómo | `species_id` |
| `type_efficacy` | Factor de daño por cada par tipo atacante / tipo defensor (18 × 18) | `(attacking_type_id, defending_type_id)` |

Criterio: **se normaliza lo que se consulta; lo que solo se muestra puede ir junto.**

- **Movimientos, habilidades y estadísticas van en tablas.** Los movimientos se filtran por versión y método y se ordenan en SQL; habilidades y movimientos son catálogos que comparten muchos Pokémon.
- **Grupos huevo y juegos van como texto JSON en la fila.** Solo se muestran: nunca se filtran ni se cruzan con otras tablas. Una tabla para cada uno añadiría joins sin ningún beneficio.
- **Las formas son filas de `pokemon` con `is_default = false`.** En PokeAPI una forma es un Pokémon, con sus tipos y movimientos. El catálogo filtra por `is_default` y no las lista; el detalle sí.
- **Evoluciones: una fila por especie.** Las ramas (Eevee) salen solas: varias especies con el mismo padre. Se guarda la primera forma de evolucionar de cada especie, el trigger principal.
- **`type_efficacy` no tiene claves foráneas hacia `types`.** Son reglas del juego, no datos que dependan de qué Pokémon haya en la base, y pueden descargarse antes de que el catálogo haya llenado `types`.
- **La PK de `pokemon_moves` tiene cinco columnas.** Un Pokémon puede aprender el mismo movimiento en varias versiones, por varios métodos e incluso a dos niveles en la misma versión. Solo la combinación completa es única, y es lo que impide duplicados al repetir el sync.
- **Altura y peso en las unidades de la API.** Se convierten a metros y kilos al mostrarlos; guardar el dato tal como llega evita errores de redondeo y permite compararlo con PokeAPI.

Índices nuevos y la consulta que acelera cada uno:

| Índice | Columnas | Consulta |
| --- | --- | --- |
| `idx_pokemon_species` | `species_id` | Formas de una especie |
| `idx_pokemon_moves_lookup` | `pokemon_id, version_group, learn_method` | Movimientos de un Pokémon en una versión y con un método; sigue el mismo orden que el filtro (prefijo izquierdo) |
| `idx_evolution_chain` | `chain_id` | Especies de una cadena evolutiva |

### Índices del catálogo

Qué índice usa cada operación de búsqueda, filtro y orden:

| Operación | Índice | Nota |
| --- | --- | --- |
| Filtro por tipo | `idx_pokemon_types_type` | La subconsulta busca por `type_id`: prefijo izquierdo exacto |
| Filtro por generación | `idx_pokemon_generation` | |
| Orden por nombre | `idx_pokemon_name` | |
| Orden por total de estadísticas | `idx_pokemon_bst` | Por esto la columna se guardó precalculada |
| Búsqueda `LIKE '%texto%'` | Ninguno | Un comodín al inicio impide usar un índice. Con unas 1 025 filas, recorrer la tabla tarda del orden de un milisegundo. Es una decisión consciente |

Salida de `EXPLAIN QUERY PLAN` para cada consulta (la primera línea es la que importa: cómo se accede a `pokemon`):

```
-- filtro por tipo: WHERE pokemon.id IN (SELECT … WHERE types.name = 'fire')
SEARCH pokemon USING INTEGER PRIMARY KEY (rowid=?)
LIST SUBQUERY 1
SEARCH types USING COVERING INDEX sqlite_autoindex_types_1 (name=?)
SEARCH pokemon_types USING INDEX idx_pokemon_types_type (type_id=?)

-- filtro por generación: WHERE pokemon.generation_id = 1
SEARCH pokemon USING INDEX idx_pokemon_generation (generation_id=?)

-- orden por total: ORDER BY pokemon.base_stat_total DESC, pokemon.id
SCAN pokemon USING INDEX idx_pokemon_bst

-- orden por nombre: ORDER BY pokemon.name
SCAN pokemon USING INDEX idx_pokemon_name

-- búsqueda: WHERE pokemon.name LIKE '%char%'
SCAN pokemon
```

En todas, los tipos de cada Pokémon se traen después con `SEARCH pokemon_types USING INDEX sqlite_autoindex_pokemon_types_1 (pokemon_id=?)`, el índice de su clave primaria.

### Migración de la versión 1 a la 2

Quien ya tenía instalada la versión anterior tiene una base en la versión 1 con su catálogo y sus favoritos. Drift compara el `schemaVersion` del código con el guardado en el archivo y, si es mayor, ejecuta `onUpgrade` antes de cualquier consulta. La migración solo añade:

1. Las ocho columnas nuevas de `pokemon` (`ALTER TABLE … ADD COLUMN`).
2. Las siete tablas nuevas.
3. Los tres índices nuevos.
4. `UPDATE pokemon SET species_id = id`: en la v1 todas las filas son formas por defecto, y en ellas el id coincide con el de su especie. Deja los datos viejos coherentes con el modelo nuevo sin pedir nada a la red.

`favorites` no aparece en ninguna instrucción, así que los favoritos sobreviven. El bloque está bajo `if (from < 2)`: la próxima versión añadirá un `if (from < 3)` debajo y quien venga de la 1 pasará por los dos en orden. En una instalación nueva no hay migración: `onCreate` crea directamente el esquema actual.

Comprobado actualizando la app sobre una base v1 con el catálogo completo y un favorito creado a mano: `PRAGMA user_version` pasa a 2, siguen los 1 025 Pokémon y el favorito, ninguna fila queda con `species_id` nulo y existen las tablas e índices nuevos.

### Migración de la versión 2 a la 3

La versión 3 añade una sola columna, `sync_metadata.content_hash`, que guarda la huella del contenido de cada recurso (ver [Detección de alteraciones](#detección-de-alteraciones)). Va en su propio bloque `if (from < 3)`, debajo del de la versión 2: quien venga de la 1 pasa por los dos en orden; quien venga de la 2, solo por este.

La columna es nullable y nace vacía. Los recursos descargados antes no tienen huella con la que compararse, así que la primera comprobación de integridad los vuelve a pedir una vez y la guarda.

Comprobado actualizando la app sobre una base v2 con el catálogo completo, once detalles y dos favoritos: `PRAGMA user_version` pasa a 3, siguen los datos y los favoritos, y tras la primera comprobación todos los recursos tienen su huella.

### Migración de la versión 3 a la 4

La versión 4 crea las dos tablas de la trivia y el índice `idx_trivia_score`, en su bloque `if (from < 4)`. No toca ninguna tabla existente.

**Por qué aquí la clave sí es autoincremental.** En el catálogo la clave es el id de PokeAPI porque PokeAPI es la autoridad y el sync debe reconocer la misma fila. Una partida no existe en ningún servidor: su identidad la crea el teléfono al guardarla. La regla es la misma en los dos casos: la clave la decide el dueño del dato.

`idx_trivia_score` sirve al ranking («las 10 mejores»), que ordena por puntuación sin recorrer toda la tabla.

Comprobado actualizando la app sobre una base v3 con el catálogo completo y dos favoritos: `PRAGMA user_version` pasa a 4, existen las dos tablas y el índice, y los favoritos siguen.

### Imágenes

Las imágenes no se guardan en la base: `sprite_url` guarda la URL y el archivo se cachea en disco. Todas pasan por el widget `PokemonImage`.

| Pregunta | Respuesta |
| --- | --- |
| Qué se guarda | El artwork oficial, el sprite y la versión shiny de los Pokémon que se han visto en pantalla. No se descarga nada por adelantado |
| Dónde | En el directorio de caché de la app, con un `CacheManager` propio (`pokemonImageCache`, clave `pokemon_images`) |
| Límite en disco | 3 000 archivos. Hay unos 1 025 artworks y, con shiny y formas, unas 2 500 imágenes posibles: en uso normal no se borra nada, pero la caché no puede crecer sin control |
| Limpieza | Al superar el límite se borran las que hace más tiempo no se usan. Las de los favoritos y las que el usuario mira a menudo son las últimas en irse |
| Vigencia | 365 días. El artwork de un Pokémon no cambia; volver a descargarlo antes gastaría datos sin motivo |
| Límite en memoria | 60 MB para las imágenes ya decodificadas (`imageCache.maximumSizeBytes`) |

Se decodifican al tamaño del contenedor (`memCacheWidth`), no a los 475 px originales: unas ocho veces menos memoria por imagen. Con eso caben cientos en los 60 MB, y el tope evita que un desplazamiento muy largo agote la memoria.

Si falta la URL, la descarga falla o la imagen nunca se vio y no hay red, se muestra un icono de respaldo.


### Pruebas del esquema

`test/core/database/app_database_test.dart` corre contra una base en memoria y comprueba:

- Insertar el mismo id dos veces deja una sola fila (sin duplicados).
- Un favorito de un Pokémon inexistente es rechazado (integridad referencial).
- `watch()` vuelve a emitir cuando la tabla cambia (reactividad).

## Estrategia Offline-First

La interfaz lee solo de la base local; la red solo escribe en ella.

El contrato `PokemonRepository` lo garantiza por su forma:

- `watchCatalog()` y `watchSyncInfo()` devuelven `Stream` y salen de Drift. Cuando el sync guarda una página, el stream emite y la pantalla se actualiza sola.
- `refresh()` es el único método que toca la red y devuelve `Future<void>`. No hay camino por el que un dato remoto llegue a un widget sin pasar por SQLite.

Además, `presentation` no importa `data`, Drift ni GraphQL.

Al arrancar, `runApp` no espera nada. Después del primer frame se limpia un posible sync interrumpido y se lanza el sync sin bloquear la interfaz.

La pantalla del catálogo tiene cuatro estados, modelados como clase sellada (`CatalogViewState`):

| Estado | Cuándo |
| --- | --- |
| `CatalogLoading` | Aún no hay lectura local, o base vacía con sync sin iniciar o en curso |
| `CatalogData` | Hay Pokémon en la base, con indicador de si se está sincronizando |
| `CatalogEmpty` | Base vacía y sync completado |
| `CatalogError` | Base vacía y sync fallido |

Regla: con datos locales nunca se muestra la pantalla de error. Si hay Pokémon guardados y falla la red, se siguen mostrando; el fallo no los invalida.

## Uso de GraphQL y estrategia de paginación

Endpoint: `https://graphql.pokeapi.co/v1beta2`, solo acepta `POST`. El servidor permite 100 peticiones por hora por IP.

Con REST el catálogo completo costaría unas 2 000 peticiones: una para la lista y dos por cada Pokémon (tipos y estadísticas, generación). Es el problema N+1. Con GraphQL una sola petición trae 200 Pokémon con sus tipos, generación y estadísticas anidados, y solo los campos que la app usa. El catálogo entero son 6 peticiones.

### Query

```graphql
query CatalogPage($limit: Int!, $offset: Int!) {
  pokemon(
    limit: $limit
    offset: $offset
    order_by: {id: asc}
    where: {is_default: {_eq: true}}
  ) {
    id
    name
    pokemonspecy { generation_id }
    pokemontypes(order_by: {slot: asc}) { slot type { id name } }
    pokemonstats { base_stat }
  }
  pokemon_aggregate(where: {is_default: {_eq: true}}) {
    aggregate { count }
  }
}
```

- `order_by: {id: asc}`: sin orden explícito, `offset` podría saltarse o repetir Pokémon entre páginas.
- `is_default`: la tabla incluye formas alternativas con ids desde 10001. El catálogo lista solo la forma por defecto de cada especie, cuyo id es el número de Pokédex nacional.
- `pokemon_aggregate`: total remoto, para saber cuándo terminar.
- No se pide la imagen: la URL del artwork oficial se construye con el id y se descarga de GitHub, sin gastar el límite de GraphQL.

### Paginación

Offset/limit ordenando por id, con páginas de 200. Es lo que ofrece Hasura. Con páginas de 20 un sync completo gastaría 52 peticiones de las 100 de la hora; con 200 gasta 6.

Alternativa descartada: paginación por clave (`where: {id: {_gt: $ultimoId}}`). Es más robusta si se insertan filas en medio, pero con un catálogo casi estático de unas 1 025 filas esa ventaja no se nota, y el offset encaja con `next_offset` de `sync_metadata`.

### DTOs

La respuesta se convierte en `CatalogPageDto`, que vive en la capa `data` y no llega a la presentación. Valida la forma (tipos de cada campo) y el contenido (id positivo, nombre no vacío, uno o dos tipos). Si un Pokémon de la página es inválido, toda la página se rechaza: no se guarda nada parcial.

### Timeout

20 segundos por petición. El servidor es una máquina mínima, la página trae 200 Pokémon con relaciones y el teléfono puede estar en datos móviles: es tiempo suficiente para no cortar respuestas lentas pero válidas, sin dejar al usuario esperando indefinidamente. El timeout deja de esperar la respuesta, no cancela la petición HTTP.

### Errores

| Situación | Excepción | Reacción |
| --- | --- | --- |
| No hay red o el host no responde | `NoNetworkException` | Esperar a que vuelva la conectividad |
| La respuesta no llegó a tiempo | `RemoteTimeoutException` | Reintentar con backoff |
| HTTP 429 | `RateLimitedException` | Esperar lo que diga `Retry-After` |
| HTTP 5xx u otro error de transporte | `ServerErrorException` | Servicio no disponible; reintentar con backoff |
| HTTP 200 con `errors` en el cuerpo | `GraphQLQueryException` | No reintentar: la consulta fallará igual |
| Datos con forma o contenido inválido | `InvalidDataException` | No guardar nada ni reintentar en bucle |

Una respuesta con `data` y `errors` a la vez se trata como error: no dice qué parte faltó, así que no es confiable para guardar.

### Detalle de un Pokémon

El detalle completo se pide en **una sola petición** por Pokémon (`PokemonDetail`, en `detail_queries.dart`), filtrando por id:

```graphql
query PokemonDetail($id: Int!) {
  pokemon(where: {id: {_eq: $id}}) {
    id name height weight is_default
    pokemonsprites { sprites }
    pokemontypes(order_by: {slot: asc}) { slot type { id name } }
    pokemonstats { base_stat stat { name } }
    pokemonabilities(order_by: {slot: asc}) {
      slot is_hidden
      ability { id name abilityeffecttexts(where: {language_id: {_eq: 9}}) { short_effect } }
    }
    pokemonmoves { level move { id name } movelearnmethod { name } versiongroup { id name } }
    pokemongameindices { version { name } }
    pokemonspecy {
      id generation_id evolution_chain_id
      pokemonegggroups { egggroup { name } }
      pokemons(order_by: {id: asc}) { id name is_default }
      evolutionchain {
        pokemonspecies(order_by: {id: asc}) {
          id name evolves_from_species_id
          pokemonevolutions { evolutiontrigger { name } min_level min_happiness time_of_day item { name } }
        }
      }
    }
  }
}
```

- **Una petición y no una por sección.** Pedir estadísticas, habilidades, movimientos y evoluciones por separado multiplicaría el gasto del límite y obligaría a guardar partes que podrían quedar desincronizadas entre sí. Una sola respuesta se guarda en una sola transacción.
- **`where` y no `pokemon_by_pk`.** Es la misma forma que usa el catálogo y devuelve una lista: si el id no existe llega vacía, y el DTO lo trata como dato inválido.
- **`language_id: 9`** es el inglés; el efecto de las habilidades en español falta en muchas.
- **Imagen.** El DTO elige el artwork oficial y, si falta, el sprite normal, así la base ya guarda la mejor imagen disponible.
- **Validación.** Exactamente 6 estadísticas y 1 o 2 tipos. Si algo no cumple, no se guarda nada.

La tabla de eficacia de tipos va en otra query (`TypeEfficacy`, 324 filas) porque no depende del Pokémon: es la misma para todos.

La respuesta de un Pokémon con muchos movimientos pesa cientos de KB (Pikachu: unos 200 KB y 1 189 movimientos). Se convierte en objetos con `Isolate.run`, fuera del hilo de la interfaz, para no congelar una animación.

Toda petición sale por `runQuery` (`core/network`), que pone el log, el timeout y la traducción de errores en un único sitio.

### Caché del cliente

El cliente usa `FetchPolicy.noCache`. La única fuente de lectura es Drift; si el cliente GraphQL también cacheara habría dos copias de los datos y dos fuentes de verdad.

## Estrategia de sincronización

- **Dirección:** unidireccional, de PokeAPI a la base local.
- **Carga inicial:** el listado completo del catálogo en segundo plano, por páginas de 200.
- **Detalle bajo demanda:** el detalle de un Pokémon se pide la primera vez que se abre, se guarda y desde entonces está disponible sin conexión. Descargarlo con el catálogo serían cientos de miles de filas (solo los movimientos de Pikachu son más de mil) y cientos de peticiones contra un límite de 100 por hora. La pantalla de detalle también lee solo de la base.
- **Eficacia de tipos:** se descarga una sola vez, la primera vez que hace falta. Las reglas del juego no cambian.
- **Recursos:** cada cosa sincronizable tiene su fila en `sync_metadata`: `catalog`, `pokemon:<id>` para cada detalle y `type_efficacy`.
- **Vigencia:** 24 horas por recurso, desde su último sync completo. El catálogo de PokeAPI casi no cambia y el límite es de 100 peticiones por hora, así que volver a descargarlo en cada arranque gasta cuota sin traer datos nuevos. Un sync fallido o incompleto no cuenta como vigente.
- **Disparadores:** al arrancar, al recuperar la conexión, y de forma manual con «Reintentar» o deslizando la lista hacia abajo. Solo los manuales fuerzan el sync ignorando la vigencia.
- **Identificación y duplicados:** la PK es el id de PokeAPI y las escrituras son upsert (`ON CONFLICT DO UPDATE`), nunca `INSERT OR REPLACE`, que borra la fila y dispararía las claves foráneas de los favoritos. Los vínculos de tipos se borran y reinsertan por Pokémon. El sync es idempotente: repetirlo deja el mismo resultado.
- **Reintentos:** un timeout, un error del servidor o el límite de peticiones se reintentan con backoff exponencial; el resto no. Ver [Reintentos](#reintentos).
- **Interrupciones:** cada página se guarda junto con su progreso (`next_offset`) en un solo batch, que es una transacción: o están los dos en disco o ninguno. Si el sync se corta, el siguiente continúa desde `next_offset`. Si la app muere mientras sincroniza, lo que quedó en `syncing` o `waitingRetry` se marca como `failed` al arrancar, sea el catálogo o un detalle.
- **Integridad:** cada recurso guarda una huella de su contenido; si la base se altera, se detecta y se restaura desde PokeAPI. Ver [Detección de alteraciones](#detección-de-alteraciones).
- **Concurrencia:** single-flight por recurso. Si ya hay un sync en curso, una segunda llamada recibe el mismo `Future` y no lanza otro. En el detalle hay un `Future` por clave: Pikachu y Charizard pueden descargarse a la vez, pero nunca dos veces Pikachu.
- **Atomicidad del detalle:** todo el detalle y su fila `pokemon:<id>` de `sync_metadata` se guardan en un solo batch. Las tablas propias del Pokémon (tipos, estadísticas, habilidades, movimientos) se borran y reinsertan; los catálogos compartidos (`abilities`, `moves`, `types`) solo se actualizan con upsert. Si la descarga falla, el detalle anterior se conserva.
- **El catálogo no pisa el detalle:** el upsert del catálogo solo escribe sus columnas, así que volver a sincronizarlo no borra altura, peso ni lo demás de un detalle ya descargado.
- **Datos del usuario:** el sync no escribe en `favorites`. Lo comprueba una prueba.

```mermaid
flowchart TD
    A[sync] --> B{¿Hay un sync en curso?}
    B -- sí --> C[Devolver el mismo Future]
    B -- no --> D{¿Último sync completo hace menos de 24 h?}
    D -- sí --> E[No pedir nada]
    D -- no --> F[status = syncing]
    F --> G[Pedir página en next_offset]
    G --> H{¿Respuesta válida?}
    H -- fallo pasajero, quedan intentos --> R[status = waitingRetry, esperar 2 s, 4 s, 8 s]
    R --> G
    H -- otro fallo o cuarto intento --> I[status = failed, next_offset intacto]
    H -- sí --> J[Transacción: tipos, Pokémon, vínculos y next_offset]
    J --> K{¿Quedan páginas?}
    K -- sí --> G
    K -- no --> L[status = completed, next_offset = 0, huella nueva]
```

Estados en `sync_metadata`:

| Estado | Significado |
| --- | --- |
| sin fila | Nunca se ha sincronizado |
| `syncing` | Hay un sync en curso |
| `waitingRetry` | Una petición falló y se espera para reintentarla |
| `completed` | El último sync recorrió todas las páginas |
| `failed` | El último sync se cortó; `next_offset` dice dónde seguir |

Las propiedades están cubiertas en `test/features/catalog/data/catalog_sync_service_test.dart`: sync completo, sin duplicados tras tres syncs, reanudación tras un fallo, llamadas simultáneas, favoritos intactos, vigencia limpieza de lo que quedó a medias (catálogo o detalle), reintento de una sola página y abandono tras el cuarto fallo.

Las del detalle están en `test/features/catalog/data/pokemon_detail_repository_test.dart`: sin duplicados tras dos syncs forzados, lectura desde la base, una sola petición con dos aperturas simultáneas, vigencia, conservación ante un fallo, formas fuera del catálogo, favoritos intactos y movimientos filtrados en SQL.

### Reintentos

Cuando una petición falla, repetirla solo tiene sentido si el fallo es pasajero.

| Fallo | ¿Se reintenta? | Por qué |
| --- | --- | --- |
| Timeout | Sí | El servidor puede estar lento un momento |
| Error del servidor (5xx) | Sí | Caídas y reinicios suelen durar poco |
| Límite de peticiones (429) | Sí | Pasa solo; si el servidor manda `Retry-After`, se espera eso |
| Sin red | No | Se espera a la reconexión, que ya lanza un sync |
| Error GraphQL o datos inválidos | No | La misma consulta fallaría igual |

La política (`RetryPolicy`, en `core/sync/retry.dart`):

- **4 intentos como máximo**, contando el primero. Tras el cuarto fallo el error sube y el recurso queda en `failed` con su `next_offset`. No hay reintentos infinitos que gasten el límite de 100 peticiones por hora.
- **Espera exponencial:** 2 s, 4 s y 8 s. Cada espera duplica la anterior para darle aire a un servidor saturado.
- **±20 % de azar** en cada espera, para que muchos clientes que fallaron a la vez no reintenten todos en el mismo instante.
- **Tope de 60 s** por espera.

Se reintenta cada petición, no el sync entero: si la cuarta página falla una vez, las tres primeras no se vuelven a pedir. Mientras espera, el recurso está en `waitingRetry`; al guardar la página vuelve a `syncing`. Cada reintento deja una línea en la consola:

```
[sync] intento 1 falló (ServerErrorException); reintento en 2340 ms
```

Cuando la API pasa a no disponible, la app la vuelve a comprobar sola con la misma política. Si responde, reanuda el sync; si tras el cuarto intento sigue caída, deja de insistir hasta la siguiente oportunidad: «Reintentar», la reconexión o la comprobación periódica de integridad. Solo hay una recuperación en marcha a la vez.

### Detección de alteraciones

Los datos del catálogo son una copia de PokeAPI. Si alguien cambia esa copia en la base, la app lo nota y la restaura; en caso de conflicto prevalece siempre el dato remoto.

Cada vez que se guarda algo verificado (un sync completo del catálogo, la descarga de un detalle) se lee de vuelta desde la base, se calcula su huella SHA-256 y se guarda en `sync_metadata.content_hash`. Comprobar es repetir el cálculo y comparar.

```mermaid
flowchart TD
    A[Al arrancar] --> E
    B[Al reconectar] --> E
    C[Al abrir un detalle] --> E
    D[Cada 2 min con el servicio en línea] --> E
    E[Recalcular la huella con lo que hay en la base] --> F{¿Igual a la guardada?}
    F -- sí --> G[Nada que hacer: cero peticiones]
    F -- no --> H[Sync forzado del recurso]
    H --> I[Upsert de lo que dice PokeAPI + huella nueva]
    I --> J[watch emite: la pantalla se corrige sola]
```

- **Qué entra en la huella:** del catálogo, el id, nombre, generación, total de estadísticas y tipos de cada Pokémon. Del detalle, además, altura, peso, estadísticas, habilidades, evoluciones y movimientos.
- **Qué no entra:** los favoritos. No tienen equivalente en PokeAPI: alterarlos no dispara nada y restaurar no los toca, porque es un upsert del catálogo y no un borrado.
- **Por qué se calcula desde la base y no desde la respuesta:** la base no tiene la misma forma que la respuesta (elimina movimientos repetidos, no garantiza el mismo orden). Comparar una con otra daría alteraciones falsas.
- **Orden:** primero los detalles descargados, después el catálogo. Restaurar un detalle reescribe la fila de ese Pokémon, y con eso el catálogo suele volver a coincidir sin resincronizarlo entero. Un Pokémon sin detalle descargado se restaura resincronizando el catálogo.
- **Coste:** comprobar es local. Solo restaurar gasta peticiones: una por detalle alterado, o las páginas del catálogo.
- **Si no se puede restaurar** (sin red, API caída), los datos quedan como estaban, el recurso pasa a `failed` conservando su huella y la siguiente comprobación lo vuelve a intentar.
- **Cambios en origen:** si PokeAPI cambia un dato de verdad, no lo detecta la huella sino la vigencia de 24 horas o un sync manual.

Las cuatro ocasiones en que se comprueba:

| Cuándo | Dónde |
| --- | --- |
| Al iniciar | `_startSync()` de `app.dart`, después del sync |
| Al recuperar la conexión | El `ref.listen` de `networkStatusProvider` |
| Al abrir un detalle | `refreshDetail` del repositorio del detalle |
| Periódicamente | Un `Timer.periodic` de 2 minutos, solo si el servicio está en línea |

Cubierto en `test/features/catalog/data/integrity_service_test.dart`: se guarda la huella en cada escritura, sin alteraciones no se pide nada, se detecta un nombre, un tipo borrado y una estadística cambiada, se restaura con el dato remoto, los favoritos no cuentan ni se tocan, y una restauración fallida se reintenta.

### Decisiones del detalle

- **Debilidades y resistencias se calculan, no se descargan.** Para cada tipo atacante se multiplican los factores contra cada tipo del Pokémon. Charizard (fuego / volador) contra roca: ×2 por fuego y ×2 por volador, ×4. Contra tierra: ×2 por fuego y ×0 por volador, ×0. Es una función pura del dominio (`defensiveMultipliers`), sin Flutter ni base de datos.
- **Se calculan al leer, no al guardar.** La base guarda los hechos (tipos del Pokémon y tabla de eficacia). Si la regla cambiara no habría que reescribir ningún dato.
- **Porcentaje de las estadísticas respecto a 255**, el máximo de una estadística base en los juegos.
- **El número que se muestra es el de la especie.** En una forma alternativa (Raichu de Alola tiene id 10100) el número de Pokédex nacional sigue siendo 26.
- **Los movimientos se leen aparte.** Son cientos o miles de filas y la pantalla solo muestra los de una versión y un método: se filtran y ordenan en SQL con `idx_pokemon_moves_lookup`, no en Dart.

La decisión de usar la base local como única fuente de verdad está en [ADR-001](docs/adr/001-base-local-fuente-de-verdad.md).

La detección de alteraciones por huella está en [ADR-002](docs/adr/002-deteccion-de-alteraciones.md).

| Paquete | Rol | Por qué este | Alternativa descartada |
| --- | --- | --- | --- |
| `crypto` | SHA-256 para las huellas de contenido | Paquete oficial de Dart; una línea | Un hash propio (suma o `hashCode`): colisiones fáciles y `hashCode` no es estable entre ejecuciones |
| `flutter_localizations` + `intl` | Textos de la trivia en español e inglés, con datos tipados y plurales | Herramienta oficial de Flutter (`gen-l10n`): los textos van en archivos ARB y un texto que falta no compila | Un mapa de cadenas por idioma hecho a mano: sin plurales y con errores que solo se ven al ejecutar |
| `flutter_cache_manager` | Caché de imágenes en disco con límite y vigencia propios | Ya venía con `cached_network_image`; declararlo hace explícito que el código lo configura | Guardar los archivos a mano en el directorio de soporte: mucho código para el mismo resultado |

## Gestión de conectividad

"Estar conectado" son tres preguntas distintas: si hay una red activa, si hay salida a Internet y si la API responde. El indicador contesta las tres y **nunca dice «En línea» sin una respuesta real de PokeAPI**. Un Wi-Fi sin Internet es «Sin conexión»; Internet con la API caída es «Servicio no disponible».

### Los cuatro estados

| Estado | Cuándo | Icono | Segunda línea |
| --- | --- | --- | --- |
| Sin conexión | No hay salida a Internet | Nube tachada | Datos locales · última sync |
| Servicio no disponible | Hay Internet, pero una petición real a la API falló | Advertencia | Red activa, API sin respuesta · reintentando o datos locales |
| Sincronizando… | En línea y con un sync en curso | Sincronización, con barra de progreso | En línea · puedes seguir navegando |
| En línea | La API respondió bien y no hay sync en curso | Nube con marca | Última sync |

Hay un quinto texto transitorio, «Comprobando conexión…», mientras todavía no hay respuesta: al arrancar o justo al recuperar la red.

```mermaid
flowchart TD
    A{¿Salida a Internet?} -- no --> B[Sin conexión]
    A -- sí --> C{¿Qué dijo la API?}
    C -- aún nada --> D[Comprobando]
    C -- falló --> E[Servicio no disponible]
    C -- respondió bien --> F{¿Sync en curso?}
    F -- sí --> G[Sincronizando]
    F -- no --> H[En línea]
```

Las preguntas se hacen en orden y la primera respuesta negativa decide. Sin Internet la salud de la API ni se mira, así que no existe la combinación «sin conexión y API accesible». Es una función pura, `combineStatus`, probada caso por caso.

| Sin conexión | Servicio no disponible | Sincronizando | En línea |
| --- | --- | --- | --- |
| <img src="docs/capturas/indicador-sin-conexion.png" width="200"> | <img src="docs/capturas/indicador-servicio-no-disponible.png" width="200"> | <img src="docs/capturas/indicador-sincronizando.png" width="200"> | <img src="docs/capturas/indicador-en-linea.png" width="200"> |

### De dónde sale «qué dijo la API»

De las peticiones reales. Todas salen por una sola puerta, `GraphQLGateway`, y cada una informa si salió bien o mal (`ApiHealthController`). Un timeout, un 5xx, un 429, un error GraphQL o una respuesta sin datos marcan la API como no disponible; un fallo por falta de red no dice nada de la API y lo resuelve el monitor de Internet.

No hay un temporizador preguntando a PokeAPI: el límite es de 100 peticiones por hora. Solo hay comprobaciones explícitas, con la consulta más barata posible (`query Health { __typename }`, que no lee ninguna tabla), en tres momentos:

- al arrancar, cuando el monitor confirma la salida a Internet;
- al recuperar la conexión;
- mientras la API está caída, con backoff y un máximo de cuatro intentos.

Sin esa comprobación, con el catálogo vigente no habría ninguna petición y el indicador se quedaría en «Comprobando».


### Dos fuentes

- `connectivity_plus` avisa al instante cuando cambia la interfaz de red (modo avión, cambio de Wi-Fi). Si no hay ninguna interfaz, es "Sin conexión" sin más comprobaciones. Si la hay, solo sabe que existe, no que tenga Internet.
- `internet_connection_checker_plus` hace peticiones reales para confirmar la salida y repite la comprobación cada 10 segundos. Detecta el caso en que el Wi-Fi sigue conectado pero el router perdió Internet.

La salida se comprueba contra Cloudflare (`one.one.one.one`) e `icanhazip.com`, no contra PokeAPI. Dos motivos: el límite de 100 peticiones por hora, que un monitor periódico agotaría en minutos, y que "hay Internet" y "la API responde" son preguntas separadas.

### Dos dimensiones

El servicio y la sincronización son independientes y el modelo los guarda en campos separados (`ConnectivityBannerState`): `service` (comprobando, en línea, sin conexión, no disponible) y `syncStatus`, más `lastSuccessAt` para la vigencia de los datos. Que haya red no significa que los datos estén actualizados; por eso la segunda línea del indicador dice de cuándo son. La barra de progreso aparece mientras haya un sync en curso o esperando un reintento, en cualquier estado.


### Histéresis

```mermaid
stateDiagram-v2
    [*] --> Comprobando
    Comprobando --> EnLinea: hay salida
    Comprobando --> SinConexion: sin salida
    EnLinea --> SinConexion: 2 s seguidos sin salida
    SinConexion --> EnLinea: vuelve la salida (lanza sync)
```

Bajar a "Sin conexión" exige 2 segundos seguidos sin salida; volver a "En línea" es inmediato. Una red móvil puede perder la salida un instante y sin esa espera el indicador parpadearía. Dos segundos absorben esos cortes y siguen siendo poco para que el modo avión se note casi al momento. Una prueba verifica el umbral: a 1,9 s sigue en línea, a 2,1 s ya no.

### Indicador global

El indicador se coloca en el `builder` de `MaterialApp.router`, que envuelve al `Router` entero, con el shell y todas las pestañas dentro: toda pantalla, presente o futura, lo lleva, ninguna tiene que incluirlo y ninguna puede olvidarlo. Se dibuja al pie, como la barra de estado de un programa de escritorio: una línea fina bajo la navegación, que no le quita sitio a la cabecera ni empuja el contenido. Si el texto no cabe (estado largo o letra ampliada), el detalle baja a una segunda línea. Al pasar de una pantalla a cinco no cambió ni una línea del indicador. Cada estado tiene icono y texto, no solo color, y una etiqueta de accesibilidad completa con `liveRegion` para que el lector de pantalla anuncie los cambios. La sincronización se muestra con una barra de 2 px dentro del indicador, sin bloquear nada.

### Reconexión automática

Al pasar de «Sin conexión» a tener salida se hacen tres cosas, sin tocar la app: se comprueba la API, se lanza un sync sin forzar y, al terminar, se verifica la integridad. Si el último sync falló o quedó a medias, se reanuda desde su offset; si el catálogo está vigente, no pide nada. En pantalla: «Comprobando» → «Sincronizando…» → «En línea».


## Herramientas de evaluación

Están en la pestaña **Ajustes** y sirven para demostrar el comportamiento ante fallos y verificar la base durante la evaluación. En un producto real irían detrás de una opción de desarrollador o solo en builds de depuración; aquí quedan a la vista porque la demostración las necesita, también en un build de release.

### Simular la API caída

1. Con red activa, abrir **Ajustes** y activar **Simular API caída**.
2. El indicador pasa a «Servicio no disponible» en el momento.
3. En el catálogo, deslizar hacia abajo para sincronizar. La consola muestra la caída y los reintentos con esperas crecientes, y la lista no cambia:

```
[simulador] CatalogPage: API caída simulada (503)
[sync] intento 1 falló (ServerErrorException); reintento en 2187 ms
[sync] intento 2 falló (ServerErrorException); reintento en 4344 ms
[sync] intento 3 falló (ServerErrorException); reintento en 7405 ms
[sync] falló en offset=0: ServerErrorException: error del servidor
```

4. Desactivar el interruptor: se comprueba la API de inmediato y el indicador vuelve a «En línea».

Cómo funciona: con el interruptor activo, `GraphQLGateway` responde un error 503 sin salir a la red. No se corta la red ni se apunta a un servidor inexistente, porque eso sería un error de conexión y el indicador diría «Sin conexión». Un 503 es lo que devolvería una API caída de verdad, así que recorre el mismo camino que un fallo real: salud de la API, reintentos con backoff y datos locales intactos. Y como está en la única puerta de salida, cualquier consulta, presente o futura, ve la caída. El interruptor no se guarda: al reiniciar la app vuelve a estar apagado.

### Comprobar integridad ahora

Lanza en el momento la misma comprobación que la app hace sola y dice cuántos recursos tuvo que restaurar.

### Inspector de base de datos

**Ajustes → Inspector de base de datos.** Tiene dos partes:

- **Filas por tabla**, con un botón «Actualizar». Sirve para comprobar que varios syncs seguidos no crean duplicados.
- **Consola SQL.** `SELECT`, `PRAGMA` y `EXPLAIN` muestran sus primeras 100 filas en una tabla; cualquier otra instrucción se ejecuta y avisa a Drift de que las tablas cambiaron. Un error de SQL se muestra como texto.

El inspector vive dentro de la app y no en una herramienta externa por ese aviso: si un dato se cambia desde fuera, Drift no se entera, los `watch()` no emiten y la pantalla seguiría mostrando el valor anterior. Desde dentro, el cambio se ve en pantalla y la restauración también.

Para ver la restauración de un dato alterado:

1. Abrir el detalle de Pikachu y marcarlo como favorito.
2. En el inspector: `UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25`.
3. En el catálogo aparece «Pikachu Hackeado».
4. Abrir su detalle. En la consola: `[integridad] pokemon:25 alterado localmente → restaurando desde PokeAPI`. El nombre vuelve a «Pikachu» solo.
5. En favoritos, Pikachu sigue ahí.

Con un Pokémon cuyo detalle no se ha abierto, **Comprobar integridad ahora** resincroniza el catálogo y lo restaura.

| Ajustes con el simulador | Inspector: conteos | Inspector: consulta | Dato alterado | Dato restaurado |
| --- | --- | --- | --- | --- |
| <img src="docs/capturas/ajustes-simulador.png" width="170"> | <img src="docs/capturas/inspector-conteos.png" width="170"> | <img src="docs/capturas/inspector-consulta.png" width="170"> | <img src="docs/capturas/dato-alterado.png" width="170"> | <img src="docs/capturas/dato-restaurado.png" width="170"> |

## Funcionalidades implementadas

### Detalle del Pokémon

| Cabecera | Estadísticas y habilidades | Evoluciones con ramas |
| --- | --- | --- |
| <img src="docs/capturas/detalle-cabecera.png" width="220"> | <img src="docs/capturas/detalle-estadisticas.png" width="220"> | <img src="docs/capturas/detalle-evoluciones.png" width="220"> |

| Debilidades y resistencias | Movimientos | Pokémon Card |
| --- | --- | --- |
| <img src="docs/capturas/detalle-debilidades.png" width="220"> | <img src="docs/capturas/detalle-movimientos.png" width="220"> | <img src="docs/capturas/detalle-pokemon-card.png" width="220"> |

| Sección de la pantalla | Requisito |
| --- | --- |
| Cabecera: artwork (con sprite de respaldo), número nacional, uno o dos tipos | RF-DET-01 |
| Estadísticas en barras, con valor, porcentaje y total | RF-DET-02 |
| Habilidades con indicador «Oculta» y efecto de 150 caracteres como máximo | RF-DET-03 |
| Evoluciones con ramas y su trigger, o «No evoluciona» | RF-DET-04 |
| Movimientos por versión y método, ordenables, en lista virtualizada | RF-DET-05 |
| Debilidades, resistencias e inmunidades (×4 a ×0) | RF-DET-06 |
| Peso, altura y grupos huevo | RF-DET-07 |
| Selector de formas que cambia imagen, tipos y movimientos | RF-DET-08 |
| Botón shiny cuando existe la imagen | RF-DET-09 |
| Favorito animado, compartir y juegos en los que aparece | RF-DET-10, RF-COM-03 |
| Pokémon Card compartida como imagen | RF-COM-01 |
| Animación Hero de la imagen entre catálogo y detalle | RF-COM-02 |

**Cómo está armada.** La pantalla es un `CustomScrollView`. Las secciones fijas van en `SliverToBoxAdapter` y los movimientos en un `SliverList.builder`, que construye solo las filas visibles: todo se desplaza como una sola página y una lista de cientos de movimientos no se construye entera. Además la consulta ya filtra por versión y método en SQL, así que solo llega lo que se va a ver.

**Cada sección recibe datos, no los busca.** Solo la pantalla observa el provider del detalle; cada sección (`StatsSection`, `AbilitiesSection`, `EvolutionSection`, `MatchupsSection`, `MetadataSection`) recibe por constructor lo que dibuja. Se prueban pasándoles una entidad, sin red ni base.

**Estado de la app y estado efímero.**

| Estado | Ejemplo | Dónde vive |
| --- | --- | --- |
| De la app: viene de la base o lo comparten varias pantallas | El detalle, los movimientos, si es favorito | Providers |
| Efímero: solo le importa a un widget y puede perderse al salir | Si se ve el shiny, qué versión y qué método están elegidos | El `State` del widget |

El filtro de movimientos elegido es efímero; su resultado es un provider que observa la base. El parámetro de ese provider es un record, que tiene igualdad por valor: la misma consulta es siempre el mismo provider.

**Tres estados, como el catálogo.** Sin datos y sin error: la imagen y un indicador de carga. Sin datos y con error: mensaje con «Reintentar». Con datos: la pantalla completa, aunque el último intento haya fallado. Con datos locales nunca se muestra la pantalla de error. Al final de la pantalla se indica que los datos están guardados en el teléfono y de cuándo son.

**Formas.** Una forma es otro Pokémon, con su id, tipos y movimientos. El selector no cambia datos dentro de la pantalla: reemplaza la ruta por la del id de la forma (`context.replace`, para que Atrás vuelva al catálogo y no a la forma anterior). La ruta del detalle lleva una `ValueKey` con el id: sin ella, al reemplazar la ruta Flutter reutilizaría el mismo `State`, `initState` no volvería a ejecutarse y el detalle de la forma nunca se pediría. Una prueba de navegación lo cubre.

**Evoluciones.** La base guarda la cadena como una lista plana donde cada especie dice de quién evoluciona. Para dibujarla se agrupa por etapa (cuántos pasos la separan de la raíz); cada etapa es una fila. Las ramas salen solas: las ocho evoluciones de Eevee apuntan todas a Eevee y caen en la misma etapa. Bajo cada especie va su trigger principal: nivel, objeto, intercambio, amistad y hora del día.

**Movimientos.** Por defecto se muestra el método «Nivel» en la versión más reciente **que tenga movimientos por nivel**. La última versión de PokeAPI puede traer solo movimientos de otro método, y abrir la sección vacía por defecto no sirve. Filtro por método (Nivel, MT, Tutor, Huevo) y orden por nivel o nombre.

**Favoritos.** El botón vive en el detalle y la tabla `favorites` tiene ya sus tres capas en `features/favorites`.

- El icono cambia porque la base emitió, no porque se tocó: el toggle escribe, `watchIsFavorite` emite y el icono se redibuja. Si la escritura falla, el icono no cambia y sale un aviso.
- El toggle es una transacción que borra y, si no había nada que borrar, inserta. La pregunta y la acción van en un solo paso, así dos toques muy seguidos no insertan dos veces.
- No toca la red: funciona igual sin conexión.
- Cada toggle registra cuánto tardó (`[favoritos] toggle #6 en 54 ms`). En el emulador, en modo depuración, se midieron entre 54 y 137 ms, por debajo de los 150 ms exigidos.

**Pokémon Card.** La tarjeta se muestra en una hoja inferior dentro de un `RepaintBoundary` con una `GlobalKey`. Al compartir se toma su objeto de render, se rasteriza con `toImage` a triple resolución, se codifica como PNG y se entrega a la hoja de compartir del sistema. La vista previa no es un adorno: para fotografiar un widget tiene que estar dibujado y con su imagen cargada. No necesita conexión.

**Animación Hero.** La imagen de la tarjeta del catálogo y la de la cabecera comparten `heroTag`. Hacen falta dos cosas más:

- Un `HeroController` en cada rama del router: cada pestaña tiene su propio navegador y el que crea `MaterialApp` solo vigila el principal.
- Que la imagen exista en el detalle desde el primer frame. El detalle llega de la base de forma asíncrona, así que la cabecera dibuja ya la imagen (por la convención de URL del artwork oficial) mientras lo demás carga. Sin eso el vuelo no tendría destino.

Las imágenes de evoluciones y formas no llevan `heroTag`, a propósito: dos Hero con el mismo tag en una pantalla es un error.

| Paquete | Rol | Por qué este | Alternativa descartada |
| --- | --- | --- | --- |
| `share_plus` | Abrir la hoja de compartir del sistema con texto o una imagen | Plugin oficial de la comunidad Flutter (flutter.dev/plus), Android e iOS con la misma API | Escribir el canal nativo a mano: dos implementaciones para algo resuelto |

### Búsqueda, filtros y orden

| Catálogo con filtros | Sin resultados | Favoritos |
| --- | --- | --- |
| <img src="docs/capturas/catalogo-filtros.png" width="220"> | <img src="docs/capturas/catalogo-sin-resultados.png" width="220"> | <img src="docs/capturas/favoritos.png" width="220"> |

| Qué | Requisito |
| --- | --- |
| Búsqueda por nombre con debounce de 400 ms | RF-CAT-03 |
| Filtro por tipo y por generación | RF-FIL-01 |
| Orden por número, nombre y total de estadísticas | RF-FIL-03 |
| Búsqueda, filtros y orden conservados al cerrar la app | RF-FIL-04, PA-04 |
| Todo sobre la base local; aviso si el catálogo está incompleto | RF-FIL-05, OF-06, PA-05 |
| Consultas indexadas y documentadas | RNF-REN-02 |
| Pantalla de favoritos, sin conexión | RF-FAV-02, RF-FAV-03, OF-07, PA-06 |
| Un favorito se refleja en catálogo y detalle sin recargar | RF-FAV-04 |

**La consulta es un dato.** Búsqueda, tipo, generación y orden son cuatro decisiones del usuario. En lugar de repartirlas por la pantalla, se agrupan en un solo objeto inmutable del dominio, `CatalogQuery`:

1. La pantalla llama al controlador: «el usuario eligió tipo fuego».
2. El controlador crea una `CatalogQuery` nueva, la guarda en el teléfono y la publica.
3. El provider del catálogo observa la consulta y pide al repositorio `watchCatalog(query)`.
4. La fuente local la traduce a SQL (`WHERE`, `ORDER BY`) y devuelve un stream.

La interfaz no filtra listas en Dart: filtrar y ordenar es trabajo de la base, que lo hace con índices y solo trae lo que se va a mostrar. Como el resultado es un stream, si el sync trae Pokémon nuevos mientras hay un filtro activo, la lista filtrada se actualiza sola. Y guardar ese único objeto es guardar búsqueda, filtros y orden de una vez.

**Debounce de 400 ms.** Sin él, escribir «pika» dispararía cuatro consultas (`p`, `pi`, `pik`, `pika`), tres de ellas inútiles. Cada tecla arranca un temporizador de 400 ms y cancela el anterior; solo el último llega a cumplirse. 400 ms está dentro del rango de 300 a 500 que pide el requisito: suficiente para no consultar a mitad de palabra y corto para que se sienta inmediato. Vive en el controlador, no en el widget, y una prueba con tiempo simulado lo comprueba al milisegundo: a 399 ms no hay búsqueda, a 401 sí. Los demás filtros se aplican al instante: tocar un chip no es teclear.

**Lo que escribe el usuario se normaliza.** Los nombres de la API van en minúsculas, sin acentos y con guiones (`mr-mime`). «Mr. Mime» se convierte en `mr-mime` antes de buscar. Quitar todo lo que no sea letra, número o guion elimina además `%` y `_`, que en `LIKE` son comodines: buscar «%» no devuelve todo el catálogo.

**El filtro de tipo es una subconsulta.** El join trae una fila por cada tipo de cada Pokémon. Un `WHERE types.name = 'fire'` directo dejaría a Charizard solo con su fila de «fire» y perdería «flying». Con la subconsulta la condición es «su id está entre los que tienen ese tipo», y conserva todos sus tipos. Hay una prueba que lo demuestra.

**Dos vacíos distintos.** La lista puede salir vacía aunque haya 1 025 Pokémon guardados, porque ninguno coincide. La pantalla distingue:

- No hay nada en la base → el estado vacío de siempre, con «Reintentar».
- Hay datos pero el filtro no encuentra nada → «Ningún Pokémon guardado coincide…», con «Limpiar filtros».

Lo decide el conteo total de la base, no la lista filtrada. «Limpiar» quita búsqueda y filtros pero conserva el orden elegido.

**Catálogo parcial.** Si hay menos Pokémon locales que el total remoto que guardó el sync, la lista lleva el aviso «Catálogo incompleto: 400 de 1025 Pokémon guardados. La búsqueda y los filtros usan solo lo descargado». Si el total remoto no se conoce (el primer sync nunca respondió), es parcial hasta que un sync termine. Además los filtros solo ofrecen las generaciones y tipos que existen en la base.

**Preferencias entre sesiones.** La consulta se guarda como JSON en `shared_preferences`, detrás de una interfaz propia (`KeyValueStore`): el paquete habla con el sistema operativo y en las pruebas se sustituye por un mapa en memoria. Al arrancar se lee antes de mostrar la lista, así que aparece ya filtrada como se dejó; el campo de búsqueda queda desactivado ese instante para no escribir sobre la consulta guardada. Una preferencia corrupta no rompe el arranque: se empieza con la consulta vacía.

| Paquete | Rol | Por qué este | Alternativa descartada |
| --- | --- | --- | --- |
| `shared_preferences` | Guardar preferencias pequeñas (la consulta del catálogo) entre sesiones | Paquete oficial de Flutter para pares clave–valor; sin migraciones de esquema | Una tabla `settings` en Drift: obligaría a otra migración por guardar una sola cadena |

Criterio: datos estructurados que se consultan → Drift; preferencias sueltas del usuario → clave–valor. Los filtros no se cruzan con nada: solo se leen al abrir y se escriben al cambiar.

### Favoritos

La pestaña Favoritos lista los Pokémon marcados, el más reciente primero, con la misma tarjeta del catálogo. Si no hay ninguno, explica cómo marcarlos y ofrece ir al catálogo.

- **Reactiva en las dos direcciones.** La lista observa la tabla `favorites`. Marcar o quitar un favorito en el detalle actualiza la lista y el corazón de la tarjeta del catálogo sin que nadie los recargue.
- **Sin conexión.** La lista, los nombres y los tipos salen de la base. Un favorito se marca desde su detalle, así que ese detalle ya está descargado y también se abre sin red.
- **Navega dentro de su pestaña.** Tocar un favorito abre `/favorites/pokemon/<id>`, no la ruta del catálogo.
- **El corazón de la tarjeta** va junto al número y la etiqueta de accesibilidad termina en «favorito»: no depende del color.

### Trivia: «¿Quién es este Pokémon?»

Aparece la silueta de un Pokémon y hay que elegir su nombre entre cuatro antes de que se acabe el tiempo. Al terminar se guarda la partida y se muestran el resultado, los logros ganados, el ranking y todos los logros.

| Silueta | Respuesta revelada | Resultado y logro | En inglés |
| --- | --- | --- | --- |
| ![Silueta](docs/capturas/trivia-silueta.png) | ![Revelada](docs/capturas/trivia-revelada.png) | ![Resultado](docs/capturas/trivia-resultado.png) | ![Inglés](docs/capturas/trivia-ingles.png) |

**Reglas** (RF-TRV-01, 02 y 05). Están en `TriviaRules`, en el dominio:

| Regla | Valor | Por qué |
| --- | --- | --- |
| Preguntas por partida | 10 | Una partida dura menos de tres minutos |
| Opciones por pregunta | 4 | Se juega con una mano y con lector de pantalla, sin teclear nombres |
| Tiempo por pregunta | 15 s | Da para leer cuatro nombres y es corto para que haya tensión |
| Puntos | 100 por acierto + 10 por cada segundo que sobre | Premia saber y premia rapidez; máximo 2 500 por partida |
| Umbral para jugar | 20 Pokémon con imagen guardada | 10 preguntas sin repetir y margen para que la partida no sea siempre la misma |

**Logros** (RF-TRV-04). Cada umbral es una línea del `enum Achievement`:

| Logro | Se desbloquea al |
| --- | --- |
| Primera partida | Jugar 1 partida |
| Buen ojo | Conseguir 1 500 puntos en una partida (acertar todo con 5 s de sobra de media) |
| Pokédex viviente | Acertar las 10 preguntas de una partida |
| Constancia | Jugar 10 partidas |
| Maestro Pokémon | Acumular 100 aciertos |

Los logros no tienen tabla: se calculan. «10 partidas jugadas» es una consecuencia de los resultados guardados, y guardarlo aparte crearía dos verdades que podrían contradecirse. Una sola consulta con `COUNT`, `MAX` y `SUM` sobre `trivia_results` da las cuatro estadísticas, y es observable: al guardar una partida los logros de la pantalla se actualizan solos. Para celebrar solo los nuevos se comparan las estadísticas de antes y de después de guardar.

**De dónde salen las preguntas y por qué funciona sin conexión** (RF-TRV-05, OF-09). Una pregunta sin imagen no es una pregunta: no hay silueta. Por eso las preguntas solo usan Pokémon cuya imagen ya está en la caché del teléfono, y el umbral cuenta imágenes, no Pokémon: 1 025 Pokémon en la base no sirven sin red si sus imágenes nunca se descargaron. Las tres opciones incorrectas pueden ser cualquier nombre de la base.

```mermaid
flowchart TD
    A[Jugar] --> B[Barajar el catálogo y comprobar<br>imágenes hasta reunir 30]
    B --> C{¿Hay red?}
    C -- sí --> D[Descargar las que falten<br>desde GitHub, de 6 en 6]
    C -- no --> E
    D --> E{¿20 o más con imagen?}
    E -- no --> F[Mensaje: cuántas hay,<br>cuántas faltan y qué hacer]
    E -- sí --> G[10 preguntas sin repetir]
    G --> H[Guardar partida y respuestas<br>en una transacción]
```

Las imágenes vienen de GitHub, no de PokeAPI: descargarlas no gasta el límite de 100 peticiones por hora. Quedan en la caché, así que la siguiente partida ya puede jugarse sin conexión.

**El tiempo.** Un temporizador descuenta un segundo cada segundo; si llega a cero la pregunta cuenta como fallada. Responder lo detiene, y los segundos que quedaban dan el bono. Otro temporizador muestra la solución 1,5 s y pasa a la siguiente. Mientras se muestra la solución, un segundo toque no cuenta. La lógica vive en `TriviaController`, con estados sellados (inicio, preparando, sin imágenes suficientes, jugando, terminada), no en los widgets.

**La silueta** es la misma imagen con un filtro de color (`BlendMode.srcIn`), no otra imagen. Usa el color del texto del tema, porque una silueta negra no se vería en tema oscuro.

**Si guardar falla**, la partida termina igual con su puntuación y un aviso de que no se guardó.

**Español e inglés** (RF-TRV-06). Los textos están en `lib/l10n/app_es.arb` y `app_en.arb`, y `gen-l10n` genera la clase `AppLocalizations` con un método por texto: los datos van tipados (`triviaNotEnough(int needed, int count)`) y los plurales los resuelve cada idioma («Queda 1 segundo», «Quedan 7 segundos»). La trivia tiene su propio selector ES/EN, guardado en preferencias y aplicado con `Localizations.override` solo a su subárbol: el resto de la app no cambia. Sin elección previa, la trivia está en español. Los nombres de los Pokémon no se traducen: vienen de la API.

**Accesibilidad.** Mientras es silueta el lector de pantalla dice «Silueta de un Pokémon», no el nombre. Acierto y error llevan icono (visto o cruz) y un texto que se anuncia solo («¡Correcto!», «No. Era Pikachu»). El tiempo va en barra y en texto. Los logros distinguen desbloqueado de bloqueado por el icono (trofeo o candado). Los botones van en columna y a todo el ancho para que un nombre largo quepa con el texto ampliado.

Comprobado en el emulador: partida completa con red (descargó las imágenes que faltaban), resultado 4/10 con el logro «Primera partida», fila en `trivia_results` y diez en `trivia_answers`; otra partida en modo avión; y tras forzar el cierre sin red, el ranking, el logro y el idioma elegido siguen ahí.

### Diseño responsivo (RF-CAT-06)

La disposición se decide por el **ancho de la ventana**, con las tres clases de tamaño de Material 3 (`WindowSize`, en `core/ui`). No se pregunta si el dispositivo es una tableta: un teléfono girado también cambia de clase.

| Clase | Ancho | Navegación | Catálogo | Detalle |
|---|---|---|---|---|
| Compacto | menos de 600 dp | Barra inferior | Cuadrícula de 2 columnas | Una columna |
| Mediano | 600 a 839 dp | Riel lateral con la etiqueta debajo | Cuadrícula de 3 columnas | Una columna |
| Expandido | 840 dp o más | Riel lateral con la etiqueta al lado | Las columnas que quepan | Dos columnas |

| Teléfono | Teléfono en horizontal |
|---|---|
| <img src="docs/capturas/responsivo-telefono.png" width="220"> | <img src="docs/capturas/responsivo-horizontal.png" width="520"> |

| Tableta: catálogo | Tableta: detalle en dos columnas |
|---|---|
| <img src="docs/capturas/responsivo-tableta.png" width="400"> | <img src="docs/capturas/detalle-tableta.png" width="400"> |

- **Las pantallas no se duplican.** Es el mismo catálogo y el mismo detalle; solo cambia dónde se colocan sus piezas. Las secciones del detalle se construyen una vez y se reparten en una o dos columnas.
- **La cuadrícula no fija cuántas columnas hay**, sino el ancho máximo de cada tarjeta (220 dp); Flutter calcula cuántas caben. El alto de la celda se multiplica por el tamaño de letra del sistema, para que al 200 % no se corte nada. Sigue construyendo solo las tarjetas visibles.
- **Barra y riel salen de la misma lista de destinos**, así que no pueden desincronizarse. El riel tiene scroll propio: en un teléfono en horizontal y con letra grande no cabría.
- **El contenido de lectura tiene ancho máximo** (`ReadableWidth`): la trivia, Ajustes, el inspector y los estados vacíos quedan centrados en una pantalla grande en lugar de estirarse de lado a lado.
- **El indicador global sigue al pie** en las tres clases: se dibuja en `MaterialApp.builder`, fuera de la navegación.

### Tema y color por tipo (RF-CAT-07, RF-COM-06)

Dos funcionalidades recomendadas implementadas: **tema oscuro** (sigue al del sistema) y **tema dinámico por Pokémon**.

| Tipo fuego, tema claro | El mismo, tema oscuro |
|---|---|
| <img src="docs/capturas/detalle-tema-tipo.png" width="220"> | <img src="docs/capturas/detalle-tema-oscuro.png" width="220"> |

Hay un solo tema (`buildTheme`, en `core/ui/app_theme.dart`) que recibe el brillo y un color de acento. Tiene dos partes:

- **Superficies neutras y fijas.** Fondos, tarjetas, líneas y texto son grises definidos a mano, uno por tema. No se derivan del acento: una paleta generada desde el rojo de la marca teñía de rosa el fondo, el indicador, la navegación y los chips. Así el color lo ponen los Pokémon, no la interfaz.
- **Un acento.** El rojo de la marca en la app y el color del tipo principal en el detalle. Se usa en la barra superior, los botones, la pestaña activa y las barras de estadísticas. Antes de usarlo se ajusta contra la superficie más desfavorable (`contrastingWith`) para que se lea sobre todas, en claro y en oscuro.

Lo que conviene saber:

- **El detalle reconstruye el tema con el color del tipo**, no cambia un color suelto: la barra, la cabecera, los botones y las barras de estadísticas cambian a la vez. Los widgets no tienen colores escritos a mano.
- **Barra y cabecera forman un solo bloque de color**, y el contenido sube sobre él como una hoja de esquinas redondeadas. Cada sección va en su tarjeta.
- **El color de la letra del bloque se decide por contraste.** Si el blanco casi se lee sobre el color del tipo, se oscurece un poco y la letra va en blanco (agua, dragón, la marca). Si el color es claro (fuego, eléctrico), oscurecerlo lo dejaría marrón: se conserva vivo y la letra va en negro.
- **El cambio es un fundido** (`AnimatedTheme`) cuando llega el detalle, sin movimiento en pantalla.
- **Solo afecta al detalle.** El indicador y la navegación están fuera y conservan el tema de la app.
- **El indicador de conexión es neutro**, una línea al pie de la pantalla. El estado lo dicen el icono, su color (verde, ámbar, gris) y el texto. Solo «Servicio no disponible» pinta toda la franja, porque es el único que debe alarmar.
- **El chip elegido se invierte** (fondo del color del texto): se distingue sin depender de un tono.

El espaciado sale de una escala única (`Insets`: 4, 8, 16, 24, 32) en lugar de números sueltos.

### Carga con esqueleto

Mientras llega la primera página, el catálogo muestra la misma cuadrícula con tarjetas vacías que laten, en lugar de un indicador circular. Enseña la forma de lo que va a aparecer y la pantalla no salta al llegar los datos. Con «quitar animaciones» activo en el sistema queda quieto, y para el lector de pantalla es una sola frase («Cargando el catálogo»).

### Decisiones de alcance

- **Trivia bilingüe, resto de la app en español.** La trivia en español e inglés es obligatoria (RF-TRV-06); la app entera bilingüe es recomendada (RF-COM-05) y no se hace. La infraestructura ya está: extenderla es pasar los textos de las demás pantallas a los dos archivos ARB, sin cambiar la arquitectura.
- **«Acceso a regiones o juegos» (RF-DET-10)** se resuelve con la lista de juegos en los que aparece el Pokémon. El mapa ilustrado de regiones (RF-COM-07) es un requisito recomendado y no se implementa: exige ilustraciones y datos de localización que no aportan a lo que evalúa el proyecto, que es el funcionamiento sin conexión.
- **Filtros por región o habilidad (RF-FIL-02)**: requisito recomendado, no implementado. Las habilidades llegan con el detalle, que se descarga bajo demanda: un filtro por habilidad solo encontraría los Pokémon ya abiertos y daría una respuesta engañosa. Las regiones no están en el modelo local. Añadirlo sería una subconsulta más en `watchCatalog`, igual que la de tipo.
- **Estadísticas en barras y en radar.** El enunciado acepta cualquiera de las dos. Se ofrecen ambas con un selector; arranca en barras, que se leen mejor en un teléfono y llevan cada número al lado.
- **Los efectos de las habilidades están en inglés.** PokeAPI no tiene el texto en español para muchas habilidades.

### Accesibilidad del detalle

- Cada título de sección es un encabezado semántico: el lector de pantalla puede saltar de sección en sección.
- Cada estadística se lee como una sola frase («Ataque: 55, 22 por ciento»), no como tres elementos sueltos.
- Cada especie de la cadena evolutiva se anuncia con su nombre, su trigger y si es la actual; la actual se marca con borde grueso, no solo con color.
- Los grupos de debilidades dicen su multiplicador en texto («Débil (×2)»), además del color de los chips. «Oculta» lleva texto e icono.
- El botón de favorito dice la acción («Agregar a favoritos») y distingue el estado por la forma del icono (relleno o contorno), no por el color.
- Con «quitar animaciones» activado en el sistema, el cambio del corazón es instantáneo.
- Sin anchos fijos en las filas de estadísticas ni en los filtros: con el texto ampliado, el contenido se reparte o se desplaza en lugar de cortarse.

### Recursos gráficos y licencias

| Recurso | Origen | Licencia | Cómo llega a la app |
|---|---|---|---|
| 18 iconos de tipo (SVG) | `partywhale/pokemon-type-icons` | MIT (copia en `assets/types/LICENSE`) | Dentro de la app |
| Fuente Outfit, cinco pesos | `Outfitio/Outfit-Fonts` | OFL 1.1 (copia en `assets/fonts/OFL.txt`) | Dentro de la app |
| Artwork oficial y sprite animado | `PokeAPI/sprites` en GitHub | Repositorio CC0; las imágenes son © The Pokémon Company | Descarga y caché en disco |
| Pokébola | Dibujada en código (`core/ui/pokeball.dart`) | Propia | No es un archivo |

| Catálogo | Filtro de tipo | Animado y radar |
|---|---|---|
| <img src="docs/capturas/catalogo.png" width="220"> | <img src="docs/capturas/filtro-tipos.png" width="220"> | <img src="docs/capturas/detalle-animado.png" width="220"> |

- **Lo que se ve siempre va dentro de la app.** Iconos y fuente son archivos del proyecto (unos 400 KB): no dependen de la red ni de la caché. La fuente no se usa a través del paquete `google_fonts`, que la descarga la primera vez y fallaría sin conexión.
- **Los iconos se adaptaron.** Los originales traen un disco de color y los colores en una hoja de estilos, que `flutter_svg` no interpreta. Se quitó el disco y los colores pasaron a atributos; al dibujarlos se sustituyen por el color que toque (`TypeIcon`), así el mismo archivo sirve en un chip, en una tarjeta y como marca de agua. El icono acompaña siempre al nombre del tipo, nunca lo sustituye.
- **El sprite animado es opcional.** Se pide con el chip «Animado» del detalle y en la cadena evolutiva. Sale de GitHub, no de PokeAPI, así que no gasta el límite de peticiones, y se guarda en la misma caché que el artwork. Si no existe para ese Pokémon o no hay red, se queda la imagen fija. No se usa en el catálogo: cientos de GIF a la vez hundirían la memoria y la fluidez.
- **Barras o radar.** Las estadísticas arrancan en barras, que comparan mejor cada valor con su máximo; el selector pasa a un radar, que enseña el perfil de un vistazo. La escala del radar es fija (0 a 255) para que dos Pokémon se puedan comparar, cada eje lleva su número y el lector de pantalla recibe una frase con los seis valores.
- **Las entradas animadas** (tarjetas de la primera pantalla y secciones del detalle) son un widget propio de 60 líneas, sin dependencias, y no se activan con «quitar animaciones».

| Dependencia | Para qué | Por qué esta |
|---|---|---|
| `flutter_svg` | Dibujar los iconos de tipo | Flutter no dibuja SVG por sí solo; permite cambiar los colores al cargar |
| `fl_chart` | Gráfico radar de estadísticas | Dibuja el radar con rejilla, ejes y etiquetas; hacerlo a mano sería más código que el resto de la sección |

## Accesibilidad

| Requisito | Cómo se cumple | Dónde se verifica |
|---|---|---|
| RNF-ACC-01 Semántica | Cada tarjeta se lee como una frase («Número 25, Pikachu, tipo Electric, favorito»); imágenes con etiqueta y la silueta de la trivia sin revelar la respuesta; indicador como región viva; títulos de sección como encabezados; botones de icono con su texto | `labeledTapTargetGuideline` |
| RNF-ACC-02 Contraste 4,5:1 | Pares de color de `ColorScheme.fromSeed`; superficies neutras con texto fijo; acento ajustado por contraste; texto de tarjetas y chips elegido con la fórmula WCAG | `textContrastGuideline` y prueba de los 18 tipos |
| RNF-ACC-03 Objetivos de 48 × 48 dp | Botones y chips de Material con zona táctil ampliada; tarjetas y nodos de evolución más grandes que el mínimo | `androidTapTargetGuideline` |
| RNF-ACC-04 Texto al 200 % | Sin alturas fijas; filas que se reparten o se desplazan; celdas de la cuadrícula que crecen con la letra | Pantallas dibujadas con `TextScaler.linear(2)` |
| RNF-ACC-05 Estado no solo por color | Indicador con icono y texto; chips con el nombre del tipo; favorito con relleno o contorno; aciertos con icono y frase; logros con trofeo o candado | Revisión con el filtro monocromático de Android |

<img src="docs/capturas/texto-200.png" width="220">

### El contraste de los chips es matemática

El texto sobre un color de tipo es blanco o negro: el que más contraste tenga según la fórmula de WCAG 2.1 (`readableOn`, en `core/ui/contrast.dart`). A medida que el fondo se aclara, el contraste del blanco baja y el del negro sube. Las dos curvas se cruzan cuando el fondo tiene una luminancia de 0,18, y ahí las dos valen 4,58:1. Con cualquier otro fondo, una de las dos es mayor. Elegir la mejor nunca da menos de 4,58:1, **para cualquier color**, no solo para los 18 de los tipos.

Antes se usaba `estimateBrightnessForColor`, una aproximación: el texto blanco sobre el azul del tipo agua quedaba en 3,1:1.

Donde hay texto sobre un fondo que no es plano se aplica la misma idea:

- **Chips sobre una tarjeta de color:** el velo del chip va en el tono contrario al texto (oscuro bajo texto blanco, claro bajo texto negro), así aleja el fondo del color de la letra y el contraste solo puede subir.
- **Pokémon Card:** el degradado empieza en el color del tipo oscurecido hasta admitir texto blanco y termina en uno más oscuro; el blanco cumple en toda la tarjeta.

### Pruebas automáticas

`test/accessibility/` dibuja el catálogo, el detalle completo, la trivia (inicio y pregunta) y Ajustes, en tema claro y en oscuro, y les pasa las tres comprobaciones de accesibilidad de Flutter. También las dibuja con el texto al doble: un desbordamiento es una excepción y hace fallar la prueba. `test/core/ui/contrast_test.dart` comprueba la fórmula con los 18 tipos y con toda la escala de grises, que las superficies del tema no tienen tinte y que el acento se lee sea cual sea el tipo.

Estas pruebas encontraron fallos antes de llegar al teléfono:

- El `SearchBar` de Material expone al lector de pantalla un campo de 24 dp de alto, la mitad del mínimo. La búsqueda es un `TextField` con la misma forma de píldora y botón para borrar, que sí mide lo que se ve.
- El fundido entre el tema de la app y el del tipo fallaba porque uno traía la tipografía del idioma aplicada y el otro no. Ahora se le aplica al del tipo antes de animar.
- El selector de idioma de la trivia medía 40 dp de alto. Ahora cada mitad mide 48.

Y el emulador encontró uno que las pruebas no veían: Android no amplía todos los tamaños de letra por igual (la grande crece menos que la pequeña), así que una celda cuyo alto se escalaba «como una letra de 124» casi no crecía y el texto se salía. El alto se multiplica ahora por lo que crece la letra más pequeña de la tarjeta, y hay una prueba con ese escalado no lineal.

### Movimiento reducido

Con «quitar animaciones» activo: el cambio del corazón es instantáneo, el esqueleto queda quieto y Flutter acorta las transiciones de página. Lo que queda (revelar la silueta, el cambio de color del detalle) son fundidos cortos, sin desplazamiento.

## Calidad

- **Análisis y formato (RNF-CAL-01, 02):** `flutter analyze` sin avisos, con `strict-casts`, `strict-raw-types` y tres reglas añadidas a las recomendadas; código formateado con `dart format`.
- **Integración continua:** `.github/workflows/ci.yml` ejecuta formato, análisis y todas las pruebas en cada push y cada pull request. Fija la versión de Flutter con la que se desarrolla, porque el formateador cambia entre versiones. La prueba que llama a la API real se omite, así que no gasta el límite de PokeAPI.
- **Modelo de errores (RNF-CAL-03):** `RemoteException` sellada en la infraestructura, `Failure` sellada en el dominio y `toFailure` como único traductor. Ninguna pantalla importa `remote_exception.dart`.
- **Comentarios (RNF-CAL-04):** explican el porqué, no el qué. Están en los puntos que alguien podría «simplificar» y romper: claves foráneas activadas por conexión, upsert en lugar de REPLACE, datos y punto de reanudación en la misma transacción, un solo sync por recurso, la subconsulta del filtro de tipo, la huella calculada desde la base, la histéresis del indicador.

## Rendimiento

| Requisito | Dónde |
|---|---|
| RNF-REN-01 Listas diferidas | `SliverGrid.builder` en catálogo y favoritos, `SliverList.builder` en movimientos: solo se construye lo visible |
| RNF-REN-02 Consultas indexadas | Índices del catálogo, del detalle, de los filtros y del ranking, con su `EXPLAIN QUERY PLAN` en «Persistencia local» |
| RNF-REN-03 Nada costoso en el hilo de la interfaz | SQLite en su propio isolate; la respuesta del detalle se convierte con `Isolate.run` |
| RNF-REN-04 Memoria de imágenes | Cada imagen se decodifica al tamaño al que se dibuja (`memCacheWidth`); caché en disco con límite de archivos y 60 MB en memoria |

La fluidez durante la sincronización (PA-14, RNF-REN-05) se mide en modo profile, con `flutter run --profile` en un teléfono físico y la pestaña Performance de DevTools. El modo debug no sirve para medir: compila sin optimizar y añade comprobaciones.

## Limitaciones conocidas

- **Sprites animados.** Solo se ven sin conexión los que ya se vieron con red, y no existen para todos los Pokémon recientes; en ambos casos queda la imagen fija.
- **Nombres especiales.** El nombre se formatea capitalizando las palabras separadas por guiones, así que `nidoran-f` sale como "Nidoran F" y `mr-mime` como "Mr Mime", sin el símbolo ni el punto.
- **Tipos en inglés.** Se muestran con el nombre que da la API ("Electric"). La traducción llegará con la internacionalización.
- **Habilidades, movimientos y juegos en inglés.** Se muestran con el nombre de la API; el efecto de las habilidades no existe en español para muchas de ellas.
- **Caché de imágenes en el directorio de caché.** Android puede vaciarlo si el teléfono se queda sin espacio. En ese caso las imágenes que no puedan descargarse muestran el icono de respaldo. Guardarlas en el directorio de soporte de la app con un sistema de archivos propio lo evitaría, a cambio de bastante código para un caso raro.
- **Filas añadidas a mano.** Una fila insertada en `pokemon` se detecta como alteración, pero restaurar es un upsert y no la borra.
- **Estado de la API sin peticiones.** La salud de la API se conoce por la última petición real. Si PokeAPI se cae mientras la app está abierta y sin pedir nada, el indicador sigue en «En línea» hasta la siguiente petición.
- **Timeout.** Deja de esperar la respuesta pero no cancela la petición HTTP.
- **El reloj de la trivia no se pausa.** Si se cambia de pestaña a mitad de una pregunta el tiempo sigue corriendo, porque la pestaña sigue viva. La partida se puede abandonar con la X.
- **Preparar una partida sin conexión con pocas imágenes** revisa la caché de todo el catálogo y tarda unos segundos.

## Comandos

```
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
flutter test
flutter test -t network --run-skipped
flutter analyze
```

La prueba etiquetada `network` gasta una petición real de PokeAPI y se omite por defecto.
