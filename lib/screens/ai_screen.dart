import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../services/gemini_service.dart';

// Halaman untuk menampilkan analisis dan saran keuangan dari AI.
class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  // Service untuk berkomunikasi dengan Gemini API.
  final GeminiService _geminiService = GeminiService();

  // Menyimpan status persetujuan pengguna untuk pengiriman data ke AI.
  bool isConsentGiven = false;

  // Mengambil ringkasan transaksi dan anggaran dari SQLite.
  Future<Map<String, dynamic>> getFinancialData() async {
    final now = DateTime.now();

    // Mengambil ringkasan pemasukan, pengeluaran, dan kategori.
    final summary = await DatabaseHelper.instance.getMonthlyFinancialSummary();

    // Mengambil anggaran bulan dan tahun berjalan.
    final budget = await DatabaseHelper.instance.getBudget(now.month, now.year);

    // Menggabungkan data transaksi dan anggaran.
    return {
      'income': summary['income'],
      'expense': summary['expense'],
      'categories': summary['categories'],
      'budget': budget ?? 0.0,
    };
  }

  // Menyimpan hasil jawaban AI.
  String advice = '';

  // Status ketika AI sedang memproses permintaan.
  bool isLoading = false;

  // Menyimpan pesan error jika permintaan gagal.
  String errorMessage = '';

  // Meminta AI menganalisis ringkasan keuangan pengguna.
  Future<void> getAdvice() async {
    if (!isConsentGiven) {
      setState(() {
        errorMessage = 'Anda harus menyetujui pengiriman data ke AI.';
      });
      return;
    }
    setState(() {
      isLoading = true;
      errorMessage = '';
      advice = '';
    });

    try {
      // Mengambil data keuangan langsung dari SQLite.
      final financialData = await getFinancialData();

      // Mengirim data keuangan aktual ke Gemini API.
      final result = await _geminiService.getFinancialAdvice(
        income: financialData['income'],
        expense: financialData['expense'],
        budget: financialData['budget'],
        categories: financialData['categories'],
      );

      // Memperbarui tampilan dengan hasil AI.
      if (!mounted) return;

      setState(() {
        advice = result;
      });
    } catch (e) {
      // Menampilkan pesan jika API mengalami kegagalan.
      if (!mounted) return;

      setState(() {
        errorMessage = 'Gagal mendapatkan saran AI. Silakan coba lagi.';
      });
      debugPrint('Error saat meminta saran AI: $e');
    } finally {
      // Menghentikan indikator loading setelah proses selesai.
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Membuat panel berisi judul, ikon, dan isi analisis AI.
  Widget buildAdviceSection({
    required String title,
    required String content,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Menampilkan ikon dan judul bagian analisis.
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(),

            // Menampilkan isi analisis agar mudah dibaca.
            const SizedBox(height: 8),
            SelectableText(content),
          ],
        ),
      ),
    );
  }

  // Memisahkan teks respons Gemini berdasarkan judul bagian.
  Map<String, String> splitAdviceSections(String response) {
    // Menyimpan isi setiap bagian analisis AI.
    final sections = <String, String>{
      'analisis': '',
      'anggaran': '',
      'saran': '',
    };

    // Menentukan bagian yang sedang dibaca dari respons AI.
    String currentSection = '';

    // Membaca respons AI baris demi baris.
    for (final line in response.split('\n')) {
      final text = line.trim().toUpperCase();

      if (text.contains('ANALISIS KEUANGAN')) {
        currentSection = 'analisis';
        continue;
      }

      if (text.contains('EVALUASI ANGGARAN')) {
        currentSection = 'anggaran';
        continue;
      }

      if (text.contains('SARAN PENGHEMATAN')) {
        currentSection = 'saran';
        continue;
      }

      // Menambahkan teks ke bagian yang sesuai.
      if (currentSection.isNotEmpty) {
        sections[currentSection] = '${sections[currentSection]}$line\n';
      }
    }

    // Jika format AI tidak sesuai, tampilkan respons utuh.
    if (sections.values.every((value) => value.trim().isEmpty)) {
      sections['analisis'] = response;
    }

    return sections;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Judul halaman AI FinTrack.
      appBar: AppBar(title: const Text('AI Financial Advisor')),

      // Menampilkan konten halaman dalam bentuk scroll.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kartu pengenalan fitur AI.
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 48,
                      color: Colors.deepPurple,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Asisten Keuangan AI',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Dapatkan analisis kondisi keuangan dan '
                      'saran penghematan berdasarkan data '
                      'FinTrack Anda.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // kartu persetujuan pengguna untuk mengirim data ke AI.
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Menampilkan informasi tentang pengiriman data.
                    const Text(
                      'Privasi dan Penggunaan AI',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Menjelaskan data yang akan dikirim ke layanan AI.
                    const Text(
                      'FinTrack akan mengirim ringkasan pemasukan, '
                      'pengeluaran, anggaran, dan kategori transaksi '
                      'ke layanan Google Gemini untuk menghasilkan analisis.',
                    ),

                    const SizedBox(height: 8),

                    // Menjelaskan batasan saran yang diberikan AI.
                    const Text(
                      'Saran AI bersifat informatif dan bukan nasihat '
                      'keuangan profesional. Jangan gunakan saran AI '
                      'sebagai satu-satunya dasar keputusan keuangan.',
                    ),

                    const SizedBox(height: 8),

                    // Meminta persetujuan pengguna sebelum data dikirim.
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isConsentGiven,
                      title: const Text(
                        'Saya menyetujui pengiriman ringkasan '
                        'keuangan ke layanan AI untuk analisis.',
                      ),
                      onChanged: (value) {
                        setState(() {
                          isConsentGiven = value ?? false;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Tombol untuk memulai analisis AI.
            // Tombol analisis hanya aktif jika pengguna menyetujui pengiriman data.
            ElevatedButton.icon(
              onPressed: (isLoading || !isConsentGiven) ? null : getAdvice,
              icon: const Icon(Icons.psychology),
              label: const Text('Analisis Keuangan Saya'),
            ),

            const SizedBox(height: 20),

            // Menampilkan loading selama AI memproses.
            if (isLoading)
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('AI sedang menganalisis keuangan Anda...'),
                  ],
                ),
              ),

            // Menampilkan pesan error jika permintaan gagal.
            if (errorMessage.isNotEmpty)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    errorMessage,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),

            // Memisahkan respons AI menjadi beberapa bagian visual.
            if (advice.isNotEmpty) ...[
              const SizedBox(height: 12),

              // Mengambil isi analisis, evaluasi, dan saran.
              Builder(
                builder: (context) {
                  final sections = splitAdviceSections(advice);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Panel analisis kondisi keuangan.
                      if (sections['analisis']!.trim().isNotEmpty)
                        buildAdviceSection(
                          title: 'Analisis Keuangan',
                          content: sections['analisis']!.trim(),
                          icon: Icons.analytics_outlined,
                          color: Colors.blue,
                        ),

                      // Panel evaluasi penggunaan anggaran.
                      if (sections['anggaran']!.trim().isNotEmpty)
                        buildAdviceSection(
                          title: 'Evaluasi Anggaran',
                          content: sections['anggaran']!.trim(),
                          icon: Icons.account_balance_wallet_outlined,
                          color: Colors.orange,
                        ),

                      // Panel berisi saran penghematan.
                      if (sections['saran']!.trim().isNotEmpty)
                        buildAdviceSection(
                          title: 'Saran Penghematan',
                          content: sections['saran']!.trim(),
                          icon: Icons.savings_outlined,
                          color: Colors.green,
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
