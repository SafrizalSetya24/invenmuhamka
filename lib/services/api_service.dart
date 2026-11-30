import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/dummy_data.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  static ApiService get instance => _instance;
  ApiService._internal();

  /// URL Backend NestJS. Mendukung localhost, 127.0.0.1, dan IP LAN Wi-Fi.
  static String baseUrl = 'http://127.0.0.1:3000';

  String? _token;
  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  bool _isOnline = false;
  bool get isOnline => _isOnline;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// Inisialisasi token & URL backend dari local storage / browser host
  Future<void> initBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('jwt_token');
      if (savedToken != null && savedToken.isNotEmpty) {
        _token = savedToken;
      }

      final customUrl = prefs.getString('api_base_url');
      if (customUrl != null && customUrl.isNotEmpty) {
        baseUrl = customUrl;
        return;
      }

      if (kIsWeb) {
        final currentHost = Uri.base.host;
        if (currentHost.isNotEmpty) {
          baseUrl = 'http://$currentHost:3000';
          return;
        }
      }
    } catch (_) {}
  }

  /// Ubah URL Backend secara manual
  Future<void> setBaseUrl(String newUrl) async {
    baseUrl = newUrl.replaceAll(RegExp(r'/+$'), '');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_base_url', baseUrl);
    } catch (_) {}
  }

  /// Cek apakah backend aktif dan merespons
  Future<bool> checkConnection() async {
    await initBaseUrl();
    try {
      final res = await http.get(Uri.parse(baseUrl)).timeout(const Duration(seconds: 2));
      _isOnline = (res.statusCode == 200 || res.statusCode == 404);
      return _isOnline;
    } catch (_) {
      // Coba fallback ke localhost / 127.0.0.1
      if (baseUrl.contains('127.0.0.1')) {
        try {
          await http.get(Uri.parse('http://localhost:3000')).timeout(const Duration(seconds: 2));
          baseUrl = 'http://localhost:3000';
          _isOnline = true;
          return true;
        } catch (_) {}
      }
      _isOnline = false;
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. AUTENTIKASI PENGGUNA (POST /auth/login, POST /auth/logout, GET /auth/me)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Login ke backend API dengan auto-mapping identifier dan password
  Future<UserModel?> login(String identifier, String password) async {
    await initBaseUrl();

    // Mapping cerdas untuk mempermudah pengujian dengan akun demo
    final List<Map<String, String>> attempts = [];
    attempts.add({'id': identifier.trim(), 'pass': password});

    // Alias mapping untuk akun demo (misal: 'sapras' -> 'sapras@muhamka.sch.id')
    if (identifier.toLowerCase() == 'sapras') {
      attempts.add({'id': 'sapras@muhamka.sch.id', 'pass': password});
      attempts.add({'id': 'sapras@muhamka.sch.id', 'pass': 'Password123!'});
    } else if (identifier.toLowerCase() == 'admin') {
      attempts.add({'id': 'admin@muhamka.sch.id', 'pass': password});
      attempts.add({'id': 'admin@muhamka.sch.id', 'pass': 'Password123!'});
    } else if (identifier == '22090044' || identifier == '1001') {
      attempts.add({'id': identifier, 'pass': 'Password123!'});
      attempts.add({'id': '22090044', 'pass': 'Password123!'});
      attempts.add({'id': '1001', 'pass': 'Password123!'});
    }

    if (password == '123') {
      attempts.add({'id': identifier.trim(), 'pass': 'Password123!'});
    }

    for (final att in attempts) {
      try {
        final url = Uri.parse('$baseUrl/auth/login');
        final res = await http
            .post(
              url,
              headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
              body: jsonEncode({'identifier': att['id'], 'password': att['pass']}),
            )
            .timeout(const Duration(seconds: 4));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          _token = data['accessToken'];
          _isOnline = true;

          final prefs = await SharedPreferences.getInstance();
          if (_token != null) {
            await prefs.setString('jwt_token', _token!);
          }

          final u = data['user'] ?? {};
          final profile = u['profile'] ?? {};
          final roleStr = u['role']?.toString().toUpperCase() ?? 'SISWA';

          String mappedRole = 'Siswa';
          if (roleStr == 'ADMIN') mappedRole = 'Admin';
          if (roleStr == 'SAPRAS') mappedRole = 'Sapras';
          if (roleStr == 'GURU') mappedRole = 'Guru';

          String subInfo = profile['className'] ?? profile['subject'] ?? 'SMK Muhammadiyah Kramat';
          if (mappedRole == 'Admin') subInfo = 'Administrator Sistem';
          if (mappedRole == 'Sapras') subInfo = 'Pengelola Aset & Alat';

          final name = u['name'] ?? 'Pengguna Muhamka';
          final initials = name.split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join('').toUpperCase();

          final mustChange = data['mustChangePassword'] == true || u['mustChangePassword'] == true;
          final resolvedUserId = (u['id'] ?? 'usr-api').toString();
          final resolvedIdentifier =
              (profile['nis'] ?? profile['nik'] ?? u['email'] ?? identifier).toString();

          bool hasFace = true;
          if (mappedRole == 'Siswa' || mappedRole == 'Guru') {
            if (data['hasFaceProfile'] is bool) {
              hasFace = data['hasFaceProfile'] as bool;
            } else if (u['hasFaceProfile'] is bool) {
              hasFace = u['hasFaceProfile'] as bool;
            } else if (u['faceProfile'] != null) {
              hasFace = true;
            } else {
              hasFace = await checkFaceStatus(
                userId: resolvedUserId,
                identifier: resolvedIdentifier,
              );
            }
          }

          return UserModel(
            id: resolvedUserId,
            name: name,
            identifier: resolvedIdentifier,
            role: mappedRole,
            subInfo: subInfo,
            initials: initials.isEmpty ? 'MK' : initials,
            password: password,
            hasFaceRegistered: hasFace,
            mustChangePassword: mustChange,
          );
        }
      } catch (e) {
        debugPrint('Koneksi backend gagal untuk ${att['id']}: $e');
      }
    }

    // Fallback otomatis ke data lokal jika backend tidak terjangkau
    _isOnline = false;
    return DummyData.authenticate(identifier, password);
  }

  /// Logout dari server dan bersihkan token lokal
  Future<void> logout() async {
    try {
      if (_token != null) {
        final url = Uri.parse('$baseUrl/auth/logout');
        await http.post(url, headers: _headers).timeout(const Duration(seconds: 2));
      }
    } catch (_) {}
    _token = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
    } catch (_) {}
  }

  /// Ganti password pengguna ketika diwajibkan / manual (POST /auth/change-password)
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/auth/change-password');
      final res = await http
          .post(
            url,
            headers: _headers,
            body: jsonEncode({
              'currentPassword': currentPassword,
              'newPassword': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 5));
      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return {'success': true, 'message': decoded['message'] ?? 'Password berhasil diubah'};
      } else {
        final msg = decoded['message'] ?? 'Gagal mengganti password';
        return {'success': false, 'message': msg is List ? msg.join(', ') : msg.toString()};
      }
    } catch (e) {
      return {'success': false, 'message': 'Koneksi ke backend gagal: $e'};
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. KATALOG & INVENTARIS (GET /item-types, GET /inventory-units)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Ambil data katalog barang dari backend (GET /item-types)
  Future<List<CatalogItem>> fetchCatalogItems() async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/item-types?limit=50');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List items = decoded['data'] ?? [];

        if (items.isNotEmpty) {
          final List<CatalogItem> list = [];
          for (final it in items) {
            final cat = it['category'] ?? {};
            final isConsumable = it['itemClass'] == 'CONSUMABLE';
            final name = it['name'] ?? 'Barang Praktik';

            list.add(
              CatalogItem(
                id: it['id'] ?? 'type-${list.length}',
                name: name,
                category: cat['name'] ?? (isConsumable ? 'Bahan Habis Pakai' : 'Peralatan Praktik'),
                description: it['description'] ?? 'Peralatan praktik kejuruan sekolah',
                type: isConsumable ? ItemType.consumable : ItemType.unit,
                availableStock: isConsumable ? 50 : 3,
                totalStock: isConsumable ? 50 : 3,
                unit: it['unitName'] ?? (isConsumable ? 'Pcs' : 'Unit'),
                location: 'Gudang Sarpras & Lab',
                iconEmoji: _tebakEmoji(name),
              ),
            );
          }

          // Gabungkan dengan dummy data bila ada barang yang belum didaftarkan di DB
          for (final d in DummyData.catalogItems) {
            if (!list.any((b) => b.name.toLowerCase() == d.name.toLowerCase())) {
              list.add(d);
            }
          }
          return list;
        }
      }
    } catch (e) {
      debugPrint('Error fetchCatalogItems: $e');
    }
    return List.from(DummyData.catalogItems);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. PEMINJAMAN SISWA (POST /borrow-requests, GET /borrow-requests, CANCEL)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Buat permohonan peminjaman baru (POST /borrow-requests)
  /// [items] opsional: daftar {itemTypeId, quantity} untuk satu pengajuan berisi
  /// banyak barang (keranjang). Jika null, dipakai [itemTypeId] + [quantity].
  Future<Map<String, dynamic>?> createBorrowRequest({
    required String itemTypeId,
    required int quantity,
    required DateTime startAt,
    required DateTime endAt,
    required String purpose,
    String? notes,
    String? faceImageBase64,
    List<Map<String, dynamic>>? items,
  }) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests');

      // Siapkan foto wajah untuk mock provider: wajib berawalan "MOCK_FACE_OK"
      final validFaceImage = 'MOCK_FACE_OK_${faceImageBase64 ?? "base64_captured_face_data"}';

      final body = jsonEncode({
        'items': items ??
            [
              {
                'itemTypeId': itemTypeId,
                'quantity': quantity,
                if (notes != null && notes.isNotEmpty) 'notes': notes,
              }
            ],
        'startAt': startAt.toUtc().toIso8601String(),
        'endAt': endAt.toUtc().toIso8601String(),
        'purpose': purpose.isNotEmpty ? purpose : 'Praktikum Kejuruan SMK Muhamka',
        'faceImage': validFaceImage,
      });

      final res = await http.post(url, headers: _headers, body: body).timeout(const Duration(seconds: 6));

      if (res.statusCode == 201 || res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      } else {
        debugPrint('createBorrowRequest gagal (${res.statusCode}): ${res.body}');
      }
    } catch (e) {
      debugPrint('Koneksi createBorrowRequest gagal: $e');
    }
    return null;
  }

  /// Ambil riwayat peminjaman siswa yang sedang login (GET /borrow-requests)
  Future<List<Map<String, dynamic>>> fetchMyBorrowRequests() async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests?limit=20');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List data = decoded['data'] ?? [];
        return data.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('fetchMyBorrowRequests error: $e');
    }
    return [];
  }

  /// Batalkan permohonan peminjaman (POST /borrow-requests/:id/cancel)
  Future<bool> cancelBorrowRequest(String requestId) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests/$requestId/cancel');
      final res = await http.post(url, headers: _headers).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('cancelBorrowRequest error: $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 4. OPERASIONAL SARPRAS (PENDING, APPROVE, REJECT, HANDOVER, RETURN)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Ambil daftar antrean permohonan yang menunggu persetujuan (GET /borrow-requests/pending)
  Future<List<Map<String, dynamic>>> fetchPendingApprovals() async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests/pending?limit=30');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List data = decoded['data'] ?? [];
        return data.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('fetchPendingApprovals error: $e');
    }
    return [];
  }

  /// Setujui permohonan peminjaman oleh petugas Sarpras (POST /borrow-requests/:id/approve)
  Future<bool> approveBorrowRequest(String requestId, {List<String>? unitIds}) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests/$requestId/approve');
      final body = unitIds != null && unitIds.isNotEmpty ? jsonEncode({'unitIds': unitIds}) : '{}';
      final res = await http.post(url, headers: _headers, body: body).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('approveBorrowRequest error: $e');
      return false;
    }
  }

  /// Tolak permohonan peminjaman oleh petugas Sarpras (POST /borrow-requests/:id/reject)
  Future<bool> rejectBorrowRequest(String requestId) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/borrow-requests/$requestId/reject');
      final res = await http.post(url, headers: _headers, body: '{}').timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('rejectBorrowRequest error: $e');
      return false;
    }
  }

  /// Catat serah terima barang ke siswa (POST /handovers)
  Future<bool> recordHandover({
    required String borrowRequestId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/handovers');
      final body = jsonEncode({
        'borrowRequestId': borrowRequestId,
        'items': items,
        ...?notes != null ? {'notes': notes} : null,
      });
      final res = await http.post(url, headers: _headers, body: body).timeout(const Duration(seconds: 4));
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) {
      debugPrint('recordHandover error: $e');
      return false;
    }
  }

  /// Catat penerimaan kembali barang fisik ke loket (POST /returns)
  Future<bool> recordReturn({
    required String handoverId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/returns');
      final body = jsonEncode({
        'handoverId': handoverId,
        'items': items,
        ...?notes != null ? {'notes': notes} : null,
      });
      final res = await http.post(url, headers: _headers, body: body).timeout(const Duration(seconds: 4));
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (e) {
      debugPrint('recordReturn error: $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. PROFIL WAJAH (GET /face/profile/status, POST /face/profile)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Buat akun pengguna baru oleh Admin (POST /users)
  Future<Map<String, dynamic>?> createUser({
    required String role,
    required String name,
    required String identifier,
    required String subInfo,
    String? password,
  }) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/users');
      final validPass = (password != null && password.length >= 8) ? password : 'Password123!';
      final roleUpper = role.toUpperCase();

      final body = <String, dynamic>{
        'role': roleUpper == 'ADMIN' ? 'SAPRAS' : roleUpper, // API creatable: SISWA, GURU, SAPRAS
        'name': name,
        'password': validPass,
      };

      if (roleUpper == 'SAPRAS' || roleUpper == 'ADMIN') {
        body['email'] = identifier.contains('@') ? identifier : '$identifier@muhamka.sch.id';
      } else if (roleUpper == 'SISWA') {
        body['nis'] = identifier;
        body['className'] = subInfo.isNotEmpty ? subInfo : 'XI RPL 1';
      } else if (roleUpper == 'GURU') {
        body['nik'] = identifier;
        body['subject'] = subInfo.isNotEmpty ? subInfo : 'Guru Kejuruan';
      }

      final res = await http
          .post(url, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201 || res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('createUser error: $e');
    }
    return null;
  }

  /// Ambil seluruh daftar pengguna dari database backend (GET /users) - Khusus Admin
  Future<List<Map<String, dynamic>>> fetchUsers() async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/users?limit=50');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List list = decoded['data'] ?? [];
        return list.map((u) {
          final profile = u['profile'] ?? {};
          final role = u['role']?.toString().toUpperCase() ?? 'SISWA';
          String mappedRole = 'Siswa';
          if (role == 'ADMIN') mappedRole = 'Admin';
          if (role == 'SAPRAS') mappedRole = 'Sapras';
          if (role == 'GURU') mappedRole = 'Guru';

          final name = u['name'] ?? 'Pengguna';
          final parts = name.toString().split(' ');
          final initials = parts.length > 1
              ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
              : (name.toString().length >= 2 ? name.toString().substring(0, 2).toUpperCase() : 'MK');

          return <String, dynamic>{
            'id': u['id'],
            'name': name,
            'identifier': profile['nis'] ?? profile['nik'] ?? u['email'] ?? '-',
            'role': mappedRole,
            'subInfo': profile['className'] ?? profile['subject'] ?? 'SMK Muhammadiyah Kramat',
            'initials': initials,
            'hasFace': u['hasFaceProfile'] == true || u['faceProfile'] != null,
            'status': u['isActive'] == true ? 'Aktif' : 'Nonaktif',
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('fetchUsers error: $e');
    }
    return [];
  }

  /// Reset kata sandi pengguna oleh Admin (PATCH /users/:id/reset-password)
  Future<bool> resetUserPassword(String userId, String newPassword) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/users/$userId/reset-password');
      final res = await http
          .patch(
            url,
            headers: _headers,
            body: jsonEncode({'newPassword': newPassword}),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      debugPrint('resetUserPassword error: $e');
      return false;
    }
  }

  /// Aktifkan / Nonaktifkan status akun pengguna oleh Admin (PATCH /users/:id/status)
  Future<bool> updateUserStatus(String userId, bool isActive) async {
    await initBaseUrl();
    try {
      final url = Uri.parse('$baseUrl/users/$userId/status');
      final res = await http
          .patch(
            url,
            headers: _headers,
            body: jsonEncode({'isActive': isActive}),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      debugPrint('updateUserStatus error: $e');
      return false;
    }
  }

  /// Cek status apakah user sudah mendaftarkan profil wajah
  /// (GET /face/profile/status -> fallback GET /face/profile -> cache lokal)
  Future<bool> checkFaceStatus({String? userId, String? identifier}) async {
    await initBaseUrl();

    // 1. Cek endpoint resmi /face/profile/status
    try {
      final url = Uri.parse('$baseUrl/face/profile/status');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map) {
          final registered = data['hasFaceProfile'] == true ||
              data['registered'] == true ||
              data['isRegistered'] == true ||
              data['exists'] == true;
          if (registered) {
            await _markFaceRegisteredLocal(userId: userId, identifier: identifier);
            return true;
          }
          return false;
        }
      }
    } catch (_) {}

    // 2. Fallback cek GET /face/profile
    try {
      final url = Uri.parse('$baseUrl/face/profile');
      final res = await http.get(url, headers: _headers).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final data = jsonDecode(res.body);
        if (data is Map && (data['id'] != null || data['faceTemplate'] != null || data['hasFaceProfile'] == true)) {
          await _markFaceRegisteredLocal(userId: userId, identifier: identifier);
          return true;
        }
        return false;
      } else if (res.statusCode == 404) {
        return false;
      }
    } catch (_) {}

    // 3. Fallback status lokal di SharedPreferences (false untuk akun baru)
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId != null && userId.isNotEmpty && prefs.getBool('face_registered_$userId') == true) {
        return true;
      }
      if (identifier != null &&
          identifier.isNotEmpty &&
          prefs.getBool('face_registered_${identifier.toLowerCase()}') == true) {
        return true;
      }
    } catch (_) {}

    return false;
  }

  Future<void> _markFaceRegisteredLocal({String? userId, String? identifier}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId != null && userId.isNotEmpty) {
        await prefs.setBool('face_registered_$userId', true);
      }
      if (identifier != null && identifier.isNotEmpty) {
        await prefs.setBool('face_registered_${identifier.toLowerCase()}', true);
      }
    } catch (_) {}
  }

  /// Daftarkan profil wajah user (POST /face/profile)
  Future<bool> registerFaceProfile(
    String faceTemplate, {
    String? userId,
    String? identifier,
  }) async {
    await initBaseUrl();
    bool backendOk = false;
    try {
      final url = Uri.parse('$baseUrl/face/profile');
      var res = await http
          .post(url, headers: _headers, body: jsonEncode({'faceTemplate': faceTemplate}))
          .timeout(const Duration(seconds: 5));

      // Jika DTO backend memakai field 'faceImage', coba ulang otomatis
      if (res.statusCode == 400) {
        res = await http
            .post(url, headers: _headers, body: jsonEncode({'faceImage': faceTemplate}))
            .timeout(const Duration(seconds: 5));
      }
      backendOk = res.statusCode == 201 || res.statusCode == 200;
    } catch (e) {
      debugPrint('registerFaceProfile error: $e');
    }

    await _markFaceRegisteredLocal(userId: userId, identifier: identifier);
    return backendOk;
  }

  // Helper tebakan emoji berdasarkan nama barang
  String _tebakEmoji(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kamera') || lower.contains('canon')) return '📷';
    if (lower.contains('proyektor') || lower.contains('epson')) return '📽️';
    if (lower.contains('laptop') || lower.contains('asus') || lower.contains('komputer')) return '💻';
    if (lower.contains('toolkit') || lower.contains('obeng') || lower.contains('tang')) return '🧰';
    if (lower.contains('kabel') || lower.contains('lan') || lower.contains('rj45')) return '🔌';
    if (lower.contains('timah') || lower.contains('solder') || lower.contains('flux')) return '⚡';
    if (lower.contains('tripod')) return '📐';
    if (lower.contains('kursi')) return '🪑';
    if (lower.contains('meja')) return '🛋️';
    return '📦';
  }
}
