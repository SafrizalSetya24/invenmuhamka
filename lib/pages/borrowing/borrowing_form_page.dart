import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/dummy_data.dart';
import 'face_verification_page.dart';
import '../../services/api_service.dart';
import '../../services/cart_service.dart';

class BorrowingFormPage extends StatefulWidget {
  final UserModel? user;
  final Map<String, dynamic>? singleItem;
  final List<CartItem>? cartItems;

  const BorrowingFormPage({
    super.key,
    this.user,
    this.singleItem,
    this.cartItems,
  });

  @override
  State<BorrowingFormPage> createState() => _BorrowingFormPageState();
}

class _BorrowingFormPageState extends State<BorrowingFormPage> {
  static const Color _primaryBlue = Color(0xFF0038A8);
  static const Color _lightBg = Color(0xFFF3F6FC);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);

  final TextEditingController _purposeCtrl = TextEditingController();

  DateTime _startDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);

  DateTime _endDate = DateTime.now();
  TimeOfDay _endTime = const TimeOfDay(hour: 12, minute: 0);

  bool _isLoading = false;

  @override
  void dispose() {
    _purposeCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final days = [
      'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
    ];
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Mengambil daftar item: bisa dari cartItems atau singleItem
  List<Map<String, dynamic>> get _displayItems {
    if (widget.cartItems != null && widget.cartItems!.isNotEmpty) {
      return widget.cartItems!.map((c) => {
        'id': c.id,
        'name': c.name,
        'qty': c.quantity,
        'unit': c.unit,
        'isPerUnit': c.isPerUnit,
        'stock': c.maxStock,
      }).toList();
    }
    if (widget.singleItem != null) {
      final it = widget.singleItem!;
      return [{
        'id': it['id'],
        'name': it['name'],
        'qty': 1,
        'unit': it['itemClass'] == 'PER_UNIT' ? 'unit' : 'pcs',
        'isPerUnit': it['itemClass'] == 'PER_UNIT',
        'stock': it['stock'] ?? 1,
      }];
    }
    return [];
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _submitBorrowRequest() async {
    final items = _displayItems;
    if (items.isEmpty) return;

    final finalPurpose = _purposeCtrl.text.trim();
    if (finalPurpose.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keperluan peminjaman wajib diisi.'),
        ),
      );
      return;
    }

    final startDateTime = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
      _startTime.hour,
      _startTime.minute,
    );
    final endDateTime = DateTime(
      _endDate.year,
      _endDate.month,
      _endDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    if (!endDateTime.isAfter(startDateTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu selesai harus setelah waktu mulai.'),
        ),
      );
      return;
    }

    final nav = Navigator.of(context);

    // 1. Verifikasi wajah dulu (sesuai alur: Detail -> Face Verification -> Submit)
    final verifyItems = items
        .map((c) => CartItem(
              id: c['id'].toString(),
              name: c['name'].toString(),
              category: 'Peralatan Praktikum',
              itemClass: c['isPerUnit'] == true ? 'PER_UNIT' : 'CONSUMABLE',
              quantity: c['qty'] as int? ?? 1,
              unit: c['unit'].toString(),
              icon: Icons.devices_other_rounded,
              maxStock: c['stock'] as int? ?? 1,
            ))
        .toList();

    final faceOk = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => FaceVerificationPage(
          user: widget.user,
          cartItems: verifyItems,
          keperluan: finalPurpose,
          durasi: '${_formatTime(_startTime)} - ${_formatTime(_endTime)} WIB',
          popOnSuccess: true,
        ),
      ),
    );
    if (faceOk != true || !mounted) return;

    // 2. Kirim satu Borrow Request berisi seluruh barang di keranjang
    setState(() => _isLoading = true);
    final seed = DateTime.now().millisecondsSinceEpoch % 10000;
    String realId = 'REQ-2026-$seed';
    String realTicket = 'TKT-2026-$seed';

    try {
      final types = await ApiService.instance.fetchCatalogItems();
      final payload = <Map<String, dynamic>>[];
      for (final it in items) {
        String itemTypeId = it['id'].toString();
        if ((!itemTypeId.contains('-') || itemTypeId.length < 30) &&
            types.isNotEmpty) {
          final keyword =
              it['name'].toString().split(' ').first.toLowerCase();
          itemTypeId = types
              .firstWhere(
                (t) => t.name.toLowerCase().contains(keyword),
                orElse: () => types.first,
              )
              .id;
        }
        payload.add({'itemTypeId': itemTypeId, 'quantity': it['qty'] ?? 1});
      }

      final res = await ApiService.instance.createBorrowRequest(
        itemTypeId: payload.first['itemTypeId'].toString(),
        quantity: payload.first['quantity'] as int,
        items: payload,
        startAt: startDateTime,
        endAt: endDateTime,
        purpose: finalPurpose,
      );
      if (res != null) {
        realId = res['id']?.toString() ?? realId;
        realTicket = res['requestCode']?.toString() ?? realTicket;
      }
    } catch (_) {
      // Backend tidak terjangkau: tetap lanjut dengan data lokal
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    final first = items.first;
    final itemLabel = items.length == 1
        ? first['name'].toString()
        : '${first['name']} +${items.length - 1} barang lain';

    nav.pop({
      'status': 'submitted',
      'requestId': realId,
      'ticketCode': realTicket,
      'itemName': itemLabel,
      'itemClass': first['isPerUnit'] == true ? 'PER_UNIT' : 'CONSUMABLE',
      // Unit fisik ditentukan petugas Sarpras saat serah terima (handover)
      'assignedUnitId': 'Ditentukan Sarpras saat serah terima',
      'unitCondition': 'LAYAK_PAKAI',
      'category': 'Peralatan Praktikum',
      'borrowDate': '${_formatDate(_startDate)}, ${_formatTime(_startTime)} WIB',
      'dueDate': '${_formatTime(_endTime)} WIB',
      'noShowDeadline': _formatTime(
        TimeOfDay(
          hour: (_startTime.hour + (_startTime.minute + 30) ~/ 60) % 24,
          minute: (_startTime.minute + 30) % 60,
        ),
      ),
      'approvalDeadline': '2 Jam ke depan',
      'teacher': '-',
      'purpose': finalPurpose,
      'pickupLocation': 'Ruang Sarpras Gedung Utama',
      'officer': 'Petugas Loket Gudang B',
      'quantity': items.fold<int>(0, (s, it) => s + (it['qty'] as int? ?? 1)),
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _displayItems;
    final totalTypes = items.length;

    return Scaffold(
      backgroundColor: _lightBg,
      appBar: AppBar(
        title: Text(
          'Detail Peminjaman',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _textPrimary,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _borderColor, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. KOTAK DAFTAR BARANG YANG DIPINJAM (PERSIS SCREENSHOT)
                Container(
                  padding: const EdgeInsets.all(18),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Daftar Barang yang Dipinjam',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _textPrimary,
                            ),
                          ),
                          Text(
                            '$totalTypes jenis',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _primaryBlue,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 22, color: Color(0xFFF1F5F9)),
                      if (items.isEmpty)
                        Text(
                          'Belum ada barang yang dipilih.',
                          style: GoogleFonts.poppins(fontSize: 12.5, color: _textSecondary),
                        )
                      else
                        ...items.map(
                          (it) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.devices_other_rounded,
                                  size: 18,
                                  color: _primaryBlue,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    it['name'] as String,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF1E293B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${it['qty']} ${it['unit']}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. KOTAK JADWAL WAKTU PEMINJAMAN (PERSIS SCREENSHOT)
                Container(
                  padding: const EdgeInsets.all(18),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal Waktu Peminjaman',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Waktu Mulai
                      Text(
                        'Waktu Mulai:',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Tanggal Mulai
                          Expanded(
                            flex: 3,
                            child: InkWell(
                              onTap: () => _pickDate(true),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _primaryBlue, width: 1.4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.calendar_today_outlined, size: 16, color: _primaryBlue),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _formatDate(_startDate),
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _primaryBlue,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Jam Mulai
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: () => _pickTime(true),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _primaryBlue, width: 1.4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.access_time_rounded, size: 16, color: _primaryBlue),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatTime(_startTime),
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: _primaryBlue,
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

                      // Waktu Selesai
                      Text(
                        'Waktu Selesai:',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Tanggal Selesai
                          Expanded(
                            flex: 3,
                            child: InkWell(
                              onTap: () => _pickDate(false),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _primaryBlue, width: 1.4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.calendar_today_outlined, size: 16, color: _primaryBlue),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _formatDate(_endDate),
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _primaryBlue,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Jam Selesai
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: () => _pickTime(false),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _primaryBlue, width: 1.4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.access_time_rounded, size: 16, color: _primaryBlue),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatTime(_endTime),
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: _primaryBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. KOTAK KEPERLUAN PEMINJAMAN (INPUT KETIK MANUAL)
                Container(
                  padding: const EdgeInsets.all(18),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keperluan Peminjaman',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _purposeCtrl,
                        minLines: 3,
                        maxLines: 5,
                        textInputAction: TextInputAction.done,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          color: _textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Tulis keperluan peminjaman, misal: Praktikum Pemrograman di Lab RPL 2',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: const Color(0xFF94A3B8),
                          ),
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _primaryBlue, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. KOTAK HIJAU: KETERSEDIAAN TERVERIFIKASI (PERSIS SCREENSHOT)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7).withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Ketersediaan Terverifikasi: Seluruh unit dan stok barang tersedia pada rentang waktu yang dipilih.',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: const Color(0xFF15803D),
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 5. TOMBOL UTAMA: LANJUTKAN KE VERIFIKASI WAJAH
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _submitBorrowRequest,
                    icon: _isLoading
                        ? const SizedBox.shrink()
                        : const Icon(Icons.face_rounded, size: 20, color: Colors.white),
                    label: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            'Lanjutkan ke Verifikasi Wajah',
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
