import 'dart:developer' as developer;

class DependencyAuditService {
  static const Set<String> allowedDependencies = {
    'flutter',
    'isar',
    'http',
    'supabase_flutter',
    'flutter_riverpod',
    'go_router',
    'flutter_secure_storage',
    'image_picker',
    'permission_handler',
    'connectivity_plus',
  };

  static bool verifyDependencies(List<String> packagesUsed) {
    for (final pkg in packagesUsed) {
      if (!allowedDependencies.contains(pkg)) {
        developer.log('Package $pkg is not in the whitelist.', name: 'DependencyAudit');
        return false;
      }
    }
    return true;
  }
}
