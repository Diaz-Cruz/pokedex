# Pokédex

Pokédex offline-first en Flutter. Los datos vienen de PokeAPI (GraphQL), se guardan en una base local SQLite con Drift y la interfaz lee siempre de la base local.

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

## Estructura del proyecto

```
lib/
  main.dart                    ProviderScope + runApp
  app/                         MaterialApp, tema, indicador de conectividad
  core/
    database/                  tablas Drift, AppDatabase y su provider único
    sync/                      estado y coordinador de la sincronización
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
      presentation/
        providers/             estado Riverpod
        screens/               pantallas
        widgets/               widgets del catálogo
test/
  core/database/               pruebas del esquema
```

Qué va en `core/` y qué va en `features/`: si algo solo lo usa el catálogo, vive en `features/catalog`; si lo usan dos funcionalidades o la app entera, vive en `core`. `core/` no guarda lógica propia de una funcionalidad.

Se organiza por funcionalidades y no por capas globales para que todo lo del catálogo esté en una sola carpeta. Favoritos y trivia serán carpetas hermanas que no tocan a las demás.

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

### Pruebas del esquema

`test/core/database/app_database_test.dart` corre contra una base en memoria y comprueba:

- Insertar el mismo id dos veces deja una sola fila (sin duplicados).
- Un favorito de un Pokémon inexistente es rechazado (integridad referencial).
- `watch()` vuelve a emitir cuando la tabla cambia (reactividad).

## Comandos

```
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter analyze
```
