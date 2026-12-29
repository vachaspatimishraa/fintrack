import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

const String _envApiBaseUrl = String.fromEnvironment('ADMIN_API_BASE_URL');

const Color _slate950 = Color(0xFF0B1120);
const Color _slate900 = Color(0xFF111827);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate700 = Color(0xFF334155);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate50 = Color(0xFFF8FAFC);
const Color _accent = Color(0xFF14B8A6);
const Color _accentStrong = Color(0xFF098253);
const Color _accentInk = Color(0xFF042F2E);
const Color _danger = Color(0xFFEF4444);
const Color _ok = Color(0xFF22C55E);
const Color _warn = Color(0xFFF59E0B);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinTrackAdminApp());
}

class FinTrackAdminApp extends StatelessWidget {
  const FinTrackAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.dark,
      surface: _slate900,
      error: _danger,
    ).copyWith(
      primary: _accent,
      onPrimary: _accentInk,
      surface: _slate900,
      onSurface: _slate50,
      onSurfaceVariant: _slate400,
      outlineVariant: _slate700,
      surfaceContainerHighest: _slate800,
    );

    return MaterialApp(
      title: 'FinTrack Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: _slate950,
        appBarTheme: const AppBarTheme(
          backgroundColor: _slate900,
          foregroundColor: _slate50,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: _slate900,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: _slate700),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _slate800,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _slate700),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _slate700),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _accent, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: _accentInk,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _slate50,
            side: const BorderSide(color: _slate700),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: _accent,
          selectionColor: _accent.withValues(alpha: 0.25),
          selectionHandleColor: _accent,
        ),
      ),
      home: const _AdminRoot(),
    );
  }
}

class _AdminSession {
  final String apiBaseUrl;
  final String token;
  final String email;

  const _AdminSession({
    required this.apiBaseUrl,
    required this.token,
    required this.email,
  });
}

class _AdminApiException implements Exception {
  final int statusCode;
  final String message;

  const _AdminApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class _AdminApiClient {
  static const Duration _timeout = Duration(seconds: 20);
  final String baseUrl;
  final String? token;

  const _AdminApiClient({required this.baseUrl, this.token});

  String get _cleanBase => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> getJson(String path, {bool auth = true}) async {
    return _send('GET', path, auth: auth);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    return _send('POST', path, body: body, auth: auth);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _send('PATCH', path, body: body, auth: true);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    return _send('DELETE', path, auth: true);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    required bool auth,
  }) async {
    final uri = Uri.parse('$_cleanBase$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth && token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final encoded = body != null ? jsonEncode(body) : null;
    late http.Response res;
    try {
      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: headers).timeout(_timeout);
          break;
        case 'POST':
          res = await http.post(uri, headers: headers, body: encoded).timeout(_timeout);
          break;
        case 'PATCH':
          res = await http.patch(uri, headers: headers, body: encoded).timeout(_timeout);
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: headers).timeout(_timeout);
          break;
        default:
          throw ArgumentError('Unsupported method: $method');
      }
    } on TimeoutException {
      throw const _AdminApiException(504, 'Request timed out. Verify your backend URL and connection.');
    } catch (_) {
      throw const _AdminApiException(0, 'Unable to reach the FinTrack backend. Check the API URL and internet connection.');
    }

    Map<String, dynamic> decoded = {};
    if (res.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(res.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}
    }

    if (res.statusCode >= 400) {
      final msg = decoded['message']?.toString() ?? 'Request failed (HTTP ${res.statusCode}).';
      throw _AdminApiException(res.statusCode, msg);
    }
    return decoded;
  }
}

class _AdminRoot extends StatefulWidget {
  const _AdminRoot();

  @override
  State<_AdminRoot> createState() => _AdminRootState();
}

class _AdminRootState extends State<_AdminRoot> {
  static const _storage = FlutterSecureStorage();
  static const _kToken = 'admin_access_token';
  static const _kEmail = 'admin_email';
  static const _kApiUrl = 'admin_api_url';

