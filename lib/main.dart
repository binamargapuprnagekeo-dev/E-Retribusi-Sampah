import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart'; // Tambahkan ini untuk fitur copy/salin

void main() {
  runApp(const RetribusiApp());
}

class RetribusiApp extends StatelessWidget {
  const RetribusiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Retribusi Nagekeo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        primaryColor: const Color(0xFF2563EB),
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
      ),
      // PERUBAHAN: Sekarang aplikasi dimulai dari SplashScreen, bukan langsung Form
      home: const SplashScreen(),
    );
  }
}

// ==========================================
// 1. LAYAR PEMBUKA (SPLASH SCREEN)
// ==========================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Mengatur waktu tunggu 3 detik sebelum pindah ke menu utama
    Timer(const Duration(seconds: 3), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const PembayaranForm()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          // Warna gradasi biru elegan ala BRImo / Livin
          gradient: LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Lingkaran Putih untuk Logo
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10))
                  ]),
              child: const Icon(Icons.recycling,
                  size: 80, color: Color(0xFF2563EB)),
            ),
            const SizedBox(height: 32),
            const Text("E-RETRIBUSI",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2)),
            const SizedBox(height: 8),
            const Text("Dinas PUPR Kab. Nagekeo",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 64),
            // Indikator Loading Putaran
            const CircularProgressIndicator(
                color: Colors.white, strokeWidth: 3),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. MENU UTAMA (TIDAK ADA LOGIKA YANG DIUBAH)
// ==========================================
class PembayaranForm extends StatefulWidget {
  const PembayaranForm({super.key});

  @override
  State<PembayaranForm> createState() => _PembayaranFormState();
}

class _PembayaranFormState extends State<PembayaranForm> {
  // GANTI DENGAN URL APPS SCRIPT ANDA DI SINI
  final String baseUrl =
      "https://script.google.com/macros/s/AKfycbyJUKESFpH8wYr7VLWpn8k8127XWMvN5K0JZB_Ca1HlErEYoBXFv7tHY2-UEeyKh2Q/exec";

  bool isLoading = true;
  bool isUploading = false;
  Map<String, dynamic> dataMaster = {};

  String? selectedKelurahan;
  String? selectedNama;
  int tarifPerBulan = 0;
  String kategoriDaya = "";

  String jenisPeriode = "1bulan";
  String? selectedBulanTunggal;
  String selectedTahunFull = "2026";
  DateTime? startDate;
  DateTime? endDate;

  int jumlahBulan = 0;
  int totalBayar = 0;
  String infoPeriodeText = "";
  String? metodePembayaran;

  XFile? fileBukti;
  final ImagePicker _picker = ImagePicker();

