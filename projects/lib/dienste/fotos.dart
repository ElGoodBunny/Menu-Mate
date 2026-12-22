import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Fotos holen und so verkleinern, dass sie keinen Aufnahmeort mehr verraten.
class Fotos {
  final _picker = ImagePicker();

  static const _kante = 2000;

  Future<Uint8List?> kamera() async {
    final foto = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    return foto?.readAsBytes();
  }

  Future<List<Uint8List>> mediathek() async {
    final fotos = await _picker.pickMultiImage(
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    return [for (final f in fotos) await f.readAsBytes()];
  }

  /// Android beendet die App manchmal, während die Kamera offen ist. Das Foto
  /// wartet dann hier auf den nächsten Start.
  Future<List<Uint8List>> verlorene() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return [];
    final antwort = await _picker.retrieveLostData();
    return [
      for (final f in antwort.files ?? const <XFile>[]) await f.readAsBytes(),
    ];
  }

  /// `null`, wenn sich das Bild nicht öffnen lässt.
  static Future<Uint8List?> vorbereiten(Uint8List roh) =>
      compute(bereiteVor, roh);

  @visibleForTesting
  static Uint8List? bereiteVor(Uint8List roh) {
    final gelesen = img.decodeImage(roh);
    if (gelesen == null) return null;
    var bild = img.bakeOrientation(gelesen);
    if (bild.width > _kante || bild.height > _kante) {
      bild = bild.width >= bild.height
          ? img.copyResize(
              bild,
              width: _kante,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              bild,
              height: _kante,
              interpolation: img.Interpolation.average,
            );
    }
    // Aufnahmeort, Zeit und Kameradaten bleiben auf dem Gerät.
    bild.exif = img.ExifData();
    return img.encodeJpg(bild, quality: 85);
  }
}