  bool _booting = true;
  String _savedApiUrl = _envApiBaseUrl.trim();
  _AdminSession? _session;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final apiUrl = await _storage.read(key: _kApiUrl);
      final token = await _storage.read(key: _kToken);
      final email = await _storage.read(key: _kEmail);
      if (apiUrl != null && apiUrl.trim().isNotEmpty) {
        _savedApiUrl = apiUrl.trim();
      }
      if (token != null && token.isNotEmpty && email != null && _savedApiUrl.isNotEmpty) {
        _session = _AdminSession(
          apiBaseUrl: _savedApiUrl,
          token: token,
          email: email,
        );
      }
    } catch (_) {}
    if (mounted) setState(() => _booting = false);
  }

  Future<void> _saveSession(_AdminSession session) async {
    _savedApiUrl = session.apiBaseUrl;
    setState(() => _session = session);
    try {
      await _storage.write(key: _kApiUrl, value: session.apiBaseUrl);
      await _storage.write(key: _kToken, value: session.token);
      await _storage.write(key: _kEmail, value: session.email);
    } catch (_) {}
  }

  Future<void> _logout() async {
    setState(() => _session = null);
    try {
      await _storage.delete(key: _kToken);
      await _storage.delete(key: _kEmail);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_booting) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_session == null) {
      return _LoginScreen(
        initialApiUrl: _savedApiUrl,
        onSignedIn: _saveSession,
      );
    }
    return _AdminHomeScreen(
      session: _session!,
      onLogout: _logout,
    );
  }
}

class _LoginScreen extends StatefulWidget {
  final String initialApiUrl;
  final Future<void> Function(_AdminSession) onSignedIn;

  const _LoginScreen({
    required this.initialApiUrl,
    required this.onSignedIn,
  });

