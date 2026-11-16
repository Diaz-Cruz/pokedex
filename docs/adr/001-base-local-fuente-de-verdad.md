# ADR-001: La base local es la única fuente de verdad

## Estado

Aceptado.

## Contexto

La app debe funcionar sin conexión. Los datos vienen de PokeAPI por GraphQL, un servicio con un límite de 100 peticiones por hora por IP y caídas programadas. La interfaz necesita un solo lugar del que leer, y ese lugar tiene que seguir disponible cuando no hay red.

El cliente GraphQL trae su propia caché. Si se usara junto a una base local habría dos copias de los mismos datos y no estaría claro cuál manda.

## Decisión

Drift (SQLite) es la única fuente observable. La interfaz lee siempre de la base local mediante streams y nunca de la red.

El cliente GraphQL se configura con `FetchPolicy.noCache`: solo transporta. Lo que llega de PokeAPI se valida, se guarda en Drift y desde ahí llega a la pantalla.

## Alternativas

- **Caché normalizada de `graphql_flutter`.** Menos código, pero es una caché de respuestas, no un modelo de datos: no tiene claves foráneas, índices ni migraciones, y no permite consultar por tipo o generación sin red. Además ataría los widgets al paquete GraphQL.
- **Hive.** Rápido y simple, pero es clave-valor. Las relaciones (Pokémon y tipos, favoritos) y las transacciones habría que hacerlas a mano.
- **Isar.** Tiene consultas e índices, pero su mantenimiento es incierto y no es SQL, lo que complica inspeccionar la base durante la demostración.

## Consecuencias

A favor:

- La app arranca y muestra datos sin red.
- Una sola fuente de lectura; la pantalla se actualiza sola cuando el sync escribe.
- Integridad garantizada por el esquema: claves primarias, foráneas y transacciones.
- La base se puede inspeccionar con SQL.

En contra:

- Más código: DTOs, mapeadores y un coordinador de sincronización.
- Los datos pueden estar desactualizados hasta 24 horas, que es la vigencia definida.
- Cambiar el esquema exige una migración.
