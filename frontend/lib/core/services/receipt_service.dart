import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/transactions/data/datasources/remote/receipt_storage_service.dart';

class ReceiptService {
  final ImagePicker _picker = ImagePicker();

  Future<File?> pickReceipt(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );
    if (pickedFile == null) return null;
    return File(pickedFile.path);
  }

  Future<String> saveReceiptLocally(File file) async {
    final dir = await getApplicationDocumentsDirectory();
    final extension = p.extension(file.path);
    final fileName = '${const Uuid().v4()}$extension';
    final receiptsDir = Directory('${dir.path}/receipts');
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }
    final localPath = '${receiptsDir.path}/$fileName';
    await file.copy(localPath);
    return localPath;
  }

  Future<String?> uploadReceipt(File file) async {
    final client = BackendConfigService.clientOrNull;
    final userId = client?.currentUser?.id;
    if (client == null || userId == null) return null;

    try {
      final storage = ReceiptStorageService(client);
      return await storage.uploadReceipt(
        file: file,
        userId: userId,
        accountId: 'general',
        date: DateTime.now(),
        transactionUuid: const Uuid().v4(),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error uploading receipt to backend: $e');
      }
      return null;
    }
  }
}
