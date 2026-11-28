class AppInformationEntity {
  final String appName;
  final String packageName;
  final String version;
  final String buildNumber;
  final String releaseChannel; // Stable, Beta, Alpha
  final String environment;    // Production, Staging, Development
  final DateTime buildDate;
  final String minimumSupportedVersion;

  const AppInformationEntity({
    required this.appName,
    required this.packageName,
    required this.version,
    required this.buildNumber,
    this.releaseChannel = 'Stable',
    this.environment = 'Production',
    required this.buildDate,
    this.minimumSupportedVersion = '1.0.0',
  });

  AppInformationEntity copyWith({
    String? appName,
    String? packageName,
    String? version,
    String? buildNumber,
    String? releaseChannel,
    String? environment,
    DateTime? buildDate,
    String? minimumSupportedVersion,
  }) {
    return AppInformationEntity(
      appName: appName ?? this.appName,
      packageName: packageName ?? this.packageName,
      version: version ?? this.version,
      buildNumber: buildNumber ?? this.buildNumber,
      releaseChannel: releaseChannel ?? this.releaseChannel,
      environment: environment ?? this.environment,
      buildDate: buildDate ?? this.buildDate,
      minimumSupportedVersion: minimumSupportedVersion ?? this.minimumSupportedVersion,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppInformationEntity &&
        other.appName == appName &&
        other.packageName == packageName &&
        other.version == version &&
        other.buildNumber == buildNumber &&
        other.releaseChannel == releaseChannel &&
        other.environment == environment &&
        other.buildDate == buildDate &&
        other.minimumSupportedVersion == minimumSupportedVersion;
  }

  @override
  int get hashCode => Object.hash(
        appName,
        packageName,
        version,
        buildNumber,
        releaseChannel,
        environment,
        buildDate,
        minimumSupportedVersion,
      );
}
