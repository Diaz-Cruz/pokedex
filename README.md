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

Una barra inferior da acceso a cuatro pestañas: Catálogo, Favoritos, Trivia y Ajustes. Tocar un Pokémon del catálogo abre su detalle. Favoritos, Trivia, Ajustes y el detalle son todavía pantallas provisionales.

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
    A[MaterialApp.router<br>builder: indicador global] --> B[AppShell<br>NavigationBar · StatefulShellRoute]
    B --> C[/catalog<br>Catálogo/]
    B --> D[/favorites<br>Favoritos/]
    B --> E[/trivia<br>Trivia/]
    B --> F[/settings<br>Ajustes/]
    C --> G[pokemon/:id<br>Detalle]
    D --> H[pokemon/:id<br>Detalle]
```

- **Shell.** `AppShell` no es una pantalla de contenido: dibuja la barra inferior y coloca encima la pestaña activa.
- **Una pila por pestaña.** Cada pestaña es una rama de `StatefulShellRoute.indexedStack` con su propia pila, y sus pantallas siguen vivas aunque no se vean. Al cambiar de pestaña y volver se conserva la pantalla abierta y la posición de scroll. Tocar la pestaña activa vuelve a su pantalla inicial.
- **El detalle cuelga de dos ramas.** Se llega a él desde el catálogo y desde favoritos. Si colgara solo del catálogo, tocar un favorito sacaría al usuario de su pestaña. La misma pantalla se declara en `/catalog/pokemon/:id` y en `/favorites/pokemon/:id`.
- **El detalle recibe el id, no el objeto.** Leerá sus datos de la base observando ese id, igual que el catálogo. Pasar el `Pokemon` por la ruta mostraría una copia que no se actualiza con el sync.
- **Direcciones inválidas.** El `:id` llega como texto y se valida con `int.tryParse`; `/catalog/pokemon/abc` o una dirección fuera del mapa muestran una pantalla de "no existe", sin excepción.
- **El router vive en un provider.** `GoRouter` guarda el estado de la navegación. Creado dentro de un `build`, cada reconstrucción de la app (por ejemplo, al cambiar la conexión) crearía uno nuevo y devolvería al usuario al catálogo. `routerProvider` no es `autoDispose`: hay uno solo para toda la vida de la app.
- **La fila no sabe a dónde navega.** `PokemonTile` recibe `onTap` desde fuera, porque la misma fila irá a una dirección distinta según la pestaña que la use.

Favoritos, Trivia y Ajustes son por ahora pantallas provisionales con un estado vacío explicativo (`EmptyStateView`, en `core/ui`, el mismo que usa el catálogo). Ajustes alojará las herramientas de la demostración: el simulador de API caída y el inspector de la base.

| Paquete | Rol | Por qué este | Alternativa descartada |
| --- | --- | --- | --- |
| `go_router` | Navegación declarativa por rutas | Lo mantiene el equipo de Flutter; `StatefulShellRoute` resuelve pestañas con pila propia en pocas líneas; rutas con parámetros (`/pokemon/:id`) | `Navigator.push` con un `IndexedStack` a mano: sin mapa de rutas y con la pila de cada pestaña gestionada manualmente |

### Raíz de composición

La presentación necesita un `PokemonRepository` pero no puede importar `PokemonRepositoryImpl`, que vive en `data`. Por eso declara `pokemonRepositoryProvider` sin implementación (lanza un error si nadie lo configura) y `main.dart` lo sobrescribe con la implementación real. `main.dart` es el único archivo que importa `data` y `presentation` a la vez. En las pruebas el mismo provider se sobrescribe con un repositorio falso.

### Modelo de errores

Hay dos niveles. `RemoteException` (en `core/network`) habla de HTTP y GraphQL y no sale de la capa `data`. `Failure` (en `core/error`) es lo que entienden el dominio y la interfaz. El repositorio traduce de uno a otro con un `switch` exhaustivo sobre una clase sellada: si se añade un tipo nuevo de excepción y no se trata, el proyecto no compila.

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
lib/
  main.dart                    ProviderScope + runApp
  app/                         MaterialApp.router, tema, indicador de conectividad
    router.dart                mapa de rutas
    app_shell.dart             barra inferior con las cuatro pestañas
  core/
    ui/                        widgets compartidos (EmptyStateView)
    database/                  tablas Drift, AppDatabase y su provider único
    sync/                      estado de la sincronización (SyncStatus)
    network/                   cliente GraphQL
    connectivity/              monitor de conectividad
    error/                     tipos de error (Failure)
  features/
    catalog/
      domain/                  entidad Pokemon y contrato PokemonRepository
      data/
        dto/                   respuestas GraphQL tipadas
        datasources/           fuente remota (GraphQL) y local (Drift)
        mappers/               DTO → tabla → entidad
        catalog_sync_service   coordinador de la sincronización
        pokemon_repository_impl  implementación del contrato
      presentation/
        providers/             estado Riverpod
        screens/               catálogo y detalle
        widgets/               widgets del catálogo
    favorites/                 domain, data, presentation (pantalla provisional)
    trivia/                    domain, data, presentation (pantalla provisional)
    settings/                  domain, data, presentation (pantalla provisional)
test/
  app/                         pruebas del indicador y de la navegación
  core/database/               pruebas del esquema
```

