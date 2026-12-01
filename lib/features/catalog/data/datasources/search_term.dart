// Lleva lo que escribe el usuario al formato de los nombres de la API:
// "Mr. Mime" → "mr-mime"; "  PIKA " → "pika".
// De paso elimina % y _, que en LIKE son comodines.
String normalizeSearch(String input) => input
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'\s+'), '-')
    .replaceAll(RegExp(r'[^a-z0-9\-]'), '');
