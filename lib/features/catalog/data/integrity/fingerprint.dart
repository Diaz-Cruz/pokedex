import 'dart:convert';

import 'package:crypto/crypto.dart';

// Huella SHA-256 de un contenido ya puesto en forma canónica (listas en un
// orden fijo).
String fingerprint(Object canonical) =>
    sha256.convert(utf8.encode(jsonEncode(canonical))).toString();
