import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ficha_service.dart';

/// Escolhe uma imagem do aparelho e a envia para o Supabase Storage.
/// Devolve a URL pública (é ela que a ficha guarda).
class ImagemService {
  static final ImagemService instance = ImagemService._interno();
  ImagemService._interno();

  SupabaseClient get _db => Supabase.instance.client;
  final _picker = ImagePicker();

  /// Abre o seletor de arquivos. Devolve null se o usuário cancelar.
  Future<String?> escolherEEnviar() async {
    // maxWidth/imageQuality reduzem o arquivo antes do envio (poupa seu 1 GB)
    final arq = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 75,
    );
    if (arq == null) return null;

    final bytes = await arq.readAsBytes();
    final nome = arq.name.toLowerCase();
    final tipo = nome.endsWith('.png')
        ? 'image/png'
        : nome.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    final ext = tipo == 'image/png'
        ? 'png'
        : tipo == 'image/webp'
        ? 'webp'
        : 'jpg';

    if (bytes.length > 512 * 1024) {
      throw const FichaException('Imagem maior que 500 KB.');
    }

    // Pasta = seu id; nome com data para nunca repetir (evita cache velho)
    final caminho =
        '${_db.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _db.storage
        .from('fichas')
        .uploadBinary(
          caminho,
          bytes,
          fileOptions: FileOptions(contentType: tipo),
        );
    return _db.storage.from('fichas').getPublicUrl(caminho);
  }
}
