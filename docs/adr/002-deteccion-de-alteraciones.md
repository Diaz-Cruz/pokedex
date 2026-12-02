# ADR-002: Detección de alteraciones por huella

## Estado

Aceptado.

## Contexto

Los datos del catálogo y del detalle son una copia de lo que dice PokeAPI. Si alguien modifica esa copia en la base local (OF-19), la app debe notarlo y restaurarla, y debe comprobarlo a menudo: al iniciar, al recuperar la conexión, al abrir un detalle y periódicamente mientras el servicio está disponible (OF-20). Los datos del usuario, como los favoritos, no deben verse afectados (OF-21).

PokeAPI limita a 100 peticiones por hora por IP. Una comprobación que gaste una petición cada vez no puede repetirse cada pocos minutos.

## Decisión

Cada recurso sincronizable (`catalog` y cada `pokemon:<id>`) guarda en su fila de `sync_metadata` una huella SHA-256 de su contenido (`content_hash`).

- La huella se calcula **leyendo de la base**, justo después de cada escritura verificada (un sync completo del catálogo, la descarga de un detalle), sobre una forma canónica con orden fijo.
- **Comprobar** es volver a calcularla con lo que hay ahora en la base y compararla con la guardada. No usa la red.
- **Restaurar** es un sync forzado de ese recurso: un upsert de lo que diga PokeAPI. Prevalece siempre el dato remoto; no se combina nada. Al terminar se guarda la huella nueva.
- Se comprueban primero los detalles y después el catálogo: restaurar un detalle reescribe también la fila de ese Pokémon, y con eso la huella del catálogo suele volver a coincidir sin resincronizarlo entero.

Qué entra en la huella:

| Recurso | Contenido |
| --- | --- |
| `catalog` | De cada forma por defecto: id, nombre, generación, total de estadísticas y tipos |
| `pokemon:<id>` | Nombre, especie, altura, peso, imagen shiny, generación, total, grupos huevo, juegos, cadena evolutiva, tipos, estadísticas, habilidades, nodos de evolución y movimientos |

No entran los favoritos ni ningún otro dato del usuario: no tienen equivalente en PokeAPI. Tampoco `updated_at`, que cambia en cada sync, ni `sprite_url`, que escriben tanto el catálogo como el detalle.

## Alternativas

- **Comparar campo a campo contra PokeAPI en cada comprobación.** Correcto, pero gasta una petición por recurso y por comprobación. Con una decena de detalles descargados y una comprobación cada 2 minutos, el límite de 100 por hora se agota solo.
- **Sobrescribir siempre.** Igual de caro, y además no detecta nada: no se sabría si hubo una alteración.
- **Huella calculada sobre la respuesta de la API.** La respuesta y la base no tienen la misma forma: la base elimina movimientos repetidos y no garantiza el mismo orden. Compararlas daría alteraciones falsas. Usando la misma función sobre datos leídos de la base las dos veces, solo un cambio real en la base produce una diferencia.
- **Triggers de SQLite que registren cada cambio.** Detectan la escritura en el momento, pero quien puede modificar una fila también puede borrar el trigger o su registro, y habría que distinguir las escrituras legítimas del sync.

## Consecuencias

A favor:

- Comprobar es local y barato, así que puede hacerse con frecuencia. Solo restaurar gasta peticiones, y solo las del recurso alterado.
- Detecta cambios en campos y en relaciones (un tipo borrado, una estadística cambiada), no solo en la fila principal.
- Los datos del usuario quedan fuera por diseño, tanto de la detección como de la restauración.

En contra:

- La huella protege contra cambios **locales**. Un cambio hecho por PokeAPI en origen no se detecta con ella: se recoge con la vigencia de 24 horas o con un sync manual.
- Quien altere el dato y además recalcule y sustituya la huella no sería detectado. Queda fuera del alcance: el requisito es reaccionar a datos modificados, no proteger la base frente a un atacante con acceso completo al dispositivo.
- Una fila añadida a mano en `pokemon` se detecta (la huella cambia), pero la restauración es un upsert y no la borra; tras resincronizar, la huella nueva la incluye.
- Los datos guardados antes de existir la huella no tienen con qué compararse: se restauran una vez, al coste de una petición por detalle descargado.
- Si la restauración falla (sin red, API caída), los datos alterados siguen visibles hasta la siguiente comprobación con el servicio disponible.
