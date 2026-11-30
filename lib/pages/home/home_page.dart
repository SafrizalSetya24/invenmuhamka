import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/dummy_data.dart';
import '../../services/api_service.dart';
import '../../services/cart_service.dart';
import '../borrowing/borrowing_form_page.dart';
import '../profile/profile_page.dart';

class HomePage extends StatefulWidget {
  final UserModel? user;

  const HomePage({super.key, this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Palet Warna Resmi SMK Muhammadiyah Kramat & Senada dengan Sarpras
  static const Color _primaryBlue = Color(0xFF0038A8);
  static const Color _lightBg = Color(0xFFF3F6FC);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);

  // Tab Index: 0 = Beranda, 1 = Katalog, 2 = Keranjang, 3 = Riwayat, 4 = Notifikasi
  int _currentTabIndex = 0;
  String _catalogSearchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  int _unreadNotifCount = 2;
  late List<Map<String, dynamic>> _notificationsList;

  // State Peminjaman Berjalan
  // Status backend: WAITING_APPROVAL, APPROVED, HANDED_OVER, COMPLETED
  String _currentLoanStatus = 'APPROVED';
  late Map<String, dynamic> _activeLoan;
  bool _hasActiveLoan = true;

  // State Filter Katalog, Riwayat & Notifikasi
  int _selectedCatalogTab = 0; // 0 = Barang Per Unit, 1 = Barang Habis Pakai
  String _historyStatusFilter = 'Semua';
  int _notifTabFilter = 0; // 0 = Semua, 1 = Peminjaman, 2 = Sistem

  UserModel get _currentUser =>
      widget.user ?? DummyData.users.first; // Default Safrizal / Siswa

  // Data Katalog Alat Realistis Sekolah (Sesuai Skema Backend: itemClass PER_UNIT vs CONSUMABLE)
  final List<Map<String, dynamic>> _catalogItems = [
    {
      'id': 'CAM-RPL-004',
      'name': 'Kamera DSLR Canon EOS 200D Kit',
      'category': 'Multimedia & DKV',
      'itemClass': 'PER_UNIT', // Wajib dikembalikan fisik
      'condition': 'LAYAK_PAKAI',
      'specs': 'Lensa 18-55mm IS STM, 24.2 MP, Dual Pixel AF, Tas & Baterai Cadangan',
      'stock': 3,
      'total': 4,
      'location': 'Studio Multimedia Gedung A',
      'icon': Icons.camera_alt_outlined,
      'isAvailable': true,
    },
    {
      'id': 'EL-RPL-001',
      'name': 'Toolkit Solder Digital Atten 936D',
      'category': 'Elektronika & IoT',
      'itemClass': 'PER_UNIT',
      'condition': 'LAYAK_PAKAI',
      'specs': 'Suhu Presisi 200-480°C, ESD Safe, Stand Solder, Timah & Desoldering Pump',
      'stock': 8,
      'total': 10,
      'location': 'Lab IoT & Hardware Lt. 2',
      'icon': Icons.precision_manufacturing_outlined,
      'isAvailable': true,
    },
    {
      'id': 'TKR-MES-002',
      'name': 'Multimeter Digital Sanwa CD800A',
      'category': 'Otomotif & Listrik',
      'itemClass': 'PER_UNIT',
      'condition': 'LAYAK_PAKAI',
      'specs': 'Auto-range, True RMS, Uji Kontinuitas Buzzer, Akurasi Tinggi',
      'stock': 5,
      'total': 6,
      'location': 'Bengkel Kelistrikan TKRO',
      'icon': Icons.speed_outlined,
      'isAvailable': true,
    },
    {
      'id': 'LAS-FAB-003',
      'name': 'Mesin Las Inverter Lakoni Falcon 120e',
      'category': 'Pengelasan & Fabrikasi',
      'itemClass': 'PER_UNIT',
      'condition': 'LAYAK_PAKAI',
      'specs':
          'Daya 900 Watt, Ampere 10-120A, Dilengkapi Kedok Las & Tang Jepit',
      'stock': 2,
      'total': 3,
      'location': 'Bengkel Fabrikasi Gedung C',
      'icon': Icons.build_circle_outlined,
      'isAvailable': true,
    },
    {
      'id': 'IT-RPL-005',
      'name': 'Laptop Asus Vivobook 14 (Core i5)',
      'category': 'Komputer & IT',
      'itemClass': 'PER_UNIT',
      'condition': 'LAYAK_PAKAI',
      'specs': 'RAM 16GB, SSD 512GB, Terpasang Android Studio, VS Code, Cisco Packet Tracer',
      'stock': 4,
      'total': 5,
      'location': 'Lab Komputer RPL 1',
      'icon': Icons.laptop_mac_outlined,
      'isAvailable': true,
    },
    {
      'id': 'BHP-EL-006',
      'name': 'Starter Pack ESP32 & Modul Sensor',
      'category': 'Elektronika & IoT',
      'itemClass': 'CONSUMABLE', // Bahan habis pakai (stok berkurang, tidak perlu kembali)
      'condition': 'LAYAK_PAKAI',
      'specs': 'ESP32 Wi-Fi + Bluetooth, 12 Sensor, Breadboard, Kabel Jumper (Habis Pakai)',
      'stock': 12,
      'total': 15,
      'location': 'Ruang Sarpras Gedung B',
      'icon': Icons.memory_outlined,
      'isAvailable': true,
    },
    {
      'id': 'BHP-DKV-007',
      'name': 'Kertas Foto Glossy A4 & Tinta Pigment',
      'category': 'Multimedia & DKV',
      'itemClass': 'CONSUMABLE',
      'condition': 'LAYAK_PAKAI',
      'specs': 'Pack 20 Lembar 210 gsm, Tinta Cetak Studio DKV (Bahan Habis Pakai Praktikum)',
      'stock': 24,
      'total': 30,
      'location': 'Studio Multimedia Gedung A',
      'icon': Icons.photo_size_select_actual_outlined,
      'isAvailable': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _notificationsList = [
      {
        'id': 'notif-1',
        'title': 'Permohonan Peminjaman Disetujui',
        'desc': 'Petugas Sapras telah menyetujui permohonan 1 unit Kamera Canon EOS 200D Kit. Silakan ambil unit di loket Sarpras dalam batas waktu 30 menit.',
        'time': '10 menit yang lalu',
        'category': 'peminjaman',
        'isUnread': true,
        'icon': Icons.check_circle_outline_rounded,
        'color': const Color(0xFF16A34A),
        'action': 'ticket',
      },
      {
        'id': 'notif-2',
        'title': 'Batas Waktu Pengembalian Mendekati',
        'desc': 'Peminjaman Kamera Canon EOS 200D Kit berakhir hari ini pukul 15.30 WIB. Harap segera melakukan serah terima kembali ke petugas loket Sarpras.',
        'time': '1 jam yang lalu',
        'category': 'peminjaman',
        'isUnread': true,
        'icon': Icons.access_time_rounded,
        'color': const Color(0xFFEA580C),
        'action': 'return',
      },
      {
        'id': 'notif-3',
        'title': 'Profil Wajah Berhasil Didaftarkan',
        'desc': 'Verifikasi wajah Anda telah terdaftar untuk kemudahan serah terima inventaris tanpa tanda tangan manual.',
        'time': 'Kemarin',
        'category': 'sistem',
        'isUnread': false,
        'icon': Icons.verified_user_outlined,
        'color': _primaryBlue,
        'action': null,
      },
    ];
    _activeLoan = {
      'requestId': 'REQ-2026-0891',
      'ticketCode': 'TKT-2026-0891',
      'itemName': 'Kamera DSLR Canon EOS 200D Kit',
      'itemClass': 'PER_UNIT',
      'assignedUnitId': 'CAM-RPL-004-U1',
      'unitCondition': 'LAYAK_PAKAI',
      'category': 'Multimedia & DKV',
      'borrowDate': 'Hari Ini, 08:30 WIB',
      'dueDate': '15:30 WIB',
      'noShowDeadline': '09:00 WIB',
      'approvalDeadline': '10:30 WIB',
      'teacher': 'Bpk. Hendra, S.Kom (Kepala Lab RPL)',
      'purpose': 'Praktikum Pembuatan Video Profil Sekolah',
      'pickupLocation': 'Gudang Sarpras Gedung B (Lt. 1)',
      'officer': 'Bpk. Ahmad Dahlan (Petugas Loket)',
      'quantity': 1,
    };
    _loadBackendData();
  }

  Future<void> _loadBackendData() async {
    // 1. Ambil katalog barang terbaru dari backend API
    try {
      final items = await ApiService.instance.fetchCatalogItems();
      if (items.isNotEmpty && mounted) {
        setState(() {
          for (final it in items) {
            if (!_catalogItems.any(
              (c) =>
                  c['name'].toString().toLowerCase() == it.name.toLowerCase(),
            )) {
              _catalogItems.add({
                'id': it.id,
                'name': it.name,
                'category': it.category,
                'itemClass': it.type == ItemType.consumable
                    ? 'CONSUMABLE'
                    : 'PER_UNIT',
                'condition': 'LAYAK_PAKAI',
                'specs': it.description,
                'stock': it.availableStock,
                'total': it.totalStock,
                'location': it.location,
                'icon': it.type == ItemType.consumable
                    ? Icons.category_outlined
                    : Icons.inventory_2_outlined,
                'isAvailable': it.availableStock > 0,
              });
            }
          }
        });
      }
    } catch (_) {}

    // 2. Ambil peminjaman aktif dari backend API
    try {
      final requests = await ApiService.instance.fetchMyBorrowRequests();
      if (requests.isNotEmpty && mounted) {
        final activeReq = requests.firstWhere(
          (r) => r['status'] == 'WAITING_APPROVAL' || r['status'] == 'APPROVED',
          orElse: () => <String, dynamic>{},
        );

        if (activeReq.isNotEmpty) {
          final items = activeReq['items'] as List? ?? [];
          final firstItem = items.isNotEmpty ? items.first : null;
          final itemTypeName =
              firstItem?['itemType']?['name'] ?? 'Alat Praktik';
          final startAtStr = activeReq['startAt'] ?? '';
          final endAtStr = activeReq['endAt'] ?? '';

          setState(() {
            _hasActiveLoan = true;
            _currentLoanStatus = activeReq['status'] ?? 'WAITING_APPROVAL';
            _activeLoan = {
              'requestId': activeReq['id'] ?? 'REQ-2026',
              'ticketCode': activeReq['requestCode'] ?? 'BR-2026',
              'itemName': itemTypeName,
              'itemClass': firstItem?['itemType']?['itemClass'] ?? 'PER_UNIT',
              'assignedUnitId':
                  activeReq['bookings'] != null &&
                      (activeReq['bookings'] as List).isNotEmpty
                  ? (activeReq['bookings'][0]['inventoryUnit']?['inventoryCode'] ??
                        'UNIT-01')
                  : 'Menunggu Unit',
              'unitCondition': 'LAYAK_PAKAI',
              'category': 'Peralatan Praktik',
              'borrowDate': startAtStr,
              'dueDate': endAtStr,
              'noShowDeadline': '30 Menit sejak mulai',
              'approvalDeadline': '2 Jam ke depan',
              'teacher': 'Guru Pembimbing',
              'purpose': activeReq['purpose'] ?? 'Praktikum Kejuruan',
              'pickupLocation': 'Gudang Sarpras & Lab',
              'officer': 'Petugas Loket Sarpras',
              'quantity': firstItem?['quantityRequested'] ?? 1,
            };
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 650;

    final Widget mobileApp = Scaffold(
      backgroundColor: _lightBg,
      appBar: _buildTopAppBar(),
      body: IndexedStack(
        index: _currentTabIndex.clamp(0, 4),
        children: [
          _buildHomeTab(),
          _buildCatalogTab(),
          _buildCartTab(),
          _buildHistoryTab(),
          _buildNotificationTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );

    if (isDesktop) {
      return ColoredBox(
        color: const Color(0xFFF1F5F9),
        child: Center(
          child: Container(
            width: 440,
            height: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 20,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: mobileApp,
          ),
        ),
      );
    }

    return mobileApp;
  }

  // ─── TOP APP BAR (1-TO-1 DENGAN MOCKUP GAMBAR USER) ───────────────────────
  PreferredSizeWidget _buildTopAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(66),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: _borderColor)),
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              // Avatar Kotak Rounded Biru dengan Inisial (MR / SB)
              InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfilePage(user: _currentUser),
                  ),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_primaryBlue, Color(0xFF1D4ED8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _primaryBlue.withValues(alpha: 0.28),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _currentUser.initials,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Nama Siswa & Identitas Kelas/NIS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _currentUser.name,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _textPrimary,
                        letterSpacing: -0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _currentUser.role == 'Siswa'
                          ? 'NIS: ${_currentUser.identifier} • XII RPL 1'
                          : 'NUPTK: ${_currentUser.identifier} • Guru Produktif',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: _textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BOTTOM NAVIGATION BAR (1-TO-1 DENGAN MOCKUP GAMBAR USER) ────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _borderColor)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildCustomNavItem(
              index: 0,
              label: 'Beranda',
              activeIcon: Icons.home_rounded,
              inactiveIcon: Icons.home_outlined,
            ),
            _buildCustomNavItem(
              index: 1,
              label: 'Katalog',
              activeIcon: Icons.inbox_rounded,
              inactiveIcon: Icons.inbox_outlined,
            ),
            AnimatedBuilder(
              animation: CartService.instance,
              builder: (context, _) {
                final count = CartService.instance.itemCount;
                return _buildCustomNavItem(
                  index: 2,
                  label: 'Keranjang',
                  activeIcon: Icons.shopping_cart_rounded,
                  inactiveIcon: Icons.shopping_cart_outlined,
                  badgeCount: count > 0 ? count : null,
                );
              },
            ),
            _buildCustomNavItem(
              index: 3,
              label: 'Riwayat',
              activeIcon: Icons.history_rounded,
              inactiveIcon: Icons.history_rounded,
            ),
            _buildCustomNavItem(
              index: 4,
              label: 'Notifikasi',
              activeIcon: Icons.notifications_rounded,
              inactiveIcon: Icons.notifications_none_outlined,
              badgeCount: _unreadNotifCount > 0 ? _unreadNotifCount : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomNavItem({
    required int index,
    required String label,
    required IconData activeIcon,
    required IconData inactiveIcon,
    int? badgeCount,
  }) {
    final isSelected = _currentTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentTabIndex = index),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFDCE8FD) : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isSelected ? activeIcon : inactiveIcon,
                    size: 22,
                    color: isSelected ? _primaryBlue : const Color(0xFF64748B),
                  ),
                ),
                if (badgeCount != null && badgeCount > 0)
                  Positioned(
                    top: -2,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDC2626),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? _primaryBlue : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 0: BERANDA (PERSIS 1-TO-1 DENGAN GAMBAR USER)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildHomeTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Banner "Selamat Belajar, Muhammad Rizky" dengan Badge Hijau
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEBF3FE), Color(0xFFF6FAFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: _primaryBlue.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat Belajar,\n${_currentUser.name}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary,
                    height: 1.3,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 12,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _currentUser.role == 'Siswa'
                            ? 'Siswa Aktif'
                            : 'Guru Aktif',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF15803D),
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Card "Peminjaman Berjalan"
          if (_hasActiveLoan) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peminjaman Berjalan',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Thumbnail Kamera / Alat
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 30,
                          color: _primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _activeLoan['itemName'] as String,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: _textPrimary,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 5),
                            // Badge Status Lifecycle Backend
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _currentLoanStatus == 'APPROVED'
                                    ? const Color(0xFFDCFCE7)
                                    : (_currentLoanStatus == 'HANDED_OVER'
                                          ? const Color(0xFFDBEAFE)
                                          : const Color(0xFFFEF3C7)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _currentLoanStatus == 'APPROVED'
                                      ? const Color(0xFF86EFAC)
                                      : (_currentLoanStatus == 'HANDED_OVER'
                                            ? const Color(0xFF93C5FD)
                                            : const Color(0xFFFDE68A)),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: _currentLoanStatus == 'APPROVED'
                                          ? const Color(0xFF16A34A)
                                          : (_currentLoanStatus == 'HANDED_OVER'
                                                ? _primaryBlue
                                                : const Color(0xFFD97706)),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _currentLoanStatus == 'APPROVED'
                                        ? 'Siap Diambil di Loket'
                                        : (_currentLoanStatus == 'HANDED_OVER'
                                              ? 'Sedang Digunakan'
                                              : 'Menunggu Persetujuan'),
                                    style: GoogleFonts.poppins(
                                      color: _currentLoanStatus == 'APPROVED'
                                          ? const Color(0xFF15803D)
                                          : (_currentLoanStatus == 'HANDED_OVER'
                                                ? _primaryBlue
                                                : const Color(0xFFB45309)),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Keterangan Deadline Sesuai Backend
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      _currentLoanStatus == 'APPROVED'
                          ? 'Batas Pengambilan: ${_activeLoan['noShowDeadline']} (Loket Gudang Sarpras B)'
                          : (_currentLoanStatus == 'HANDED_OVER'
                                ? 'Harus Dikembalikan Sebelum: ${_activeLoan['dueDate']} (Unit: ${_activeLoan['assignedUnitId']})'
                                : 'Batas Review Petugas Sapras: 2 Jam sejak dibuat (${_activeLoan['approvalDeadline']})'),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tombol Aksi Sesuai Flow
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => setState(() => _currentTabIndex = 3),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Lihat Detail',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      if (_currentLoanStatus != 'HANDED_OVER') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _showCancelLoanDialog,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(
                                color: Color(0xFFFCA5A5),
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Batalkan Pinjam',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 3. 4 Kartu Metrik Ringkas (2x2 Grid)
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  title: 'Peminjaman Aktif:',
                  value: _hasActiveLoan ? '1 Pengajuan' : '0 Pengajuan',
                  onTap: () => setState(() => _currentTabIndex = 3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  title: 'Katalog Tersedia:',
                  value: '${_catalogItems.length} Jenis',
                  onTap: () => setState(() => _currentTabIndex = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: CartService.instance,
            builder: (context, _) => Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    title: 'Keranjang:',
                    value: '${CartService.instance.itemCount} Jenis',
                    onTap: () => setState(() => _currentTabIndex = 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricTile(
                    title: 'Riwayat Pinjam:',
                    value: 'Lihat Semua',
                    onTap: () => setState(() => _currentTabIndex = 3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: _textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: _textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 1: KATALOG ALAT & FORM PENGAJUAN PINJAM (SESUAI BACKEND)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCatalogTab() {
    final perUnitCount = _catalogItems
        .where((it) => it['itemClass'] == 'PER_UNIT')
        .length;
    final consumableCount = _catalogItems
        .where((it) => it['itemClass'] == 'CONSUMABLE')
        .length;

    final filteredItems = _catalogItems.where((item) {
      final matchesTab = _selectedCatalogTab == 0
          ? item['itemClass'] == 'PER_UNIT'
          : item['itemClass'] == 'CONSUMABLE';

      final q = _catalogSearchQuery.toLowerCase();
      final matchesSearch =
          q.isEmpty ||
          (item['name'] as String).toLowerCase().contains(q) ||
          (item['category'] as String).toLowerCase().contains(q) ||
          (item['specs'] as String).toLowerCase().contains(q);
      return matchesTab && matchesSearch;
    }).toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── DUA BUTTON KATEGORI UTAMA (BARANG PER UNIT & BARANG HABIS PAKAI) ───
          Row(
            children: [
              // 1. Barang Per Unit
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedCatalogTab = 0),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedCatalogTab == 0 ? _primaryBlue : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedCatalogTab == 0
                            ? _primaryBlue
                            : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _selectedCatalogTab == 0
                              ? _primaryBlue.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.devices_rounded,
                          size: 22,
                          color: _selectedCatalogTab == 0 ? Colors.white : _primaryBlue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Barang Per Unit',
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedCatalogTab == 0 ? Colors.white : _textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Wajib Kembali ($perUnitCount)',
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: _selectedCatalogTab == 0
                                      ? Colors.white.withValues(alpha: 0.85)
                                      : _textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // 2. Barang Habis Pakai
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedCatalogTab = 1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedCatalogTab == 1
                          ? _primaryBlue
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedCatalogTab == 1
                            ? _primaryBlue
                            : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _selectedCatalogTab == 1
                              ? _primaryBlue.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.draw_outlined,
                          size: 22,
                          color: _selectedCatalogTab == 1
                              ? Colors.white
                              : _primaryBlue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Barang Habis Pakai',
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedCatalogTab == 1 ? Colors.white : _textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Tidak Kembali ($consumableCount)',
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: _selectedCatalogTab == 1
                                      ? Colors.white.withValues(alpha: 0.85)
                                      : _textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Search Box
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _catalogSearchQuery = val),
              style: GoogleFonts.poppins(fontSize: 12.5, color: _textPrimary),
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: _selectedCatalogTab == 0
                    ? 'Cari model laptop, proyektor, kamera...'
                    : 'Cari kabel LAN, timah solder, ATK, sensor...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Color(0xFF94A3B8),
                ),
                suffixIcon: _catalogSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _catalogSearchQuery = '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.only(right: 12),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Daftar Barang
          ...filteredItems.map((item) => _buildCatalogItemCard(item)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildCatalogItemCard(Map<String, dynamic> item) {
    final stock = item['stock'] as int;
    final isAvailable = stock > 0;
    final isPerUnit = item['itemClass'] == 'PER_UNIT';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kotak Icon Item
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: _primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              item['icon'] as IconData,
              color: _primaryBlue,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),

          // Konten Tengah & Bawah
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] as String,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item['category'] as String,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['specs'] as String,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: const Color(0xFF475569),
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Badge Ketersediaan Hijau
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? const Color(0xFFDCFCE7).withValues(alpha: 0.7)
                            : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAvailable
                            ? (isPerUnit
                                  ? 'Tersedia: $stock unit'
                                  : 'Stok: $stock pcs')
                            : 'Habis',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isAvailable
                              ? const Color(0xFF15803D)
                              : const Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Tombol Pilih: Masukkan ke Keranjang dan Alihkan ke Tab Keranjang
                    SizedBox(
                      height: 34,
                      child: ElevatedButton.icon(
                        onPressed: isAvailable
                            ? () => _showAddToCartSheet(item)
                            : null,
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                        label: Text(
                          'Pilih',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 2: KERANJANG
  // Item dicentang -> tombol "Ajukan" -> Detail Peminjaman -> Verifikasi Wajah
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCartTab() {
    return AnimatedBuilder(
      animation: CartService.instance,
      builder: (context, _) {
        final cart = CartService.instance;
        final cartItems = cart.items;

        if (cartItems.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: Color(0xFFCBD5E1),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Keranjang masih kosong',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tambahkan barang dari Katalog terlebih dahulu.',
                    style: GoogleFonts.poppins(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton(
                    onPressed: () => setState(() => _currentTabIndex = 1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryBlue,
                      side: const BorderSide(color: _primaryBlue),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Lihat Katalog',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            // Baris header: Pilih semua + Hapus
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
              child: Row(
                children: [
                  Checkbox(
                    value: cart.isAllSelected,
                    activeColor: _primaryBlue,
                    onChanged: (v) => cart.selectAll(v ?? false),
                  ),
                  Text(
                    'Pilih Semua (${cartItems.length})',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (cart.selectedItemCount > 0)
                    TextButton(
                      onPressed: () => _confirmRemoveSelected(),
                      child: Text(
                        'Hapus',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: _borderColor),

            // Daftar item
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: cartItems.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, i) =>
                    _buildCartItemRow(cartItems[i]),
              ),
            ),

            // Bar checkout bawah
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _borderColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${cart.selectedItemCount} jenis barang dipilih',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          '${cart.selectedPerUnitCount} unit • ${cart.selectedConsumableCount} pcs',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: cart.selectedItemCount == 0
                          ? null
                          : _checkoutSelectedCart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Ajukan (${cart.selectedItemCount})',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCartItemRow(CartItem item) {
    final cart = CartService.instance;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(4, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Checkbox(
            value: item.isSelected,
            activeColor: _primaryBlue,
            onChanged: (_) => cart.toggleSelection(item.id),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(item.icon, color: _primaryBlue, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.isPerUnit ? 'Barang Per Unit' : 'Barang Habis Pakai'} • Stok ${item.maxStock}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildQtyStepper(item),
                    const Spacer(),
                    InkWell(
                      onTap: () => cart.removeItem(item.id),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQtyStepper(CartItem item) {
    final cart = CartService.instance;
    Widget btn(IconData icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 15,
              color: onTap == null
                  ? const Color(0xFFCBD5E1)
                  : const Color(0xFF475569),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _borderColor),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            Icons.remove,
            item.quantity > 1
                ? () => cart.updateQuantity(item.id, item.quantity - 1)
                : null,
          ),
          Container(
            width: 36,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: _borderColor),
              ),
            ),
            child: Text(
              '${item.quantity}',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
            ),
          ),
          btn(
            Icons.add,
            item.quantity < item.maxStock
                ? () => cart.updateQuantity(item.id, item.quantity + 1)
                : null,
          ),
        ],
      ),
    );
  }

  void _confirmRemoveSelected() {
    final count = CartService.instance.selectedItemCount;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hapus barang?',
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '$count barang yang dipilih akan dihapus dari keranjang.',
          style: GoogleFonts.poppins(fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.poppins(color: _textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              CartService.instance.removeSelected();
              Navigator.pop(ctx);
            },
            child: Text(
              'Hapus',
              style: GoogleFonts.poppins(
                color: const Color(0xFFDC2626),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkoutSelectedCart() async {
    final selected = CartService.instance.selectedItems;
    if (selected.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => BorrowingFormPage(
          user: _currentUser,
          cartItems: selected,
        ),
      ),
    );

    if (!mounted) return;
    if (result is Map<String, dynamic> && result['status'] == 'submitted') {
      // Hanya barang yang diajukan yang dikeluarkan dari keranjang
      CartService.instance.removeSelected();
      setState(() {
        _hasActiveLoan = true;
        _currentLoanStatus = 'WAITING_APPROVAL';
        _activeLoan = result;
        _currentTabIndex = 3;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Pengajuan ${result['ticketCode']} terkirim. Menunggu persetujuan Sarpras.',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          backgroundColor: _primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }


  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 3: RIWAYAT / DAFTAR PEMINJAMAN SAYA (SESUAI PETA FLOW MOBILE)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildHistoryTab() {
    final List<Map<String, dynamic>> historyList = [
      if (_hasActiveLoan)
        {
          'id': (_activeLoan['ticketCode'] ?? _activeLoan['requestId'] ?? 'REQ-AKTIF').toString(),
          'item': (_activeLoan['itemName'] ?? 'Peminjaman Aktif').toString(),
          'category': (_activeLoan['category'] ?? 'Peralatan Praktikum').toString(),
          'date': '${_activeLoan['borrowDate'] ?? '-'} - ${_activeLoan['dueDate'] ?? '-'}',
          'status': _currentLoanStatus,
          'statusLabel': _currentLoanStatus == 'WAITING_APPROVAL'
              ? 'Menunggu Persetujuan'
              : _currentLoanStatus == 'APPROVED'
                  ? 'Disetujui'
                  : _currentLoanStatus == 'HANDED_OVER'
                      ? 'Sedang Dipinjam'
                      : 'Selesai',
          'statusColor': _currentLoanStatus == 'WAITING_APPROVAL'
              ? const Color(0xFFB45309)
              : _currentLoanStatus == 'APPROVED'
                  ? _primaryBlue
                  : const Color(0xFF15803D),
          'statusBg': _currentLoanStatus == 'WAITING_APPROVAL'
              ? const Color(0xFFFEF3C7)
              : _currentLoanStatus == 'APPROVED'
                  ? const Color(0xFFEFF6FF)
                  : const Color(0xFFDCFCE7),
          'purpose': (_activeLoan['purpose'] ?? '-').toString(),
          'note': _currentLoanStatus == 'WAITING_APPROVAL'
              ? 'Menunggu persetujuan petugas Sarpras'
              : _currentLoanStatus == 'APPROVED'
                  ? 'Silakan ambil barang di loket Sarpras'
                  : 'Unit fisik: ${_activeLoan['assignedUnitId'] ?? '-'}',
          'isActive': true,
        },
      {
        'id': 'REQ-20261110-004',
        'item': '1 unit Laptop ASUS VivoBook + 10 pcs Konektor RJ45',
        'category': 'Lab RPL 1',
        'date': '10 Nov 2026',
        'status': 'HANDED_OVER',
        'statusLabel': 'Sedang Dipinjam',
        'statusColor': const Color(0xFF0369A1),
        'statusBg': const Color(0xFFE0F2FE),
        'purpose': 'Praktikum Jaringan Komputer',
        'note': 'Diserahkan oleh Sarpras (Unit: INV-NB-109)',
        'isActive': false,
      },
      {
        'id': 'REQ-20261102-008',
        'item': '1 unit Proyektor Epson EB-E500',
        'category': 'Multimedia',
        'date': '02 Nov 2026',
        'status': 'COMPLETED',
        'statusLabel': 'Selesai Dikembalikan',
        'statusColor': const Color(0xFF15803D),
        'statusBg': const Color(0xFFDCFCE7),
        'purpose': 'Presentasi Tugas Akhir',
        'note': 'Kondisi inspeksi akhir: LAYAK_PAKAI',
        'isActive': false,
      },
      {
        'id': 'REQ-20261028-011',
        'item': '1 unit Solder Listrik 40W',
        'category': 'Elektronika',
        'date': '28 Okt 2026',
        'status': 'COMPLETED',
        'statusLabel': 'Selesai Dikembalikan',
        'statusColor': const Color(0xFF15803D),
        'statusBg': const Color(0xFFDCFCE7),
        'purpose': 'Praktikum Perakitan PCB',
        'note': 'Dikembalikan tepat waktu',
        'isActive': false,
      },
    ];

    final filtered = historyList.where((h) {
      if (_historyStatusFilter == 'Menunggu') return h['status'] == 'WAITING_APPROVAL';
      if (_historyStatusFilter == 'Disetujui') return h['status'] == 'APPROVED';
      if (_historyStatusFilter == 'Dipinjam') return h['status'] == 'HANDED_OVER';
      if (_historyStatusFilter == 'Selesai') return h['status'] == 'COMPLETED';
      return true;
    }).toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daftar Peminjaman',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStatusFilterChip('Semua'),
                const SizedBox(width: 8),
                _buildStatusFilterChip('Menunggu'),
                const SizedBox(width: 8),
                _buildStatusFilterChip('Disetujui'),
                const SizedBox(width: 8),
                _buildStatusFilterChip('Dipinjam'),
                const SizedBox(width: 8),
                _buildStatusFilterChip('Selesai'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Belum ada data peminjaman pada status ini.',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    color: _textSecondary,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final item = filtered[i];
                return InkWell(
                  onTap: () => _showBorrowingDetailSheet(item),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item['id'] as String,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _textSecondary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: item['statusBg'] as Color,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item['statusLabel'] as String,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: item['statusColor'] as Color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['item'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item['category']} • ${item['date']}',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item['note'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _showBorrowingDetailSheet(Map<String, dynamic> item) {
    final canCancel =
        item['isActive'] == true &&
        (item['status'] == 'WAITING_APPROVAL' || item['status'] == 'APPROVED');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Detail Peminjaman',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: item['statusBg'] as Color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item['statusLabel'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: item['statusColor'] as Color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: _borderColor),
              const SizedBox(height: 14),
              _detailLine('Kode Pengajuan', item['id'] as String),
              _detailLine('Barang', item['item'] as String),
              _detailLine('Jadwal', item['date'] as String),
              _detailLine('Keperluan', (item['purpose'] ?? '-').toString()),
              _detailLine('Keterangan', item['note'] as String),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (canCancel) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showCancelLoanDialog();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Batalkan',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Tutup',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: GoogleFonts.poppins(fontSize: 12, color: _textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterChip(String label) {
    final isSelected = _historyStatusFilter == label;
    return InkWell(
      onTap: () => setState(() => _historyStatusFilter = label),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _primaryBlue : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TAB 4: NOTIFIKASI (DENGAN BADGE 3 PERSIS MOCKUP USER)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildNotificationTab() {
    final filtered = _notificationsList.where((n) {
      if (_notifTabFilter == 1) return n['category'] == 'peminjaman';
      if (_notifTabFilter == 2) return n['category'] == 'sistem';
      return true;
    }).toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifikasi',
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    for (final n in _notificationsList) {
                      n['isUnread'] = false;
                    }
                    _unreadNotifCount = 0;
                  });
                },
                child: Text(
                  'Tandai Semua Dibaca',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildNotifFilterChip('Semua', 0, _notifTabFilter, (i) => setState(() => _notifTabFilter = i)),
              const SizedBox(width: 8),
              _buildNotifFilterChip('Peminjaman', 1, _notifTabFilter, (i) => setState(() => _notifTabFilter = i)),
              const SizedBox(width: 8),
              _buildNotifFilterChip('Sistem', 2, _notifTabFilter, (i) => setState(() => _notifTabFilter = i)),
            ],
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Tidak ada notifikasi',
                  style: GoogleFonts.poppins(color: _textSecondary),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final notif = filtered[i];
                final isUnread = notif['isUnread'] as bool;
                final action = notif['action'] as String?;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isUnread ? const Color(0xFFF0F7FF) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isUnread ? _primaryBlue.withValues(alpha: 0.3) : _borderColor,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: (notif['color'] as Color? ?? _primaryBlue).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          notif['icon'] as IconData? ?? Icons.notifications_rounded,
                          color: notif['color'] as Color? ?? _primaryBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    notif['title'] as String,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                                      color: _textPrimary,
                                    ),
                                  ),
                                ),
                                if (isUnread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFDC2626),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notif['desc'] as String,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: _textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  notif['time'] as String,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    color: const Color(0xFF94A3B8),
                                  ),
                                ),
                                if (action == 'ticket')
                                  InkWell(
                                    onTap: () => setState(() {
                                      _currentTabIndex = 3;
                                    }),
                                    child: Text(
                                      'Lihat Riwayat →',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: _primaryBlue,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PILIH BARANG DARI KATALOG: atur jumlah -> Masukkan Keranjang (tetap di Katalog)
  // ═══════════════════════════════════════════════════════════════════════════
  void _showAddToCartSheet(Map<String, dynamic> item) {
    final isPerUnit = item['itemClass'] == 'PER_UNIT';
    final unit = isPerUnit ? 'unit' : 'pcs';
    final maxStock = item['stock'] as int? ?? 1;
    final inCart = CartService.instance.items
        .where((c) => c.id == item['id'].toString())
        .fold<int>(0, (s, c) => s + c.quantity);
    final remaining = maxStock - inCart;
    int qty = 1;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        item['icon'] as IconData? ?? Icons.inventory_2_outlined,
                        color: _primaryBlue,
                        size: 34,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['name'].toString(),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isPerUnit
                                ? 'Barang Per Unit (wajib kembali)'
                                : 'Barang Habis Pakai',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: _textSecondary,
                            ),
                          ),
                          Text(
                            'Stok: $maxStock $unit${inCart > 0 ? ' • di keranjang: $inCart' : ''}',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: _borderColor),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Jumlah',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _textPrimary,
                      ),
                    ),
                    const Spacer(),
                    _sheetQtyButton(
                      Icons.remove,
                      qty > 1 ? () => setSheet(() => qty--) : null,
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '$qty',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                        ),
                      ),
                    ),
                    _sheetQtyButton(
                      Icons.add,
                      qty < remaining ? () => setSheet(() => qty++) : null,
                    ),
                  ],
                ),
                if (remaining <= 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Seluruh stok barang ini sudah ada di keranjang.',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: remaining <= 0
                        ? null
                        : () {
                            CartService.instance.addItem(
                              id: item['id'].toString(),
                              name: item['name'].toString(),
                              category: item['category'].toString(),
                              itemClass: item['itemClass'].toString(),
                              quantity: qty,
                              unit: unit,
                              icon: item['icon'] as IconData? ??
                                  Icons.inventory_2_outlined,
                              maxStock: maxStock,
                            );
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$qty $unit ${item['name']} masuk keranjang',
                                    style: GoogleFonts.poppins(fontSize: 12),
                                  ),
                                  backgroundColor: _primaryBlue,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(milliseconds: 1200),
                                ),
                              );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFCBD5E1),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Masukkan Keranjang',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetQtyButton(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: _borderColor),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null ? const Color(0xFFCBD5E1) : _primaryBlue,
        ),
      ),
    );
  }


  // ═══════════════════════════════════════════════════════════════════════════
  // DIALOG PEMBATALAN PEMINJAMAN (POST /borrow-requests/:id/cancel)
  // ═══════════════════════════════════════════════════════════════════════════
  void _showCancelLoanDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Batalkan Peminjaman?',
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah Anda yakin ingin membatalkan permohonan peminjaman ini? Barang akan kembali tersedia untuk siswa lain.',
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            color: const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Tutup',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final reqId = _activeLoan['requestId'];
              if (reqId != null && reqId.toString().length > 20) {
                await ApiService.instance.cancelBorrowRequest(reqId.toString());
              }
              setState(() {
                _hasActiveLoan = false;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Permohonan peminjaman berhasil dibatalkan di sistem.',
                      style: GoogleFonts.poppins(),
                    ),
                    backgroundColor: const Color(0xFFDC2626),
                  ),
                );
              }
            },
            child: Text(
              'Ya, Batalkan Pinjam',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifFilterChip(
    String label,
    int index,
    int activeIndex,
    ValueChanged<int> onSelect,
  ) {
    final isSelected = index == activeIndex;
    return InkWell(
      onTap: () => onSelect(index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? _primaryBlue : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}