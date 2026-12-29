import 'package:isar/isar.dart';

part 'report_history_collection.g.dart';

@collection
class ReportHistoryCollection {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  String uuid = '';

  String reportName = '';
  String reportType = '';
  String exportFormat = '';
  String filePath = '';
  int fileSize = 0;
  int pageCount = 0;

  @Index()
  DateTime createdAt = DateTime.now();

  DateTime updatedAt = DateTime.now();
  String status = 'Available';
  String template = 'Standard';
  String filtersJson = '{}';

  @Index()
  String ownerId = '';

  String syncStatus = 'local';
}
