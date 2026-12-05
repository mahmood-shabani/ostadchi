import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Upload and retrieval helpers for public worker portfolios and private
/// project attachments. Image files are kept in Storage, never in Postgres.
class MediaStorageService {
  SupabaseClient get _client => Supabase.instance.client;

  static const int maxWorkerPortfolioImages = 12;
  static const int maxProjectImages = 5;
  static const int maxImageBytes = 512 * 1024;

  static const Set<String> _allowedMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  String _extensionFor(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }

  Future<List<Map<String, String>>> getWorkerPortfolioImages(
    String workerUserId,
  ) async {
    final files = await _client.storage.from('worker-portfolio').list(
      path: workerUserId,
      searchOptions: const SearchOptions(limit: maxWorkerPortfolioImages),
    );
    final images = <Map<String, String>>[];
    for (final file in files) {
      final path = '$workerUserId/${file.name}';
      final url = await _client.storage
          .from('worker-portfolio')
          .createSignedUrl(path, 3600);
      images.add({'path': path, 'url': url});
    }
    return images;
  }

  Future<List<Map<String, String>>> getMyProjectImages(
    String projectId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final folder = '$projectId/${user.id}';
    final files = await _client.storage.from('project-images').list(
      path: folder,
      searchOptions: const SearchOptions(limit: maxProjectImages),
    );
    final images = <Map<String, String>>[];
    for (final file in files) {
      final path = '$folder/${file.name}';
      final url = await _client.storage
          .from('project-images')
          .createSignedUrl(path, 3600);
      images.add({'path': path, 'url': url});
    }
    return images;
  }

  Future<void> addWorkerPortfolioImages(List<XFile> images) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('برای بارگذاری تصویر ابتدا وارد حساب شوید.');
    }

    final current = await _client.storage.from('worker-portfolio').list(
      path: user.id,
      searchOptions: const SearchOptions(limit: maxWorkerPortfolioImages),
    );
    if (current.length + images.length > maxWorkerPortfolioImages) {
      throw StateError('حداکثر ۱۲ تصویر نمونه‌کار قابل ثبت است.');
    }

    final uploadedPaths = <String>[];
    try {
      for (var index = 0; index < images.length; index++) {
        final image = images[index];
        final mimeType = image.mimeType ?? 'image/jpeg';
        if (!_allowedMimeTypes.contains(mimeType)) {
          throw StateError('فقط تصاویر JPG، PNG و WEBP پذیرفته می‌شوند.');
        }
        final bytes = await image.readAsBytes();
        if (bytes.length > maxImageBytes) {
          throw StateError('حجم هر تصویر باید حداکثر ۵۱۲ کیلوبایت باشد. تصویر را کوچک‌تر انتخاب کنید.');
        }

        final path =
            '${user.id}/portfolio_${DateTime.now().microsecondsSinceEpoch}_$index.${_extensionFor(mimeType)}';
        await _client.storage.from('worker-portfolio').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
        uploadedPaths.add(path);
      }
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        await _client.storage.from('worker-portfolio').remove(uploadedPaths);
      }
      rethrow;
    }
  }

  Future<void> removeWorkerPortfolioImage(String path) async {
    await _client.storage.from('worker-portfolio').remove([path]);
  }

  Future<void> uploadProjectImages(
    String projectId,
    List<XFile> images,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('برای بارگذاری تصویر ابتدا وارد حساب شوید.');
    }
    if (images.length > maxProjectImages) {
      throw StateError('حداکثر ۵ تصویر برای هر پروژه مجاز است.');
    }

    final uploadedPaths = <String>[];
    try {
      for (var index = 0; index < images.length; index++) {
        final image = images[index];
        final mimeType = image.mimeType ?? 'image/jpeg';
        if (!_allowedMimeTypes.contains(mimeType)) {
          throw StateError('فقط تصاویر JPG، PNG و WEBP پذیرفته می‌شوند.');
        }
        final bytes = await image.readAsBytes();
        if (bytes.length > maxImageBytes) {
          throw StateError('حجم هر تصویر باید حداکثر ۵۱۲ کیلوبایت باشد. تصویر را کوچک‌تر انتخاب کنید.');
        }

        final path =
            '$projectId/${user.id}/project_${DateTime.now().microsecondsSinceEpoch}_$index.${_extensionFor(mimeType)}';
        await _client.storage.from('project-images').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
        uploadedPaths.add(path);
      }
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        await _client.storage.from('project-images').remove(uploadedPaths);
      }
      rethrow;
    }
  }
}