  final List<String> listBulan = [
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

  @override
  void initState() {
    super.initState();
    fetchDataWarga();
  }

  Future<void> _bukaLink(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text("Gagal membuka tautan! Matikan Pop-up Blocker Anda.")));
      }
    }
  }

  Future<void> fetchDataWarga() async {
    try {
      var response = await http.get(Uri.parse("$baseUrl?action=getListWarga"));
      var jsonResponse = jsonDecode(response.body);
      if (jsonResponse['status'] == 'success') {
        setState(() {
          dataMaster = jsonResponse['data'];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Gagal memuat data Warga.")));
      }
    }
  }

  void hitungTarif() {
    if (tarifPerBulan == 0) {
      setState(() {
        jumlahBulan = 0;
        totalBayar = 0;
        infoPeriodeText = "";
      });
      return;
    }

    int calcBulan = 0;
    String calcInfo = "";

    if (jenisPeriode == "1bulan") {
      if (selectedBulanTunggal != null) {
        calcBulan = 1;
        calcInfo = "Bulan $selectedBulanTunggal";
      }
    } else if (jenisPeriode == "1tahun") {
      calcBulan = 12;
      calcInfo = "Tahun Penuh $selectedTahunFull";
    } else if (jenisPeriode == "rentang") {
      if (startDate != null && endDate != null) {
        if (endDate!.isAfter(startDate!) ||
            endDate!.isAtSameMomentAs(startDate!)) {
          calcBulan = ((endDate!.year - startDate!.year) * 12) +
              endDate!.month -
              startDate!.month +
              1;
          calcInfo =
              "${startDate!.day}/${startDate!.month}/${startDate!.year} s/d ${endDate!.day}/${endDate!.month}/${endDate!.year}";
        }
      }
    }

    setState(() {
      jumlahBulan = calcBulan;
      totalBayar = tarifPerBulan * jumlahBulan;
      infoPeriodeText = calcInfo;
    });
  }

  Future<void> pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        fileBukti = image;
      });
    }
  }

  Future<void> selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });
      hitungTarif();
    }
  }

  void tampilPesanPopUp(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(pesan,
          style:
              const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      backgroundColor: Colors.red.shade100,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> kirimData() async {
    if (totalBayar == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Silakan lengkapi periode pembayaran!")));
      return;
    }
    if (metodePembayaran == 'transfer' && fileBukti == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Silakan pilih file bukti transfer!")));
      return;
    }

    setState(() => isUploading = true);

    try {
      String base64Image =
          "R0lGODlhAQABAIAAAP///wAAACH5BAEAAAAALAAAAAABAAEAAAICRAEAOw==";
      String fileName = "Bayar_Langsung_Loket.gif";
      String fileMimeType = "image/gif";

      if (metodePembayaran == 'transfer' && fileBukti != null) {
        List<int> imageBytes = await fileBukti!.readAsBytes();
        base64Image = base64Encode(imageBytes);
        fileName = fileBukti!.name;
        fileMimeType = "image/jpeg";
      }

      var payload = {
        "action": "uploadBukti",
        "kelurahan": selectedKelurahan,
        "namaPelanggan": selectedNama,
        "infoPeriode": infoPeriodeText,
        "nominal": totalBayar,
        "fileBase64": base64Image,
        "fileName": fileName,
        "mimeType": fileMimeType
      };

      var response = await http.post(
        Uri.parse(baseUrl),
        body: jsonEncode(payload),
      );

      var result = jsonDecode(response.body);

      if (!mounted) {
        return;
      }

      if (result['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Data berhasil dikirim ke server!"),
            backgroundColor: Colors.green));
        setState(() {
          selectedKelurahan = null;
          selectedNama = null;
          fileBukti = null;
          tarifPerBulan = 0;
          totalBayar = 0;
          metodePembayaran = null;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Gagal: ${result['message']}"),
            backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Gagal upload! Cek koneksi Anda."),
            backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          width: 500,
          margin: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ],
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: const BoxDecoration(
                    color: Color(0xFF2563EB),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(16))),
                child: const Column(
                  children: [
                    Text("Retribusi Persampahan",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text("Dinas PUPR Kab. Nagekeo",
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _bukaLink(
                                        "https://script.google.com/macros/s/AKfycbwUiInOY0xz6SW1CQG15UO0M9UYc43jEdpHHoee_V25LlopCkM8YLdBkdkcInIq49I/exec"),
                                    icon: const Text("📖",
                                        style: TextStyle(fontSize: 16)),
                                    label: const Text("Panduan",
                                        style:
                                            TextStyle(color: Colors.black87)),
                                    style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.grey.shade50,
                                        side: BorderSide(
                                            color: Colors.grey.shade300),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10))),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _bukaLink(
                                        "https://docs.google.com/forms/d/e/1FAIpQLSe1cZJ3c3SPhIJdxQV_6BsbGhaXqHiJ1o01zS3W5jIQAg22BQ/viewform?usp=header"),
                                    icon: const Text("📝",
                                        style: TextStyle(fontSize: 16)),
                                    label: const Text("Daftar Wajib",
                                        style: TextStyle(color: Colors.blue)),
                                    style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.blue.shade50,
                                        side: BorderSide(
                                            color: Colors.blue.shade200),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10))),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildLabel("1. Kelurahan / Desa"),
                            DropdownButtonFormField<String>(
                              decoration: _inputStyle(),
                              hint: const Text("-- Pilih Kelurahan --"),
                              initialValue: selectedKelurahan,
                              isExpanded: true,
                              items: dataMaster.keys
                                  .map((kel) => DropdownMenuItem<String>(
                                      value: kel, child: Text(kel)))
                                  .toList(),
                              onChanged: (val) {
                                setState(() {
                                  selectedKelurahan = val;
                                  selectedNama = null;
                                  tarifPerBulan = 0;
                                  totalBayar = 0;
                                  metodePembayaran = null;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            _buildLabel("2. Nama Lengkap"),
                            DropdownButtonFormField<String>(
                              decoration: _inputStyle().copyWith(
                                  fillColor: selectedKelurahan == null
                                      ? Colors.grey[200]
                                      : Colors.white),
                              hint: Text(selectedKelurahan == null
                                  ? "-- Pilih Kelurahan Dahulu --"
                                  : "-- Pilih Nama --"),
                              initialValue: selectedNama,
                              isExpanded: true,
                              items: selectedKelurahan == null
                                  ? []
                                  : (dataMaster[selectedKelurahan]
                                          as Map<String, dynamic>)
                                      .keys
                                      .map((nama) => DropdownMenuItem<String>(
                                          value: nama, child: Text(nama)))
                                      .toList(),
                              onChanged: (val) {
                                setState(() {
                                  selectedNama = val;
                                  if (val != null &&
                                      selectedKelurahan != null) {
                                    var dataWarga =
                                        dataMaster[selectedKelurahan][val];
                                    tarifPerBulan = dataWarga['tarif'] ?? 0;
                                    kategoriDaya =
                                        "${dataWarga['kategori']} | ${dataWarga['daya'] != "" ? dataWarga['daya'] : 'Non-Listrik'}";
                                    hitungTarif();
                                  }
                                });
                              },
                            ),
                            if (tarifPerBulan > 0) ...[
                              const SizedBox(height: 24),
                              _buildLabel("3. Periode Pembayaran"),
                              DropdownButtonFormField<String>(
                                decoration: _inputStyle(),
                                initialValue: jenisPeriode,
                                items: const [
                                  DropdownMenuItem(
                                      value: "1bulan",
                                      child: Text("Satu Bulan Tertentu")),
                                  DropdownMenuItem(
                                      value: "rentang",
                                      child: Text(
                                          "Rentang Tanggal (Berapa Bulan)")),
                                  DropdownMenuItem(
                                      value: "1tahun",
                                      child:
                                          Text("Satu Tahun Penuh (12 Bulan)")),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    jenisPeriode = val!;
                                    hitungTarif();
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              if (jenisPeriode == "1bulan")
                                DropdownButtonFormField<String>(
                                  decoration: _inputStyle(),
                                  hint: const Text("Pilih Bulan"),
                                  initialValue: selectedBulanTunggal,
                                  items: listBulan
                                      .map((b) => DropdownMenuItem(
                                          value: b, child: Text(b)))
                                      .toList(),
                                  onChanged: (val) {
                                    setState(() {
                                      selectedBulanTunggal = val;
                                      hitungTarif();
                                    });
                                  },
                                )
                              else if (jenisPeriode == "1tahun")
                                DropdownButtonFormField<String>(
                                  decoration: _inputStyle(),
                                  initialValue: selectedTahunFull,
                                  items: ["2024", "2025", "2026"]
                                      .map((y) => DropdownMenuItem(
                                          value: y, child: Text("Tahun $y")))
                                      .toList(),
                                  onChanged: (val) {
                                    setState(() {
                                      selectedTahunFull = val!;
                                      hitungTarif();
                                    });
                                  },
                                )
                              else if (jenisPeriode == "rentang")
                                Row(
                                  children: [
                                    Expanded(
                                        child: InkWell(
                                            onTap: () =>
                                                selectDate(context, true),
                                            child: Container(
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                    border: Border.all(
                                                        color: Colors
                                                            .grey.shade300),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8)),
                                                child: Text(startDate == null
                                                    ? "Mulai..."
                                                    : "${startDate!.day}/${startDate!.month}/${startDate!.year}")))),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: InkWell(
                                            onTap: () =>
                                                selectDate(context, false),
                                            child: Container(
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                    border: Border.all(
                                                        color: Colors
                                                            .grey.shade300),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8)),
                                                child: Text(endDate == null
                                                    ? "Sampai..."
                                                    : "${endDate!.day}/${endDate!.month}/${endDate!.year}")))),
                                  ],
                                ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.indigo.shade50,
                                    border: Border.all(
                                        color: Colors.indigo.shade200),
                                    borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("RINCIAN TAGIHAN ($kategoriDaya)",
                                        style: const TextStyle(
                                            color: Colors.indigo,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1)),
                                    const SizedBox(height: 12),
                                    Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text("Tarif Per Bulan:",
                                              style: TextStyle(
                                                  color: Colors.black87)),
                                          Text("Rp $tarifPerBulan",
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold))
                                        ]),
                                    const SizedBox(height: 8),
                                    Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text("Total Periode:",
                                              style: TextStyle(
                                                  color: Colors.black87)),
                                          Text("$jumlahBulan Bulan",
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.indigo))
                                        ]),
                                    const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 8),
                                        child: Divider(color: Colors.indigo)),
                                    Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text("Harus Dibayar:",
                                              style: TextStyle(
                                                  color: Colors.indigo,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 16)),
                                          Text("Rp $totalBayar",
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 16))
                                        ]),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            _buildLabel("4. Metode Pembayaran"),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              childAspectRatio: 2.5,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              children: [
                                InkWell(
                                  onTap: () => setState(
                                      () => metodePembayaran = 'transfer'),
                                  child: _buildMetodeBtn("Transfer Bank", "🏦",
                                      isSelected:
                                          metodePembayaran == 'transfer'),
                                ),
                                InkWell(
                                  onTap: () => setState(
                                      () => metodePembayaran = 'kantor'),
                                  child: _buildMetodeBtn("Kantor PUPR", "🏢",
                                      isSelected: metodePembayaran == 'kantor'),
                                ),
                                InkWell(
                                  onTap: () => tampilPesanPopUp(
                                      "Fitur pembayaran via Lobby (Counter) masih dalam tahap pengembangan ⏳"),
                                  child: _buildMetodeBtn(
                                      "Lobby (Counter)", "🏪",
                                      isSelected: false, isDimmed: true),
                                ),
                                InkWell(
                                  onTap: () => tampilPesanPopUp(
                                      "Masih dalam proses pembuatan QRIS ⏳. Silakan gunakan Transfer Bank."),
                                  child: _buildMetodeBtn("Bayar QRIS", "📱",
                                      isSelected: false, isDimmed: true),
                                ),
                              ],
                            ),
                            if (metodePembayaran == 'kantor') ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    border: Border.all(
                                        color: Colors.amber.shade200),
                                    borderRadius: BorderRadius.circular(12)),
                                child: const Column(
                                  children: [
                                    Text("Pembayaran Langsung (Tunai)",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.brown)),
                                    SizedBox(height: 8),
                                    Text(
                                        "Silakan kunjungi loket pelayanan Bidang PLP di Kantor PUPR Kab. Nagekeo pada jam kerja.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 13, color: Colors.brown)),
                                    SizedBox(height: 8),
                                    Text(
                                        "*Sampaikan Nominal dan Periode yang telah dihitung sistem ini ke petugas kasir.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontStyle: FontStyle.italic,
                                            color: Colors.deepOrange)),
                                  ],
                                ),
                              )
                            ],
                            if (metodePembayaran == 'transfer') ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    border:
                                        Border.all(color: Colors.blue.shade200),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Column(
                                  children: [
                                    const Text("TUJUAN TRANSFER RESMI:",
                                        style: TextStyle(
                                            color: Colors.blue,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                    const SizedBox(height: 12),
                                    Container(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(6)),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween, 
    children: [
      const Text("Bank NTT", style: TextStyle(fontWeight: FontWeight.bold)), 
      Row(
        children: [
          const Text("0400 1040 0001 50", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E3A8A))),
          const SizedBox(width: 8),
          InkWell(
            onTap: () async {
              // Menyalin teks tanpa spasi agar mudah di-paste di M-Banking
              await Clipboard.setData(const ClipboardData(text: "04001040000150"));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Nomor rekening berhasil disalin!"), 
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 2),
                  )
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(4)
              ),
              child: const Icon(Icons.copy, size: 18, color: Colors.blue),
            ),
          )
        ],
      )
    ]
  ),
),
                                    
                                    const SizedBox(height: 8),
                                    const Text(
                                        "a.n. PAD Kab. Nagekeo (Rek. BANK NTT)",
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF1E3A8A))),
                                    const SizedBox(height: 16),
                                    const Text(
                                        "Buka M-Banking / Internet Banking:",
                                        style: TextStyle(
                                            color: Colors.blue,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                            child: _buildBankLink(
                                                "https://ibank.bpdntt.co.id/",
                                                "🏦",
                                                "Bank NTT")),
                                        const SizedBox(width: 8),
                                        Expanded(
                                            child: _buildBankLink(
                                                "https://ib.bri.co.id/ib-bri/",
                                                "📱",
                                                "BRImo")),
                                        const SizedBox(width: 8),
                                        Expanded(
                                            child: _buildBankLink(
                                                "https://ibank.bni.co.id/",
                                                "🟠",
                                                "BNI")),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              _buildLabel("5. Nominal Tagihan Sistem"),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Text(
                                    totalBayar > 0 ? "Rp $totalBayar" : "",
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87)),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                  "*Sistem telah mengunci angka ini. Anda harus mentransfer sesuai nominal ini.",
                                  style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic)),
                              const SizedBox(height: 24),
                              _buildLabel("6. Upload Bukti Transfer"),
                              Container(
                                decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Row(
                                  children: [
                                    InkWell(
                                      onTap: pickImage,
                                      child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 14),
                                          decoration: BoxDecoration(
                                              color: Colors.blue.shade50,
                                              borderRadius:
                                                  const BorderRadius.horizontal(
                                                      left:
                                                          Radius.circular(8))),
                                          child: const Text("Pilih File",
                                              style: TextStyle(
                                                  color: Colors.blue,
                                                  fontWeight:
                                                      FontWeight.bold))),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Text(
                                            fileBukti?.name ??
                                                "Tidak ada file yang dipilih",
                                            style: TextStyle(
                                                color: Colors.grey[600]),
                                            overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 32),
                            if (metodePembayaran != null)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: isUploading ? null : kirimData,
                                  child: isUploading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2))
                                      : Text(
                                          metodePembayaran == 'transfer'
                                              ? "Kirim Bukti Pembayaran"
                                              : "Kirim Data (Tanpa Bukti)",
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white)),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.black87)));
  }

  InputDecoration _inputStyle() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.blue)),
    );
  }

  Widget _buildMetodeBtn(String title, String emoji,
      {required bool isSelected, bool isDimmed = false}) {
    return Container(
      decoration: BoxDecoration(
        color: isDimmed
            ? Colors.grey.shade50
            : (isSelected ? Colors.blue.shade50 : Colors.white),
        border: Border.all(
            color: isSelected ? Colors.blue.shade300 : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji,
              style: TextStyle(
                  fontSize: 24, color: isDimmed ? Colors.grey : Colors.black)),
          const SizedBox(height: 4),
          Text(title,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isDimmed
                      ? Colors.grey
                      : (isSelected ? Colors.blue[800] : Colors.grey[700]))),
        ],
      ),
    );
  }

  Widget _buildBankLink(String url, String emoji, String title) {
    return InkWell(
      onTap: () => _bukaLink(url),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.blue.shade200),
            borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(title,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A))),
          ],
        ),
      ),
    );
  }
}