Qué va en `core/` y qué va en `features/`: si algo solo lo usa el catálogo, vive en `features/catalog`; si lo usan dos funcionalidades o la app entera, vive en `core`. `core/` no guarda lógica propia de una funcionalidad.

Se organiza por funcionalidades y no por capas globales para que todo lo del catálogo esté en una sola carpeta. Favoritos, trivia y ajustes son carpetas hermanas que no tocan a las demás. El detalle vive dentro de `features/catalog` porque comparte entidad y fuente de datos con el catálogo. El router vive en `app/` por la misma razón que el indicador: conoce pantallas de varias funcionalidades, y `app/` es la capa que las compone.

## Persistencia local

Base SQLite gestionada con Drift, `schemaVersion` 1. Una sola instancia de `AppDatabase` para toda la app, expuesta por `appDatabaseProvider`: Drift notifica los cambios por instancia, así que con dos instancias lo que escribe una no haría re-emitir los `watch()` de la otra.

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
| `status` | TEXT | `idle`, `syncing`, `completed`, `failed` |
| `next_offset` | INTEGER, default 0 | Por dónde reanudar si la sincronización se interrumpe |
| `remote_total` | INTEGER, nullable | Cuántos Pokémon hay en PokeAPI |
| `last_success_at` | DATETIME, nullable | Última sincronización completa |

### Decisiones

1. **La PK es el id de PokeAPI, no un autoincremental.** Con autoincremental cada sincronización crearía una fila nueva para el mismo Pokémon. Con el id remoto, volver a insertar choca con la fila existente y se convierte en una actualización. La identidad la define la fuente autoritativa.
2. **Los tipos van normalizados, no como texto `"electric,flying"`.** Filtrar por tipo con una columna de texto obliga a leer y partir el texto de cada fila; con la tabla intermedia es un join indexado.
3. **Los favoritos viven en su propia tabla.** Una columna `is_favorite` en `pokemon` podría ser sobrescrita por cada actualización del catálogo. Separados, la sincronización escribe en `pokemon` y nunca en `favorites`.

`PRAGMA foreign_keys = ON` se ejecuta en `beforeOpen`: SQLite no aplica las claves foráneas por defecto y la configuración es por conexión, no se guarda en el archivo. Sin esa instrucción la base acepta favoritos de Pokémon inexistentes.

Las tablas de detalle (habilidades, movimientos, evoluciones) y de trivia se añadirán con una migración a `schemaVersion` 2.

### Imágenes

Las imágenes no se guardan en la base: `sprite_url` guarda la URL del artwork oficial y `cached_network_image` cachea el archivo en disco. Se decodifican al tamaño del contenedor (`memCacheWidth`), no a los 475 px originales, para gastar unas ocho veces menos memoria por imagen. Si falta la URL o la descarga falla, se muestra un icono de respaldo. Todas pasan por el widget `PokemonImage`.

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

### Caché del cliente

El cliente usa `FetchPolicy.noCache`. La única fuente de lectura es Drift; si el cliente GraphQL también cacheara habría dos copias de los datos y dos fuentes de verdad.

## Estrategia de sincronización

- **Dirección:** unidireccional, de PokeAPI a la base local.
- **Carga inicial:** el listado completo del catálogo en segundo plano, por páginas de 200. Los datos del detalle se pedirán bajo demanda.
- **Vigencia:** 24 horas desde el último sync completo. El catálogo de PokeAPI casi no cambia y el límite es de 100 peticiones por hora, así que volver a descargarlo en cada arranque gasta cuota sin traer datos nuevos. Un sync fallido o incompleto no cuenta como vigente.
- **Disparadores:** al arrancar, al recuperar la conexión, y de forma manual con «Reintentar» o deslizando la lista hacia abajo. Solo los manuales fuerzan el sync ignorando la vigencia.
- **Identificación y duplicados:** la PK es el id de PokeAPI y las escrituras son upsert (`ON CONFLICT DO UPDATE`), nunca `INSERT OR REPLACE`, que borra la fila y dispararía las claves foráneas de los favoritos. Los vínculos de tipos se borran y reinsertan por Pokémon. El sync es idempotente: repetirlo deja el mismo resultado.
- **Interrupciones:** cada página se guarda junto con su progreso (`next_offset`) en un solo batch, que es una transacción: o están los dos en disco o ninguno. Si el sync se corta, el siguiente continúa desde `next_offset`. Si la app muere mientras sincroniza, el `syncing` que quedó en disco se marca como `failed` al arrancar.
- **Concurrencia:** single-flight. Si ya hay un sync en curso, una segunda llamada recibe el mismo `Future` y no lanza otro.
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
    H -- no --> I[status = failed, next_offset intacto]
    H -- sí --> J[Transacción: tipos, Pokémon, vínculos y next_offset]
    J --> K{¿Quedan páginas?}
    K -- sí --> G
    K -- no --> L[status = completed, next_offset = 0]
