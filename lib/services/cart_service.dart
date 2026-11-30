import 'package:flutter/material.dart';

class CartItem {
  final String id;
  final String name;
  final String category;
  final String itemClass; // 'PER_UNIT' or 'CONSUMABLE'
  int quantity;
  final String unit;
  final IconData icon;
  final int maxStock;
  bool isSelected;

  CartItem({
    required this.id,
    required this.name,
    required this.category,
    required this.itemClass,
    required this.quantity,
    required this.unit,
    required this.icon,
    required this.maxStock,
    this.isSelected = true,
  });

  bool get isPerUnit => itemClass == 'PER_UNIT';
}

/// Singleton pengelola keranjang peminjaman di seluruh aplikasi
class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();

  final List<CartItem> _items = [
    // Default item demonstrasi sesuai alur SOP
    CartItem(
      id: 'CAM-RPL-004',
      name: 'Kamera DSLR Canon EOS 200D Kit',
      category: 'Multimedia & DKV',
      itemClass: 'PER_UNIT',
      quantity: 1,
      unit: 'unit',
      icon: Icons.camera_alt_outlined,
      maxStock: 3,
      isSelected: true,
    ),
    CartItem(
      id: 'BHP-DKV-007',
      name: 'Konektor RJ45 Cat6 Belden',
      category: 'Bahan Habis Pakai',
      itemClass: 'CONSUMABLE',
      quantity: 5,
      unit: 'pcs',
      icon: Icons.cable_rounded,
      maxStock: 85,
      isSelected: true,
    ),
  ];

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalCount => _items.fold(0, (sum, it) => sum + it.quantity);
  int get itemCount => _items.length;
  bool get isEmpty => _items.isEmpty;

  // Seleksi item seperti keranjang Shopee / Tokopedia
  List<CartItem> get selectedItems => _items.where((it) => it.isSelected).toList();
  int get selectedItemCount => selectedItems.length;
  int get selectedTotalQuantity => selectedItems.fold(0, (sum, it) => sum + it.quantity);
  bool get isAllSelected => _items.isNotEmpty && _items.every((it) => it.isSelected);

  int get selectedPerUnitCount =>
      selectedItems.where((it) => it.isPerUnit).fold(0, (sum, it) => sum + it.quantity);
  int get selectedConsumableCount =>
      selectedItems.where((it) => !it.isPerUnit).fold(0, (sum, it) => sum + it.quantity);

  void toggleSelection(String id) {
    final idx = _items.indexWhere((it) => it.id == id);
    if (idx >= 0) {
      _items[idx].isSelected = !_items[idx].isSelected;
      notifyListeners();
    }
  }

  void selectAll(bool selected) {
    for (final it in _items) {
      it.isSelected = selected;
    }
    notifyListeners();
  }

  void removeSelected() {
    _items.removeWhere((it) => it.isSelected);
    notifyListeners();
  }

  void addItem({
    required String id,
    required String name,
    required String category,
    required String itemClass,
    required int quantity,
    required String unit,
    required IconData icon,
    required int maxStock,
  }) {
    final existingIndex = _items.indexWhere((it) => it.id == id);
    if (existingIndex >= 0) {
      final current = _items[existingIndex];
      final newQty = current.quantity + quantity;
      current.quantity = newQty > maxStock ? maxStock : newQty;
      current.isSelected = true; // Auto check saat barang ditambah lagi
    } else {
      _items.add(
        CartItem(
          id: id,
          name: name,
          category: category,
          itemClass: itemClass,
          quantity: quantity > maxStock ? maxStock : quantity,
          unit: unit,
          icon: icon,
          maxStock: maxStock,
          isSelected: true,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(String id, int newQty) {
    final idx = _items.indexWhere((it) => it.id == id);
    if (idx >= 0) {
      if (newQty <= 0) {
        _items.removeAt(idx);
      } else {
        final max = _items[idx].maxStock;
        _items[idx].quantity = newQty > max ? max : newQty;
      }
      notifyListeners();
    }
  }

  void removeItem(String id) {
    _items.removeWhere((it) => it.id == id);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
