import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;

/// Rota la foto 90° en sentido horario y la guarda en el mismo archivo.
/// Devuelve false si el formato no se pudo leer.
Future<bool> rotarImagen(String path) async {
  final ok = await compute(_rotar, path);
  if (ok) {
    // Que todas las pantallas vuelvan a leer la foto del disco.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  }
  return ok;
}

bool _rotar(String path) {
  final archivo = File(path);
  final original = img.decodeImage(archivo.readAsBytesSync());
  if (original == null) return false;
  // Aplicar primero la orientación EXIF para que "derecha" sea la que se ve.
  final derecha = img.bakeOrientation(original);
  final rotada = img.copyRotate(derecha, angle: 90);
  archivo.writeAsBytesSync(img.encodeJpg(rotada, quality: 90));
  return true;
}