```

Estados en `sync_metadata`:

| Estado | Significado |
| --- | --- |
| sin fila | Nunca se ha sincronizado |
| `syncing` | Hay un sync en curso |
| `completed` | El último sync recorrió todas las páginas |
| `failed` | El último sync se cortó; `next_offset` dice dónde seguir |

Las propiedades están cubiertas en `test/features/catalog/data/catalog_sync_service_test.dart`: sync completo, sin duplicados tras tres syncs, reanudación tras un fallo, llamadas simultáneas, favoritos intactos, vigencia y limpieza del `syncing` huérfano.

La decisión de usar la base local como única fuente de verdad está en [ADR-001](docs/adr/001-base-local-fuente-de-verdad.md).

## Gestión de conectividad

"Estar conectado" son tres preguntas distintas: si hay una red activa, si hay salida a Internet y si la API responde. En el avance, **En línea significa salida real a Internet**, no solo Wi-Fi conectado. Un Wi-Fi sin Internet se muestra como "Sin conexión".

### Dos fuentes

- `connectivity_plus` avisa al instante cuando cambia la interfaz de red (modo avión, cambio de Wi-Fi). Si no hay ninguna interfaz, es "Sin conexión" sin más comprobaciones. Si la hay, solo sabe que existe, no que tenga Internet.
- `internet_connection_checker_plus` hace peticiones reales para confirmar la salida y repite la comprobación cada 10 segundos. Detecta el caso en que el Wi-Fi sigue conectado pero el router perdió Internet.

La salida se comprueba contra Cloudflare (`one.one.one.one`) e `icanhazip.com`, no contra PokeAPI. Dos motivos: el límite de 100 peticiones por hora, que un monitor periódico agotaría en minutos, y que "hay Internet" y "la API responde" son preguntas separadas.

### Dos dimensiones

La conexión y la sincronización son independientes y el modelo las guarda en campos separados (`ConnectivityBannerState`): `network` (comprobando, en línea, sin conexión) e `isSyncing`, más `lastSuccessAt` para la vigencia de los datos. Con un solo enum no se podría representar "en línea y sincronizando". Que haya red no significa que los datos estén actualizados; por eso la segunda línea del indicador dice de cuándo son.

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

El indicador se coloca en el `builder` de `MaterialApp.router`, que envuelve al `Router` entero, con el shell y todas las pestañas dentro: toda pantalla, presente o futura, se dibuja debajo de él, ninguna tiene que incluirlo y ninguna puede olvidarlo. Al pasar de una pantalla a cinco no cambió ni una línea del indicador. Cada estado tiene icono y texto, no solo color, y una etiqueta de accesibilidad completa con `liveRegion` para que el lector de pantalla anuncie los cambios. La sincronización se muestra con una barra de 2 px dentro del indicador, sin bloquear nada.

### Reconexión automática

Al pasar de "Sin conexión" a "En línea" se lanza un sync sin forzar. Si el último falló o quedó a medias, se reanuda; si el catálogo está vigente, no pide nada.

### Pendiente

El estado "Servicio no disponible" (hay Internet pero la API no responde), que requiere una comprobación de PokeAPI por eventos y no por temporizador, y el mecanismo para simular la API caída.

## Limitaciones conocidas

- **Nombres especiales.** El nombre se formatea capitalizando las palabras separadas por guiones, así que `nidoran-f` sale como "Nidoran F" y `mr-mime` como "Mr Mime", sin el símbolo ni el punto.
- **Tipos en inglés.** Se muestran con el nombre que da la API ("Electric"). La traducción llegará con la internacionalización.
- **Caché de imágenes.** La gestiona `cached_network_image` con su propio límite y su propia limpieza; la app todavía no controla qué se guarda ni cuánto.
- **Timeout.** Deja de esperar la respuesta pero no cancela la petición HTTP.

## Comandos

```
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter test -t network --run-skipped
flutter analyze
```

La prueba etiquetada `network` gasta una petición real de PokeAPI y se omite por defecto.
