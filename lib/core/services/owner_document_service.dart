import 'package:image_picker/image_picker.dart' show XFile;
import '../repositories/user_repository.dart';
import 'storage_service.dart';

export '../repositories/user_repository.dart' show OwnerDocumentType;

class OwnerDocumentService {
  final StorageService _storage;
  final UserRepository _userRepository;

  OwnerDocumentService({
    StorageService? storage,
    UserRepository? userRepository,
  }) : _storage = storage ?? StorageService(),
       _userRepository = userRepository ?? UserRepository();

  Future<String> uploadAndSave({
    required OwnerDocumentType type,
    required XFile file,
    required String uid,
  }) async {
    final url = await _storage.uploadImage(file: file, kind: ImageUploadKind.ownerDocument, userId: uid);
    try {
      await _userRepository.updateVerificationDocument(uid, type, url);
    } catch (_) {
      // The endpoint will keep it if the database write actually committed.
      await _storage.deleteFile(url);
      rethrow;
    }

    return url;
  }
}
