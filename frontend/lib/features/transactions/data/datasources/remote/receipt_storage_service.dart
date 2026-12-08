import 'dart:io';
import 'package:fintrack/core/network/api_client.dart';

class ReceiptStorageService {
  final FinTrackApiClient? _apiClient;

  ReceiptStorageService(this._apiClient);

  Future<String?> uploadReceipt({
    required File file,
    required String userId,
    required String accountId,
    required DateTime date,
    required String transactionUuid,
  }) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return null;
    try {
      final year = date.year.toString();
      final month = _getMonthName(date.month);
      final isPng = file.path.toLowerCase().endsWith('.png');
      final ext = isPng ? 'png' : 'jpg';
      final contentType = isPng ? 'image/png' : 'image/jpeg';

      final presign = await client.postJson(
        '/v1/receipts/presign-upload',
        body: {
          'accountId': accountId,
          'year': year,
          'month': month,
          'transactionUuid': transactionUuid,
          'ext': ext,
        },
      );

      final uploadUrl = presign['uploadUrl'] as String?;
      final downloadUrl = presign['downloadUrl'] as String?;
      if (uploadUrl == null || downloadUrl == null) return null;

      final bytes = await file.readAsBytes();
      await client.uploadBytes(
        uploadUrl,
        bytes: bytes,
        contentType: contentType,
      );

      return downloadUrl;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteReceipt(String cloudUrl) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      final trimmed = cloudUrl.trim();
      String? key;
      if (trimmed.startsWith('receipt-key://')) {
        key = trimmed.substring('receipt-key://'.length);
      } else {
        final uri = Uri.parse(trimmed);
        key = uri.queryParameters['key'] ??
            (uri.pathSegments.contains('receipts')
                ? uri.pathSegments.sublist(uri.pathSegments.indexOf('receipts') + 1).join('/')
                : null);
      }
      if (key != null && key.isNotEmpty) {
        await client.deleteJson('/v1/receipts', query: {'key': key});
      }
    } catch (_) {}
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