  @override
  State<_LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<_LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _apiController;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _apiController = TextEditingController(text: widget.initialApiUrl);
  }

  @override
  void dispose() {
    _apiController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final baseUrl = _apiController.text.trim().replaceAll(RegExp(r'/+$'), '');
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final client = _AdminApiClient(baseUrl: baseUrl);
      final data = await client.postJson(
        '/v1/admin/login',
        {'email': email, 'password': password},
        auth: false,
      );
      final token = data['accessToken']?.toString() ?? '';
      final adminEmail = (data['admin'] as Map?)?['email']?.toString() ?? email;
      if (token.isEmpty) {
        throw const _AdminApiException(500, 'Server did not return an admin access token.');
      }
      await widget.onSignedIn(_AdminSession(
        apiBaseUrl: baseUrl,
        token: token,
        email: adminEmail,
      ));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: const LinearGradient(
                                colors: [_accentStrong, _accent],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'FT',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'FinTrack Admin',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Sign in with your administrator credentials to manage users and monitor backend health.',
                          style: TextStyle(color: _slate400, fontSize: 14, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _apiController,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Backend API URL',
                            hintText: 'https://api.example.com',
                            prefixIcon: Icon(Icons.dns_outlined),
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty || !text.startsWith('http')) {
                              return 'Enter a valid http:// or https:// backend URL.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'Admin Email',
                            hintText: 'admin@example.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty || !text.contains('@')) {
                              return 'Enter a valid admin email address.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Enter your admin password.' : null,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _danger.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _danger.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: _accentInk),
                                )
                              : const Text(
                                  'Sign In',
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminHomeScreen extends StatefulWidget {
  final _AdminSession session;
  final Future<void> Function() onLogout;

  const _AdminHomeScreen({
    required this.session,
    required this.onLogout,
  });

  @override
  State<_AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<_AdminHomeScreen> {
  static const int _pageSize = 25;
  int _tabIndex = 0;

  late final _AdminApiClient _client;
  final _searchController = TextEditingController();
  Timer? _debounce;
  int _loadSeq = 0;

  bool _loadingUsers = true;
  String? _usersError;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _users = [];
  int _totalUsers = 0;
  int _offset = 0;

  bool _loadingHealth = false;
  String? _healthError;
  Map<String, dynamic> _live = {};
  Map<String, dynamic> _ready = {};
  Map<String, dynamic> _metrics = {};
  Map<String, dynamic> _jobs = {};

  @override
  void initState() {
    super.initState();
    _client = _AdminApiClient(baseUrl: widget.session.apiBaseUrl, token: widget.session.token);
    _loadUsers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleApiError(Object err, void Function(String) setErr) async {
    if (err is _AdminApiException && err.statusCode == 401) {
      await widget.onLogout();
      return;
    }
    if (mounted) setErr(err.toString());
  }

  Future<void> _loadUsers() async {
    final seq = ++_loadSeq;
    setState(() {
      _loadingUsers = true;
      _usersError = null;
    });
    try {
      final q = Uri.encodeQueryComponent(_searchController.text.trim());
      final results = await Future.wait([
        _client.getJson('/v1/admin/stats'),
        _client.getJson('/v1/admin/users?search=$q&limit=$_pageSize&offset=$_offset'),
      ]);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _stats = results[0];
        _users = ((results[1]['users'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _totalUsers = (results[1]['total'] as num?)?.toInt() ?? 0;
        _loadingUsers = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      await _handleApiError(e, (msg) {
        setState(() {
          _usersError = msg;
          _loadingUsers = false;
        });
      });
    }
  }

  Future<void> _loadHealth() async {
    setState(() {
      _loadingHealth = true;
      _healthError = null;
    });
    try {
      final results = await Future.wait([
        _client.getJson('/health', auth: false),
        _client.getJson('/health/ready', auth: false),
        _client.getJson('/health/metrics', auth: false),
        _client.getJson('/v1/admin/jobs'),
      ]);
      if (!mounted) return;
      setState(() {
        _live = results[0];
        _ready = results[1];
        _metrics = results[2];
        _jobs = results[3];
        _loadingHealth = false;
      });
    } catch (e) {
      if (!mounted) return;
      await _handleApiError(e, (msg) {
        setState(() {
          _healthError = msg;
          _loadingHealth = false;
        });
      });
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _offset = 0;
      _loadUsers();
    });
  }

  void _showMessage(String text, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? _danger : _slate800,
      ),
    );
  }

  Future<void> _openUserForm({Map<String, dynamic>? user}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _slate900,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _UserEditorSheet(
        client: _client,
        user: user,
        onUnauthorized: widget.onLogout,
      ),
    );
    if (saved == true) {
      _showMessage(user == null ? 'User created.' : 'User updated.');
      await _loadUsers();
    }
  }

  Future<void> _revokeSessions(Map<String, dynamic> user) async {
    final id = user['id']?.toString() ?? '';
    final label = user['email']?.toString() ?? user['displayName']?.toString() ?? id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _slate900,
        title: const Text('Revoke Sessions'),
        content: Text('Revoke all active refresh sessions for $label?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Revoke')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _client.postJson('/v1/admin/users/$id/revoke-sessions', {});
      _showMessage('Revoked sessions for $label.');
      await _loadUsers();
    } catch (e) {
      await _handleApiError(e, (msg) => _showMessage(msg, isError: true));
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final id = user['id']?.toString() ?? '';
    final label = user['email']?.toString() ?? user['displayName']?.toString() ?? id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _slate900,
        title: const Text('Delete User Permanently'),
        content: Text('Delete $label and all their cloud accounts, transactions, budgets, goals, and receipts?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _client.deleteJson('/v1/admin/users/$id');
      _showMessage('Deleted $label.');
      await _loadUsers();
    } catch (e) {
      await _handleApiError(e, (msg) => _showMessage(msg, isError: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('FinTrack Admin', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(
              widget.session.email,
              style: const TextStyle(fontSize: 12, color: _slate400),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _tabIndex == 0 ? _loadUsers : _loadHealth,
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: _tabIndex == 0 ? _buildUsersTab() : _buildHealthTab(),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              backgroundColor: _accent,
              foregroundColor: _accentInk,
              onPressed: () => _openUserForm(),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('New User', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: _slate900,
        indicatorColor: _accent.withValues(alpha: 0.2),
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() => _tabIndex = idx);
          if (idx == 0) {
            _loadUsers();
          } else {
            _loadHealth();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: _accent),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart, color: _accent),
            label: 'System Health',
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, Object value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(color: _slate400, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.4),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures(), FontFeature.slashedZero()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    final statItems = <(String, Object)>[
      ('Users', _stats['totalUsers'] ?? 0),
      ('Verified', _stats['verifiedEmails'] ?? 0),
      ('Google', _stats['googleUsers'] ?? 0),
      ('Wallets', _stats['totalAccounts'] ?? 0),
      ('Transactions', _stats['totalTransactions'] ?? 0),
      ('Budgets', _stats['totalBudgets'] ?? 0),
      ('Goals', _stats['totalGoals'] ?? 0),
    ];

    final start = _totalUsers == 0 ? 0 : _offset + 1;
    final end = (_offset + _pageSize).clamp(0, _totalUsers);

    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: statItems
                .map((item) => SizedBox(width: 152, child: _buildStatCard(item.$1, item.$2)))
                .toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search email, phone, name, or ID...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _debounce?.cancel();
                        _searchController.clear();
                        _offset = 0;
                        _loadUsers();
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          if (_usersError != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(_usersError!, style: const TextStyle(color: Color(0xFFFCA5A5))),
                    const SizedBox(height: 10),
                    OutlinedButton(onPressed: _loadUsers, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          else if (_loadingUsers)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_users.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  _searchController.text.trim().isEmpty
                      ? 'No users registered yet.'
                      : 'No users match "${_searchController.text.trim()}".',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _slate400),
                ),
              ),
            )
          else ...[
            for (final u in _users) ...[
              _buildUserCard(u),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing $start–$end of $_totalUsers',
                  style: const TextStyle(
                    color: _slate400,
                    fontSize: 13,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: _offset == 0
                          ? null
                          : () {
                              _offset = (_offset - _pageSize).clamp(0, _totalUsers);
                              _loadUsers();
                            },
                      child: const Text('Prev', maxLines: 1, softWrap: false),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _offset + _pageSize >= _totalUsers
                          ? null
                          : () {
                              _offset += _pageSize;
                              _loadUsers();
                            },
                      child: const Text('Next', maxLines: 1, softWrap: false),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> u) {
    final name = u['displayName']?.toString() ?? 'FinTrack User';
    final email = u['email']?.toString() ?? '—';
    final phone = u['phone']?.toString() ?? '—';
    final emailVerified = u['emailVerified'] == true;
    final hasGoogle = u['hasGoogle'] == true;
    final hasPassword = u['hasPassword'] == true;
    final sessions = (u['activeSessionsCount'] as num?)?.toInt() ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(email, style: const TextStyle(fontSize: 13, color: _slate400)),
                      if (phone != '—')
                        Text(phone, style: const TextStyle(fontSize: 12, color: _slate400)),
                    ],
                  ),
                ),
                Text(
                  '$sessions sess',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _accent,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill(emailVerified ? 'Verified' : 'Unverified', emailVerified ? _ok : _warn),
                if (hasGoogle) _pill('Google', _accent),
                if (hasPassword) _pill('Password', _accent),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${u['accountsCount'] ?? 0} wallets · ${u['transactionsCount'] ?? 0} tx · ${u['budgetsCount'] ?? 0} budgets · ${u['goalsCount'] ?? 0} goals',
              style: const TextStyle(
                fontSize: 12,
                color: _slate400,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openUserForm(user: u),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit', maxLines: 1, softWrap: false),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _revokeSessions(u),
                  child: const Text('Revoke', maxLines: 1, softWrap: false),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Delete User',
                  color: _danger,
                  onPressed: () => _deleteUser(u),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildHealthTab() {
    final cache = (_metrics['cache'] as Map?) ?? {};
    final routes = ((_metrics['routes'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final recentJobs = ((_jobs['recent'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return RefreshIndicator(
      onRefresh: _loadHealth,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_healthError != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(_healthError!, style: const TextStyle(color: Color(0xFFFCA5A5))),
                    const SizedBox(height: 10),
                    OutlinedButton(onPressed: _loadHealth, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          else if (_loadingHealth)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(width: 152, child: _buildStatCard('Service', _live['status'] ?? 'n/a')),
                SizedBox(width: 152, child: _buildStatCard('Ready', _ready['status'] ?? 'n/a')),
                SizedBox(width: 152, child: _buildStatCard('Cache', cache['mode'] ?? 'n/a')),
                SizedBox(width: 152, child: _buildStatCard('Circuit', cache['circuitState'] ?? 'n/a')),
                SizedBox(width: 152, child: _buildStatCard('Jobs Done', _jobs['completed'] ?? 0)),
                SizedBox(width: 152, child: _buildStatCard('Jobs Failed', _jobs['failed'] ?? 0)),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Route Latency (p50 / p95 / p99)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (routes.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No latency samples yet.', style: TextStyle(color: _slate400))))
            else
              for (final r in routes) ...[
                Card(
                  child: ListTile(
                    title: Text(r['route']?.toString() ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      'count: ${r['count']} · p50: ${r['p50Ms']}ms · p95: ${r['p95Ms']}ms · p99: ${r['p99Ms']}ms',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _slate400,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 16),
            const Text('Recent Background Jobs', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (recentJobs.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No background jobs queued yet.', style: TextStyle(color: _slate400))))
            else
              for (final j in recentJobs.reversed) ...[
                Card(
                  child: ListTile(
                    title: Text(j['name']?.toString() ?? 'job', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      'status: ${j['status']} · attempts: ${j['attempts']}/${j['maxRetries']}',
                      style: const TextStyle(fontSize: 12, color: _slate400),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ],
      ),
    );
  }
}

class _UserEditorSheet extends StatefulWidget {
  final _AdminApiClient client;
  final Map<String, dynamic>? user;
  final Future<void> Function() onUnauthorized;

  const _UserEditorSheet({
    required this.client,
    required this.user,
    required this.onUnauthorized,
  });

  @override
  State<_UserEditorSheet> createState() => _UserEditorSheetState();
}

class _UserEditorSheetState extends State<_UserEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _passwordController = TextEditingController();
  late bool _emailVerified;
  late bool _phoneVerified;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _nameController = TextEditingController(text: u?['displayName']?.toString() ?? 'FinTrack User');
    _emailController = TextEditingController(text: u?['email']?.toString() ?? '');
    _phoneController = TextEditingController(text: u?['phone']?.toString() ?? '');
    _emailVerified = u == null ? true : u['emailVerified'] == true;
    _phoneVerified = u == null ? false : u['phoneVerified'] == true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'displayName': _nameController.text.trim(),
      'email': _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      'phone': _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      'emailVerified': _emailVerified,
      'phoneVerified': _phoneVerified,
    };
    if (_passwordController.text.isNotEmpty) {
      payload['password'] = _passwordController.text;
    }

    try {
      final id = widget.user?['id']?.toString();
      if (id != null && id.isNotEmpty) {
        await widget.client.patchJson('/v1/admin/users/$id', payload);
      } else {
        await widget.client.postJson('/v1/admin/users', payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (e is _AdminApiException && e.statusCode == 401) {
        if (mounted) Navigator.pop(context, false);
        await widget.onUnauthorized();
        return;
      }
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + inset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.user == null ? 'Create User' : 'Edit User',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Display Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Display name is required.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone (E.164)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password (optional, min 8 chars)'),
                validator: (v) => (v != null && v.isNotEmpty && v.length < 8)
                    ? 'Password must be at least 8 characters.'
                    : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _emailVerified,
                onChanged: (v) => setState(() => _emailVerified = v ?? false),
                title: const Text('Email Verified'),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              CheckboxListTile(
                value: _phoneVerified,
                onChanged: (v) => setState(() => _phoneVerified = v ?? false),
                title: const Text('Phone Verified'),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13)),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _accentInk),
                      )
                    : const Text('Save', maxLines: 1, softWrap: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
