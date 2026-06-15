import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../database/db_helper.dart';
import '../widgets/sidebar.dart';
import '../widgets/produk_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  int selectedIndex = 0;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    loadProducts();
    autoConnectPrinter();
    _loadAdminPin(); // 🔥 AUTO CONNECT
  }


  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    uangController.dispose();
    searchController.dispose();

    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_adminPin == null) {
      _loadAdminPin();
    }
  }

  // Ganti variabel ini di class _KasirScreenState
  String? _adminPin; // cache di memory


  Future<void> _loadAdminPin() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString("admin_pin");

    setState(() {
      _adminPin = pin;
    });
  }

  Future<void> _handleAdminAccess(int indexTujuan) async {
    if (_adminPin == null) {
      // Belum ada PIN → langsung buka halaman Kelola Produk
      setState(() => selectedIndex = indexTujuan);
    } else {
      // Sudah ada PIN → minta verifikasi
      _showEnterPinDialog(indexTujuan);
    }
  }


  void _showEnterPinDialog(int indexTujuan) {
    final pinController = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (context) =>
          StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text("Masukkan PIN"),
                content: TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  obscureText: obscure,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: "PIN Admin",
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Batal"),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (pinController.text == _adminPin) {
                        Navigator.pop(context);
                        setState(() => selectedIndex = indexTujuan);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("PIN salah"),
                              backgroundColor: Colors.red),
                        );
                      }
                    },
                    child: const Text("Masuk"),
                  ),
                ],
              );
            },
          ),
    );
  }

  Future<void> autoConnectPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedMac = prefs.getString("printer_mac");

    if (savedMac != null) {
      bool connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: savedMac,
      );

      if (connected) {
        setState(() => selectedPrinterMac = savedMac);
        print("✅ Auto connect berhasil");
      } else {
        print("❌ Auto connect gagal");
      }
    }
  }



  // ==================== SEMUA DIALOG PIN (Anti Overflow) ====================

  void _showCreatePinDialog(int indexTujuan) {
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Buat PIN Admin",
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text("Buat PIN minimal 4 digit"),
                    const SizedBox(height: 24),

                    TextField(
                      controller: newPinController,
                      keyboardType: TextInputType.number,
                      obscureText: obscureNew,
                      maxLength: 6,
                      decoration: InputDecoration(
                        labelText: "PIN Baru",
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscureNew ? Icons.visibility_off : Icons
                              .visibility),
                          onPressed: () =>
                              setDialogState(() => obscureNew = !obscureNew),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: confirmPinController,
                      keyboardType: TextInputType.number,
                      obscureText: obscureConfirm,
                      maxLength: 6,
                      decoration: InputDecoration(
                        labelText: "Konfirmasi PIN",
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () =>
                              setDialogState(() =>
                              obscureConfirm = !obscureConfirm),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Batal"),
                          ),
                        ),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final pin = newPinController.text.trim();
                              final confirm = confirmPinController.text
                                  .trim();

                              if (pin.isEmpty || confirm.isEmpty ||
                                  pin != confirm) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text(
                                      "PIN dan konfirmasi tidak cocok"),
                                      backgroundColor: Colors.red),
                                );
                                return;
                              }
                              if (pin.length < 4) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text("PIN minimal 4 digit"),
                                      backgroundColor: Colors.red),
                                );
                                return;
                              }

                              final prefs = await SharedPreferences
                                  .getInstance();
                              await prefs.setString("admin_pin", pin);

                              setState(() => _adminPin = pin);
                              Navigator.pop(context);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("✅ PIN berhasil dibuat"),
                                    backgroundColor: Colors.green),
                              );
                            },
                            child: const Text("Simpan PIN"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showChangePinDialog() {
    final oldPinController = TextEditingController();
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    bool obscureOld = true,
        obscureNew = true,
        obscureConfirm = true;

    showDialog(
      context: context,
      barrierDismissible: false,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Ubah PIN",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: oldPinController,
                        keyboardType: TextInputType.number,
                        obscureText: obscureOld,

                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: "PIN Lama",
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureOld
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setDialogState(() => obscureOld = !obscureOld),
                          ),
                        ),
                      ),


                      const SizedBox(height: 14),

                      TextField(
                        controller: newPinController,
                        keyboardType: TextInputType.number,
                        obscureText: obscureNew,
                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: "PIN Baru",
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setDialogState(() => obscureNew = !obscureNew),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: confirmPinController,
                        keyboardType: TextInputType.number,
                        obscureText: obscureConfirm,
                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: "Konfirmasi PIN",
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setDialogState(
                                      () => obscureConfirm = !obscureConfirm,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Batal"),
                  ),

                  ElevatedButton(
                    onPressed: () async {
                      // simpan PIN
                    },
                    child: const Text("Simpan"),
                  ),
                ],
              );
            },
          );
      },
    );
  }

  void _showPinMenuDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Kelola PIN"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.visibility, color: Colors.blue),
                  title: const Text("Lihat PIN Saat Ini"),
                  onTap: () {
                    Navigator.pop(context);
                    _showViewPinDialog();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit, color: Colors.orange),
                  title: const Text("Ubah PIN"),
                  onTap: () {
                    Navigator.pop(context);
                    _showChangePinDialog();
                  },
                ),
              ],
            ),
          ),
    );
  }

  void _showViewPinDialog() {
    final codeController = TextEditingController();
    bool obscure = true;

    showDialog(
          context: context,
            builder: (context) =>
          StatefulBuilder(
            builder: (context, setDialogState) {
              return AnimatedPadding(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom * 0.20,
                ),
                child: Dialog(
                  insetPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              "Lihat PIN",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              "Hubungi Developer",
                              style: TextStyle(color: Colors.grey),
                            ),

                            const SizedBox(height: 24),

                            TextField(
                              controller: codeController,
                              keyboardType: TextInputType.number,
                              obscureText: obscure,
                              maxLength: 6,
                              decoration: InputDecoration(
                                labelText: "Secret Code",
                                hintText: "******",
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    obscure
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                  onPressed: () {
                                    setDialogState(() {
                                      obscure = !obscure;
                                    });
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text("Batal"),
                                  ),
                                ),

                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      if (codeController.text.trim() == "220404") {
                                        Navigator.pop(context);
                                        _showCurrentPinDialog();
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text("Secret Code salah"),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    child: const Text("Verifikasi"),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  void _showCurrentPinDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              // ← Dibatasi ketat
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "PIN Admin Anda",
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      "PIN Anda saat ini:",
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Text(
                        _adminPin ?? "-",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 12,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    const Text(
                      "Simpan / Ubah PIN dengan Aman",
                      style: TextStyle(color: Colors.red, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                            "Tutup", style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }


  // ================= POP UP DETAIL PRODUK + PLUS MINUS =================
  void _showProductDetail(Map<String, dynamic> produk) {
    int cartIndex = cart.indexWhere((item) => item['name'] == produk['name']);

    int qty = cartIndex != -1 ? cart[cartIndex]['qty'] : 1;

    showDialog(
      context: context,
      builder: (context) =>
          StatefulBuilder(
            builder: (context, setDialogState) {
              return Dialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: 420,
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Gambar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: produk['image'] != null
                              ? Image.file(
                            File(produk['image']),
                            height: 260,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                              : Container(
                            height: 260,
                            color: Colors.grey[300],
                            child: const Icon(
                                Icons.image_not_supported, size: 100),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          produk['name'] ?? 'Produk',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          formatRupiah(produk['price'] ?? 0),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.green,
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ================= TOMBOL PLUS MINUS =================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: () {
                                if (qty > 1) {
                                  setDialogState(() => qty--);

                                  setState(() {
                                    if (cartIndex != -1) {
                                      cart[cartIndex]['qty']--;
                                    }
                                  });
                                } else {
                                  // kalau 1 lalu dikurangi → hapus dari cart
                                  setState(() {
                                    if (cartIndex != -1) {
                                      cart.removeAt(cartIndex);
                                    }
                                  });
                                  Navigator.pop(context);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade400,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.remove, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              "$qty",
                              style: const TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 20),
                            GestureDetector(
                              onTap: () {
                                setDialogState(() => qty++);

                                setState(() {
                                  if (cartIndex != -1) {
                                    cart[cartIndex]['qty']++;
                                  } else {
                                    cart.add({
                                      "name": produk['name'],
                                      "price": produk['price'],
                                      "image": produk['image'],
                                      "qty": 1,
                                    });
                                    cartIndex = cart.length - 1;
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade400,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.add, color: Colors.white),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 30),

                        // Tombol Aksi
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text(
                                    "Tutup", style: TextStyle(fontSize: 16)),
                              ),
                            ),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () {
                                  setState(() {
                                    if (cartIndex != -1) {
                                      cart[cartIndex]['qty'] = qty;
                                    } else {
                                      cart.add({
                                        "name": produk['name'],
                                        "price": produk['price'],
                                        "image": produk['image'],
                                        "qty": qty,
                                      });
                                    }
                                  });

                                  Navigator.pop(context);
                                },
                                child: const Text("Tambah ke Keranjang",
                                    style: TextStyle(fontSize: 16)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  //ambil database
  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await DBHelper.database;
    return await db.query('products');
  }

  String _selectedFilter = "Semua"; // ← Tambahkan ini
  Widget _buildFilterChip(String label, String value) {
    bool isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
      ),
    );
  }

  List<Map<String, dynamic>> _filterTransactions(
      List<Map<String, dynamic>> data, String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day); // Reset jam ke 00:00

    switch (filter) {
      case "Hari Ini":
        return data.where((item) {
          if (item['created_at'] == null) return false;
          final created = DateTime.parse(item['created_at']);
          final createdDate = DateTime(
              created.year, created.month, created.day);
          return createdDate.isAtSameMomentAs(today);
        }).toList();

      case "Minggu Ini":
      // Mulai dari hari Senin minggu ini
        final weekday = now.weekday; // 1 = Senin, 7 = Minggu
        final startOfWeek = today.subtract(Duration(days: weekday - 1));

        return data.where((item) {
          if (item['created_at'] == null) return false;
          final created = DateTime.parse(item['created_at']);
          final createdDate = DateTime(
              created.year, created.month, created.day);

          return createdDate.isAfter(
              startOfWeek.subtract(const Duration(days: 1))) &&
              createdDate.isBefore(startOfWeek.add(const Duration(days: 7)));
        }).toList();

      case "Bulan Ini":
        return data.where((item) {
          if (item['created_at'] == null) return false;
          final created = DateTime.parse(item['created_at']);
          return created.year == now.year && created.month == now.month;
        }).toList();

      case "Tahun Ini":
        return data.where((item) {
          if (item['created_at'] == null) return false;
          final created = DateTime.parse(item['created_at']);
          return created.year == now.year;
        }).toList();

      default: // Semua
        return data;
    }
  }

  String _formatDateHeader(String dateStr) {
    DateTime date = DateTime.parse(dateStr);
    return "${date.day} ${_getMonthName(date.month)} ${date.year}";
  }

  String _getMonthName(int month) {
    const months = [
      "Januari",
      "Februari",
      "Maret",
      "April",
      "Mei",
      "Juni",
      "Juli",
      "Agustus",
      "September",
      "Oktober",
      "November",
      "Desember"
    ];
    return months[month - 1];
  }


  // Pop-up Detail Transaksi + Print
  void _showTransactionDetail(Map<String, dynamic> transaksi) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Detail Transaksi"),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text("Jam: ${transaksi['jam']}"),
                  Text("Pelanggan: ${transaksi['nama'] ?? 'Umum'}"),
                  const SizedBox(height: 12),
                  const Text("Daftar Barang:",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(transaksi['produk'] ?? '-'),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("TOTAL",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        formatRupiah(transaksi['total']),
                        style: const TextStyle(fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Tutup"),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.print),
                label: const Text("Cetak Struk"),
                onPressed: () {
                  Navigator.pop(context);
                  printStruk(transaksi);
                },
              ),
            ],
          ),
    );
  }


  // ================= EDIT PRODUK =================
  void _showEditDialog(Map<String, dynamic> produkLama) {
    // Isi form dengan data lama
    namaController.text = produkLama['name'];
    hargaController.text = produkLama['price'].toString();
    selectedImage =
    produkLama['image'] != null ? File(produkLama['image']) : null;

    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Edit Produk"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: pickImage,
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: selectedImage == null
                          ? const Center(
                          child: Text("Ketuk untuk ganti gambar"))
                          : Image.file(selectedImage!, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: namaController,
                    decoration: const InputDecoration(labelText: "Nama Produk"),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hargaController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Harga"),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await _updateProduk(produkLama['id']); // id dari database
                },
                child: const Text("Simpan Perubahan"),
              ),
            ],
          ),
    );
  }

  Future<void> _updateProduk(int id) async {
    String nama = namaController.text.trim();
    int harga = int.tryParse(hargaController.text) ?? 0;

    if (nama.isEmpty || harga == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Nama dan harga tidak boleh kosong")),
      );
      return;
    }

    final db = await DBHelper.database;
    await db.update(
      'products',
      {
        "name": nama,
        "price": harga,
        "image": selectedImage?.path,
        "updated_at": DateTime.now().toIso8601String(),
      },
      where: "id = ?",
      whereArgs: [id],
    );

    await loadProducts(); // refresh daftar produk

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Produk berhasil diupdate"),
        backgroundColor: Colors.green,
      ),
    );


    // Reset form
    namaController.clear();
    hargaController.clear();
    selectedImage = null;
  }

  // Data
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> cart = [];
  List<Map<String, dynamic>> antrianPesanan = [];

  // Controllers
  final TextEditingController namaController = TextEditingController();
  final TextEditingController hargaController = TextEditingController();
  final TextEditingController uangController = TextEditingController();
  final TextEditingController searchController = TextEditingController();
  final TextEditingController namaCustomerController = TextEditingController();

  String searchQuery = "";

  Future<void> insertProduct(Map<String, dynamic> data) async {
    final db = await DBHelper.database;
    await db.insert('products', data);
  }

  Future<void> loadProducts([String keyword = ""]) async {
    final data = await getProducts();

    setState(() {
      products = data;
    });
  }

  // Image Picker
  File? selectedImage;
  final ImagePicker picker = ImagePicker();

  // ================= THERMAL PRINTER =================
  String? selectedPrinterMac; // Simpan alamat MAC printer

  Future<void> scanAndConnectPrinter() async {
    // Minta izin
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.location.request();

    final printers = await PrintBluetoothThermal.pairedBluetooths;

    if (printers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak menemukan printer Bluetooth")),
      );
      return;
    }

    // Tampilkan dialog pilih printer
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Pilih Printer Thermal"),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: printers.length,
                itemBuilder: (context, index) {
                  final printer = printers[index];
                  return ListTile(
                      title: Text(
                        printer.name.isNotEmpty
                            ? printer.name
                            : "Unknown Printer",
                      ),
                      subtitle: Text(printer.macAdress),
                      onTap: () async {
                        Navigator.pop(context);
                        bool connected = await PrintBluetoothThermal.connect(
                          macPrinterAddress: printer.macAdress,
                        );

                        if (connected) {
                          setState(() =>
                          selectedPrinterMac = printer.macAdress);

                          // 🔥 SIMPAN KE STORAGE
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setString(
                              "printer_mac", printer.macAdress);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Terhubung ke ${printer
                                .name}")),
                          );
                        }
                      }
                  );
                },
              ),
            ),
          ),
    );
  }

  Future<void> printStruk(Map<String, dynamic> pesanan) async {
    if (selectedPrinterMac == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Printer belum terhubung")),
      );
      return;
    }

    bool isConnected = await PrintBluetoothThermal.connectionStatus;
    if (!isConnected) {
      // Optional: reconnect
      if (selectedPrinterMac != null) {
        await PrintBluetoothThermal.connect(
            macPrinterAddress: selectedPrinterMac!);
      }
    }

    StringBuffer buffer = StringBuffer();
    buffer.writeln("TOKO ANDA");
    buffer.writeln("Struk Pembelian");
    buffer.writeln("--------------------");
    buffer.writeln("Jam: ${pesanan['jam']}");
    buffer.writeln("Customer: ${pesanan['nama'] ?? 'Umum'}");
    buffer.writeln("");

    for (var item in pesanan['items'] ?? []) {
      buffer.writeln(
          "${item['qty']}x ${item['name']} @ ${formatRupiah(item['price'])}");
      buffer.writeln("   Subtotal: ${formatRupiah(
          (item['price'] as int) * (item['qty'] as int))}");
    }

    buffer.writeln("--------------------");
    buffer.writeln("TOTAL: ${formatRupiah(pesanan['total'])}");
    buffer.writeln("\nTerima kasih 🙏");

    final result = await PrintBluetoothThermal.writeBytes(buffer
        .toString()
        .codeUnits);

    if (result != "true") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal mencetak struk")),
      );
    }
  }

  // ================= FORMAT & HELPER =================
  String formatRupiah(int value) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(value);
  }

  int getTotal() {
    return cart.fold<int>(
      0,
          (sum, item) => sum + (item['price'] as int) * (item['qty'] as int),
    );
  }

  int getKembalian() {
    int uang = int.tryParse(uangController.text) ?? 0;
    return uang - getTotal();
  }

  // ================= IMAGE & PRODUK =================
  Future<void> pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        selectedImage = File(picked.path);
      });
    }
  }

  Future<void> tambahProduk() async {
    String nama = namaController.text.trim();
    int harga = int.tryParse(hargaController.text) ?? 0;

    if (nama.isEmpty || harga == 0 || selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi semua data")),
      );
      return;
    }

    await insertProduct({
      "name": nama,
      "price": harga,
      "image": selectedImage!.path,
      "updated_at": DateTime.now().toIso8601String(),
      "synced": 0,
    });

    await loadProducts();

    namaController.clear();
    hargaController.clear();
    selectedImage = null;
  }

  // ================= CART =================
  void addToCart(Map<String, dynamic> product) {
    int index = cart.indexWhere((item) => item['name'] == product['name']);

    setState(() {
      if (index != -1) {
        cart[index]['qty']++;
      } else {
        cart.add({
          "name": product['name'],
          "price": product['price'],
          "image": product['image'],
          "qty": 1,
        });
      }
    });
  }

  void decreaseQty(int index) {
    setState(() {
      if (cart[index]['qty'] > 1) {
        cart[index]['qty']--;
      } else {
        cart.removeAt(index);
      }
    });
  }

  // ================= PESANAN =================
  void prosesPesanan() async {
    if (cart.isEmpty) return;

    final total = getTotal();
    final kembalian = getKembalian();

    // Validasi uang bayar
    if (kembalian < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang yang dibayarkan kurang!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Konfirmasi sebelum proses
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Konfirmasi Pesanan"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Total: ${formatRupiah(total)}"),
                Text("Bayar: ${formatRupiah(
                    int.tryParse(uangController.text) ?? 0)}"),
                Text("Kembalian: ${formatRupiah(kembalian)}"),
                const SizedBox(height: 16),
                const Text("Proses pesanan ini?"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("YA, PROSES"),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    // Proses pesanan
    final now = DateTime.now();
    String jam = "${now.hour.toString().padLeft(2, '0')}:${now.minute
        .toString()
        .padLeft(2, '0')}";

    String produkList = cart
        .map((item) => "${item['qty']}x ${item['name']}")
        .join(", ");

    setState(() {
      antrianPesanan.add({
        "id": DateTime
            .now()
            .millisecondsSinceEpoch,
        "jam": jam,
        "nama": namaCustomerController.text
            .trim()
            .isEmpty
            ? "Umum"
            : namaCustomerController.text.trim(),
        // Bisa diubah jadi input nama pelanggan nanti
        "produk": produkList,
        "total": total,
        "items": List.from(cart),
      });

      cart.clear();
      namaCustomerController.clear(); // 🔥 reset nama
      uangController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("✅ Pesanan berhasil diproses"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Pop-up Konfirmasi Cancel
  void showCancelConfirmation(int index) {
    final pesanan = antrianPesanan[index];

    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Batalkan Pesanan?"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Customer: ${pesanan['nama']}"),
                const SizedBox(height: 8),
                Text(
                  pesanan['produk'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text("Apakah Anda yakin ingin membatalkan pesanan ini?"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Tidak"),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () {
                  Navigator.pop(context);
                  _cancelPesanan(index);
                },
                child: const Text("Ya, Batalkan"),
              ),
            ],
          ),
    );
  }

  void _cancelPesanan(int index) {
    setState(() {
      antrianPesanan.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Pesanan dibatalkan"),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _deleteProduk(int id) async {
    final db = await DBHelper.database;

    await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );

    await loadProducts(); // 🔥 refresh list

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Produk berhasil dihapus"),
        backgroundColor: Colors.red,
      ),
    );
  }


  // Delete database
  void _showDeleteConfirmation(Map<String, dynamic> produk) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Hapus Produk"),
            content: Text("Yakin ingin menghapus '${produk['name']}'?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Batal"),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () async {
                  Navigator.pop(context);
                  await _deleteProduk(produk['id']);
                },
                child: const Text("Hapus"),
              ),
            ],
          ),
    );
  }


  //konfirmasi delete database
  void konfirmasiPesanan(int index) async {
    final pesanan = antrianPesanan[index];

    await DBHelper.insertRiwayat({
      "jam": pesanan['jam'],
      "nama": pesanan['nama'],
      "produk": pesanan['produk'],
      "total": pesanan['total'],
      "created_at": DateTime.now().toIso8601String(),
    });

    setState(() {
      antrianPesanan.removeAt(index);
    });

    printStruk(pesanan);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Pesanan disimpan ke database"),
        backgroundColor: Colors.green,
      ),
    );
  }


  // ================= HALAMAN KASIR =================

  Widget buildKasirPage() {
    List<Map<String, dynamic>> filteredProducts = products.where((p) {
      return p['name'].toString().toLowerCase().contains(
          searchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: SizedBox(
            height: 40,
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: "Cari produk...",
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: filteredProducts.isEmpty
              ? const Center(child: Text("Produk tidak ditemukan"))
              : GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.of(context).size.width < 700 ? 2 : 4,
              childAspectRatio: MediaQuery.of(context).size.width < 700 ? 0.75 : 0.9,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: filteredProducts.length,
            itemBuilder: (context, index) {
              final p = filteredProducts[index];

              final cartIndex = cart.indexWhere((item) =>
              item['name'] == p['name']);
              final qty = cartIndex != -1 ? cart[cartIndex]['qty'] as int : 0;

              return ProdukCard(
                nama: p['name'],
                harga: p['price'],
                image: p['image'] != null ? File(p['image']) : null,
                qty: qty,
                onAdd: () => addToCart(p),
                onRemove: () {
                  if (cartIndex != -1) decreaseQty(cartIndex);
                },
                onTap: () => _showProductDetail(p), // ← Pastikan ini ada
              );
            },
          ),
        ),
      ],
    );
  }


  // ================= HALAMAN TAMBAH & KELOLA PRODUK =================

  Widget buildInputPage() {
    List<Map<String, dynamic>> filteredProducts = products.where((p) {
      final name = p['name'].toString().toLowerCase();
      return name.contains(searchQuery.toLowerCase());
    }).toList();

    return Row(
      children: [
        // ================= SISI KIRI - FORM =================
        Expanded(
          flex: 1,
          child: Container(
            color: Colors.white,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Tambah Produk Baru",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Isi data produk dengan lengkap",
                    style: TextStyle(fontSize: 15, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 24),

                  // Gambar
                  GestureDetector(
                    onTap: pickImage,
                    child: Container(
                      height: 150, // dikecilkan
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: selectedImage == null
                          ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 40,
                              color: Colors.grey),
                          SizedBox(height: 8),
                          Text("Pilih Gambar Produk", style: TextStyle(
                              fontSize: 13)),
                        ],
                      )
                          : ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(selectedImage!, fit: BoxFit.cover),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: namaController,
                    decoration: InputDecoration(
                      labelText: "Nama Produk",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: hargaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Harga (Rp)",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isLoading ? null : tambahProduk,
                      child: const Text("SIMPAN PRODUK",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const SizedBox(height: 40), // ruang aman di bawah
                ],
              ),
            ),
          ),
        ),

        // ================= SISI KANAN - DAFTAR PRODUK =================
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.grey[100],
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: searchController,
                    onChanged: (value) => setState(() => searchQuery = value),
                    decoration: InputDecoration(
                      hintText: "Cari produk...",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          searchController.clear();
                          setState(() => searchQuery = "");
                        },
                      )
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: filteredProducts.isEmpty
                      ? const Center(child: Text("Tidak ada produk ditemukan"))
                      : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final p = filteredProducts[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius
                            .circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: p['image'] != null
                                ? Image.file(File(p['image']), width: 55,
                                height: 55,
                                fit: BoxFit.cover)
                                : const Icon(
                                Icons.image_not_supported, size: 55),
                          ),
                          title: Text(p['name'], style: const TextStyle(
                              fontWeight: FontWeight.w600)),
                          subtitle: Text(formatRupiah(p['price'])),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(
                                  Icons.edit, color: Colors.blue),
                                  onPressed: () => _showEditDialog(p)),
                              IconButton(icon: const Icon(
                                  Icons.delete, color: Colors.red),
                                  onPressed: () => _showDeleteConfirmation(p)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }


  // ================= HALAMAN RIWAYAT - PROFESSIONAL UI =================
  Widget buildRiwayatPage() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DBHelper.getRiwayat(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        List<Map<String, dynamic>> allData = snapshot.data!;

        // Filter data
        List<Map<String, dynamic>> filteredData = _filterTransactions(
            allData, _selectedFilter);

        int totalPenjualan = filteredData.fold<int>(
          0,
              (sum, item) => sum + (item['total'] as int),
        );

        // Group by date
        Map<String, List<Map<String, dynamic>>> groupedByDate = {};
        for (var item in filteredData) {
          String dateKey = item['created_at']?.substring(0, 10) ?? "Unknown";
          groupedByDate.putIfAbsent(dateKey, () => []);
          groupedByDate[dateKey]!.add(item);
        }

        return Column(
          children: [
            // Header & Total
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Riwayat Transaksi",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "Total: ${formatRupiah(totalPenjualan)}",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip("Hari Ini", "Hari Ini"),
                    _buildFilterChip("Minggu Ini", "Minggu Ini"),
                    _buildFilterChip("Bulan Ini", "Bulan Ini"),
                    _buildFilterChip("Tahun Ini", "Tahun Ini"),
                    _buildFilterChip("Semua", "Semua"),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),

            // Daftar Riwayat
            Expanded(
              child: filteredData.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 80,
                        color: Colors.grey),
                    SizedBox(height: 16),
                    Text("Belum ada transaksi", style: TextStyle(fontSize: 18)),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: groupedByDate.length,
                itemBuilder: (context, index) {
                  String date = groupedByDate.keys.elementAt(index);
                  List<
                      Map<String, dynamic>> transactions = groupedByDate[date]!;

                  int dailyTotal = transactions.fold<int>(
                    0,
                        (sum, item) => sum + (item['total'] as int),
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Tanggal
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 20, 8, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDateHeader(date),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              formatRupiah(dailyTotal),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Daftar transaksi di hari tersebut
                      ...transactions.map((item) =>
                          Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: const Icon(
                                  Icons.receipt, color: Colors.blue, size: 32),
                              title: Text(
                                item['produk'] ?? '-',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                "Jam: ${item['jam']} • ${item['nama'] ??
                                    'Pelanggan'}",
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              trailing: Text(
                                "Total",
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                ),
                              ),
                              onTap: () => _showTransactionDetail(item),
                            ),
                          )),

                      const SizedBox(height: 8),
                      const Divider(),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ================= CART SECTION (Pindahkan ke sini) =================
  Widget buildCartSection(double screenWidth) {
    final total = getTotal();
    final kembalian = getKembalian();
    final totalItem = cart.fold<int>(0, (sum, item) => sum + (item['qty'] as int));

    return Container(
      constraints: const BoxConstraints(maxHeight: 230),
      padding: EdgeInsets.all(screenWidth < 500 ? 10 : 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(blurRadius: 10, color: Colors.black26, offset: Offset(0, -2)),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cart.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: cart.length,
                  itemBuilder: (context, index) {
                    final item = cart[index];
                    return GestureDetector(
                      onTap: () {
                        final product = products.firstWhere(
                              (p) => p['name'] == item['name'],
                          orElse: () => item,
                        );
                        _showProductDetail(product);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Text(
                          "${item['qty']}x ${item['name']}",
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 8),


            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  "Total: ${formatRupiah(total)}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  "$totalItem item",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: namaCustomerController,
                    decoration: InputDecoration(
                      labelText: "Customer",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),

                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: uangController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: "Bayar",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Kembalian"),
                    Text(formatRupiah(kembalian)),
                  ],
                ),

                ElevatedButton(
                  onPressed: (cart.isEmpty || kembalian < 0)
                      ? null
                      : prosesPesanan,
                  child: const Text("PROSES"),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }


  // ================= MAIN BUILD =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF5F7FA),
      body: LayoutBuilder(
            builder: (context, constraints) {
              final double screenWidth = constraints.maxWidth;

              // Optimasi untuk Oppo A78 (layar kecil)
              double sidebarWidth = screenWidth < 700 ? 110 : 180;

              return Row(
                children: [
                  // SIDEBAR
                  SizedBox(
                    width: sidebarWidth,
                    child: Sidebar(
                      selectedIndex: selectedIndex,
                      onItemSelected: (i) {
                        if (i == 3) {
                          if (_adminPin == null) {
                            _showCreatePinDialog(3);
                          } else {
                            _showPinMenuDialog();
                          }
                          return;
                        } else if (i == 1) {
                          _handleAdminAccess(i);
                          return;
                        } else {
                          setState(() => selectedIndex = i);
                        }
                      },
                    ),
                  ),

                  // KONTEN UTAMA
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        // Header
                        Container(
                          height: screenWidth < 500 ? 82 : 110,
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth < 500 ? 12 : 20,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                            ),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(40),
                              bottomRight: Radius.circular(25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "Dashboard Kasir",
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),

                              IconButton(
                                icon: const Icon(Icons.print, color: Colors.white),
                                onPressed: scanAndConnectPrinter,
                              ),
                            ],
                          )
                        ),

                        // Halaman Utama (Kasir / Input / Riwayat)
                        Expanded(
                          child: selectedIndex == 0
                              ? buildKasirPage()
                              : selectedIndex == 1
                              ? buildInputPage()
                              : selectedIndex == 2
                              ? buildRiwayatPage()
                              : const SizedBox.shrink(),
                        ),

                        // Keranjang
                        if (cart.isNotEmpty) buildCartSection(screenWidth),
                      ],
                    ),
                  ),

                  // ANTRIAN PESANAN (hanya muncul di layar lebar)
                  if (antrianPesanan.isNotEmpty && screenWidth > 700)
                    SizedBox(
                      width: 320,
                      child: Container(
                        color: Colors.white,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                border: Border(bottom: BorderSide(color: Colors.grey, width: 0.5)),
                              ),
                              child: const Text(
                                "Antrian Pesanan",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Expanded(
                              child: ListView.builder(
                                itemCount: antrianPesanan.length,
                                itemBuilder: (context, index) {
                                  final pesanan = antrianPesanan[index];
                                  return Container(
                                    margin: const EdgeInsets.all(10),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: Colors.grey[100],
                                      border: Border.all(color: Colors.grey.shade300),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pesanan['produk'] ?? '',
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Text("Customer: ${pesanan['nama'] ?? 'Umum'}"),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              formatRupiah(pesanan['total']),
                                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                                            ),
                                            Row(
                                              children: [
                                                IconButton(
                                                  icon: const Icon(Icons.close, color: Colors.red, size: 20),
                                                  onPressed: () => showCancelConfirmation(index),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.check, color: Colors.green, size: 20),
                                                  onPressed: () => konfirmasiPesanan(index),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },

      ),
    );
  }

}







