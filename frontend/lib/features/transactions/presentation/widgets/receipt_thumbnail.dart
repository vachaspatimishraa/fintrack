import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fintrack/features/transactions/domain/entities/receipt_entity.dart';
import 'package:fintrack/features/transactions/presentation/screens/receipt_preview_screen.dart';

class ReceiptThumbnail extends StatelessWidget {
  final ReceiptEntity receipt;
  final VoidCallback? onDeleted;

  const ReceiptThumbnail({super.key, required this.receipt, this.onDeleted});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final file = File(receipt.localPath);
    final ImageProvider? baseProvider = file.existsSync()
        ? FileImage(file)
        : (receipt.cloudUrl != null
            ? NetworkImage(receipt.cloudUrl!)
            : null);
    final ImageProvider? imageProvider = baseProvider != null
        ? ResizeImage(baseProvider, width: 240, height: 240, allowUpscaling: false)
        : null;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReceiptPreviewScreen(receipt: receipt),
          ),
        ).then((wasDeleted) {
          if (wasDeleted == true && onDeleted != null) {
            onDeleted!();
          }
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 80,
          height: 80,
          color: colorScheme.surfaceContainerHighest,
          child: imageProvider != null
              ? Image(
                  image: imageProvider,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Icon(Icons.broken_image, color: colorScheme.onSurfaceVariant),
                  ),
                )
              : Center(
                  child: Icon(Icons.attach_file, color: colorScheme.onSurfaceVariant),
                ),
        ),
      ),
    );
  }
}
