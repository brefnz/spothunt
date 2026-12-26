import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String bucketName = 'spothunt-images';

  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  // Upload satu gambar
  Future<String> uploadImage({
    required XFile imageFile,
    required String spotId,
  }) async {
    try {
      final fileExtension = imageFile.name.contains('.')
          ? imageFile.name.split('.').last.toLowerCase()
          : 'jpg';

      final fileName =
          '${DateTime.now().microsecondsSinceEpoch}.$fileExtension';

      final filePath = '$spotId/$fileName';

      final imageBytes = await imageFile.readAsBytes();

      await _supabase.storage
          .from(bucketName)
          .uploadBinary(
            filePath,
            imageBytes,
            fileOptions: FileOptions(
              upsert: false,
              contentType: _getContentType(fileExtension),
            ),
          );

      return _supabase.storage.from(bucketName).getPublicUrl(filePath);
    } catch (e) {
      throw Exception('Gagal mengunggah gambar: $e');
    }
  }

  // Upload beberapa gambar
  Future<List<String>> uploadMultipleImages({
    required List<XFile> imageFiles,
    required String spotId,
  }) async {
    final imageUrls = <String>[];

    for (final imageFile in imageFiles) {
      final imageUrl = await uploadImage(imageFile: imageFile, spotId: spotId);

      imageUrls.add(imageUrl);
    }

    return imageUrls;
  }

  // Menghapus satu gambar
  Future<void> deleteImage(String imageUrl) async {
    // Foto data contoh ada di assets, tidak ada di Supabase.
    if (imageUrl.startsWith('assets/')) return;

    try {
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments;

      final bucketIndex = pathSegments.indexOf(bucketName);

      if (bucketIndex == -1) {
        throw Exception('URL gambar tidak valid.');
      }

      final filePath = pathSegments.skip(bucketIndex + 1).join('/');

      await _supabase.storage.from(bucketName).remove([filePath]);
    } catch (e) {
      throw Exception('Gagal menghapus gambar: $e');
    }
  }

  // Menghapus semua gambar milik satu spot
  Future<void> deleteSpotImages(String spotId) async {
    try {
      final files = await _supabase.storage.from(bucketName).list(path: spotId);

      if (files.isEmpty) return;

      final filePaths = files.map((file) => '$spotId/${file.name}').toList();

      await _supabase.storage.from(bucketName).remove(filePaths);
    } catch (e) {
      throw Exception('Gagal menghapus gambar spot: $e');
    }
  }
}
