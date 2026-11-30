import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SaprasHandoverView extends StatefulWidget {
  final bool isDesktop;
  final double screenWidth;

  const SaprasHandoverView({
    super.key,
    required this.isDesktop,
    required this.screenWidth,
  });

  @override
  State<SaprasHandoverView> createState() => _SaprasHandoverViewState();
}

class _SaprasHandoverViewState extends State<SaprasHandoverView> {
  static const Color _primaryBlue = Color(0xFF0038A8);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);

  int _selectedFilter = 0; // 0: Semua, 1: Siap Diambil, 2: Sudah Diserahkan
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _tickets = [
    {
      'id': 'TR-202611-0042',
      'ticketCode': 'TKT-2026-1042',
      'applicant': 'Safrizal Setya Wira Budiman',
      'class': 'XII RPL 1',
      'nis': '22090044',
      'item': '1 Unit Kamera DSLR Canon EOS 200D Kit',
      'assignedUnit': 'DSLR-01 (Kondisi Baik)',
      'location': 'Loket Sarpras Gedung B',
      'time': '08:30 - 15:30 WIB',
      'noShowDeadline': 'Batas Ambil: 09:00 WIB',
      'teacher': 'Bpk. Hendra, S.Kom',
      'faceVerified': true,
      'status': 'Siap Diambil',
    },
    {
      'id': 'TR-202611-0045',
      'ticketCode': 'TKT-2026-1045',
      'applicant': 'Dimas Bagus Prasetyo',
      'class': 'XII TKJ 2',
      'nis': '22090058',
      'item': '2 Unit Crimping Tool & LAN Tester Digital',
      'assignedUnit': 'CRIMP-03 & LAN-02 (Kondisi Baik)',
      'location': 'Bengkel Jaringan TKJ',
      'time': '09:30 - 13:30 WIB',
      'noShowDeadline': 'Batas Ambil: 10:00 WIB',
      'teacher': 'Bpk. Budi Santoso, S.T.',
      'faceVerified': true,
      'status': 'Siap Diambil',
    },
    {
      'id': 'TR-202611-0048',
      'ticketCode': 'TKT-2026-1048',
      'applicant': 'Ilham Kurniawan',
      'class': 'XI TBSM 1',
      'nis': '23090102',
      'item': '1 Set Kunci T & Torque Wrench Snap-on',
      'assignedUnit': 'WRENCH-01 (Kondisi Baik)',
      'location': 'Bengkel Otomotif 1',
      'time': '10:00 - 14:00 WIB',
      'noShowDeadline': 'Batas Ambil: 10:30 WIB',
      'teacher': 'Bpk. Eko Prasetyo, S.Pd',
      'faceVerified': true,
      'status': 'Siap Diambil',
    },
    {
      'id': 'TR-202611-0036',
      'ticketCode': 'TKT-2026-1036',
      'applicant': 'Bagus Prasetyo',
      'class': 'XII RPL 2',
      'nis': '22090019',
      'item': 'Solder Station Weller WESD51',
      'assignedUnit': 'SOLD-04 (Kondisi Baik)',
      'location': 'Lab IoT & Mikrokontroler',
      'time': '07:30 - 11:30 WIB',
      'noShowDeadline': 'Diserahkan 07:45 WIB',
      'teacher': 'Bpk. Hendra, S.Kom',
      'faceVerified': true,
      'status': 'Sudah Diserahkan',
    },
    {
      'id': 'TR-202611-0039',
      'ticketCode': 'TKT-2026-1039',
      'applicant': 'Rizky Ramadhan',
      'class': 'XI TITL 2',
      'nis': '23090088',
      'item': 'Multimeter Sanwa CD800a',
      'assignedUnit': 'MLT-08 (Kondisi Baik)',
      'location': 'Bengkel Listrik TITL',
      'time': '07:45 - 11:45 WIB',
      'noShowDeadline': 'Diserahkan 08:00 WIB',
      'teacher': 'Ir. Bambang Tri',
      'faceVerified': true,
      'status': 'Sudah Diserahkan',
    },
  ];

  List<Map<String, dynamic>> get _filteredTickets {
    return _tickets.where((t) {
      if (_selectedFilter == 1 && t['status'] != 'Siap Diambil') return false;
      if (_selectedFilter == 2 && t['status'] != 'Sudah Diserahkan') return false;

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = t['applicant'].toString().toLowerCase();
        final item = t['item'].toString().toLowerCase();
        final id = t['id'].toString().toLowerCase();
        return name.contains(q) || item.contains(q) || id.contains(q);
      }
      return true;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final readyCount = _tickets.where((t) => t['status'] == 'Siap Diambil').length;
    final handedCount = _tickets.where((t) => t['status'] == 'Sudah Diserahkan').length;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isDesktop ? 32 : 16,
        vertical: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bersih & Responsif
          LayoutBuilder(
            builder: (context, constraints) {
              final isHeaderCompact = constraints.maxWidth < 650;
              final headerText = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Penyerahan Alat di Loket',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Verifikasi dan serahkan alat praktikum kepada siswa yang permohonannya telah disetujui.',
                    style: TextStyle(fontSize: 13, color: _textSecondary),
                  ),
                ],
              );

              final scanBtn = ElevatedButton.icon(
                onPressed: () => _showScanQRDialog(),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                label: const Text('Scan QR Siswa'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              );

              if (isHeaderCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerText,
                    const SizedBox(height: 12),
                    scanBtn,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: headerText),
                  const SizedBox(width: 14),
                  scanBtn,
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Search & Filter
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _borderColor),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Cari nama siswa, nomor tiket, atau nama alat...',
                      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF94A3B8)),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filter Chips
          Row(
            children: [
              _buildFilterChip('Semua (${_tickets.length})', 0),
              const SizedBox(width: 8),
              _buildFilterChip('Siap Diambil ($readyCount)', 1),
              const SizedBox(width: 8),
              _buildFilterChip('Sudah Diserahkan ($handedCount)', 2),
            ],
          ),
          const SizedBox(height: 16),

          // Daftar Kartu Penyerahan
          if (_filteredTickets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderColor),
              ),
              alignment: Alignment.center,
              child: const Text('Tidak ada tiket penyerahan yang sesuai.', style: TextStyle(color: _textSecondary, fontSize: 13)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredTickets.length,
              separatorBuilder: (ctx, idx) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final item = _filteredTickets[i];
                final isReady = item['status'] == 'Siap Diambil';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _borderColor),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCardCompact = constraints.maxWidth < 600;

                      final iconWidget = Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isReady ? const Color(0xFFEFF6FF) : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isReady ? Icons.inventory_2_outlined : Icons.check_circle_rounded,
                          size: 20,
                          color: isReady ? _primaryBlue : const Color(0xFF16A34A),
                        ),
                      );

                      final contentWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                item['item'] as String,
                                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: _textPrimary),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item['ticketCode'] as String? ?? item['id'] as String,
                                  style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.bold, color: _primaryBlue),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Peminjam: ${item['applicant']} • ${item['class']} (NIS: ${item['nis']})',
                            style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF1E293B), fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.qr_code_rounded, size: 13, color: _primaryBlue),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Unit Fisik: ${item['assignedUnit']}',
                                    style: GoogleFonts.poppins(fontSize: 11.5, color: const Color(0xFF334155), fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFFFDE68A)),
                                ),
                                child: Text(
                                  item['noShowDeadline'] as String? ?? '',
                                  style: GoogleFonts.poppins(fontSize: 9.5, color: const Color(0xFFB45309), fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Jadwal: ${item['time']} • Guru: ${item['teacher']} • Lokasi: ${item['location']}',
                            style: GoogleFonts.poppins(fontSize: 11.5, color: _textSecondary),
                          ),
                        ],
                      );

                      final actionWidget = isReady
                          ? ElevatedButton.icon(
                              onPressed: () => _confirmHandover(item),
                              icon: const Icon(Icons.handshake_outlined, size: 15),
                              label: const Text('Serahkan Alat'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('✓ Sudah Diserahkan', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                            );

                      if (isCardCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                iconWidget,
                                const SizedBox(width: 12),
                                Expanded(child: contentWidget),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(alignment: Alignment.centerRight, child: actionWidget),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          iconWidget,
                          const SizedBox(width: 14),
                          Expanded(child: contentWidget),
                          const SizedBox(width: 12),
                          actionWidget,
                        ],
                      );
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilter == index;
    return InkWell(
      onTap: () => setState(() => _selectedFilter = index),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? _primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? _primaryBlue : _borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : _textPrimary,
          ),
        ),
      ),
    );
  }

  void _confirmHandover(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: const Text('Konfirmasi Penyerahan Alat', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Serahkan ${item['item']} (Unit: ${item['assignedUnit']}) kepada ${item['applicant']} (${item['class']} • NIS: ${item['nis']})?'),
            const SizedBox(height: 10),
            const Text('Pastikan kondisi alat telah diperiksa bersama peminjam di loket.', style: TextStyle(fontSize: 11.5, color: _textSecondary)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _primaryBlue, elevation: 0),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                item['status'] = 'Sudah Diserahkan';
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Alat ${item['item']} berhasil diserahkan kepada ${item['applicant']}.'),
                  backgroundColor: const Color(0xFF16A34A),
                ),
              );
            },
            child: const Text('Konfirmasi Serahkan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showScanQRDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: const Text('Scan QR Tiket Siswa', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner_rounded, color: Colors.white70, size: 36),
                  SizedBox(height: 8),
                  Text('Arahkan QR Tiket Siswa ke Kamera', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }
}
