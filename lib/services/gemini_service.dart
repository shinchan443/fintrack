import 'dart:convert';

import 'package:http/http.dart' as http;

// Service untuk menghubungkan FinTrack dengan Gemini API.
class GeminiService {
  // Masukkan API Key dari Google AI Studio.
  static const String apiKey = 'gemini api key';

  // Model Gemini yang digunakan untuk menghasilkan saran.
  static const String model = 'gemini-3.8-flash';

  // Mengirim ringkasan keuangan dan menerima analisis dari AI.
  Future<String> getFinancialAdvice({
    required double income,
    required double expense,
    required double budget,
    required Map<String, double> categories,
  }) async {
    // Membuat ringkasan data keuangan menjadi teks.
    final financialSummary =
        '''
Pemasukan bulan ini: Rp$income
Pengeluaran bulan ini: Rp$expense
Anggaran bulanan: Rp$budget
Pengeluaran berdasarkan kategori: $categories
''';

    // Instruksi agar AI memberikan analisis dan saran yang relevan.
    final prompt =
        '''
Kamu adalah asisten keuangan pribadi di aplikasi FinTrack.

Analisis ringkasan keuangan berikut:
$financialSummary

Berikan jawaban dalam bahasa Indonesia dengan format berikut:

ANALISIS KEUANGAN
Jelaskan kondisi pemasukan, pengeluaran, dan saldo secara singkat.

EVALUASI ANGGARAN
Jelaskan apakah pengeluaran masih dalam batas anggaran.
Jika anggaran nol atau tidak tersedia, jelaskan bahwa evaluasi anggaran belum dapat dilakukan.

SARAN PENGHEMATAN
Berikan tepat 3 saran praktis dan realistis berdasarkan data.
Gunakan format daftar bernomor.

Aturan:
- Jangan mengarang data yang tidak tersedia.
- Jangan memberikan saran investasi atau pinjaman.
- Gunakan bahasa sederhana dan mudah dipahami.
- Jangan mengulang seluruh data mentah.
''';

    // Menyiapkan alamat endpoint Gemini API.
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );

    // Mengirim prompt ke Gemini menggunakan HTTP POST.
    final response = await http
        .post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 60));

    // Menangani respons API jika terjadi kesalahan.
    if (response.statusCode != 200) {
      throw Exception('Gagal menghubungi AI: ${response.statusCode}');
    }

    // Mengubah respons JSON menjadi teks saran AI.
    final data = jsonDecode(response.body);
    final advice = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

    // Memastikan respons AI tidak kosong.
    if (advice == null || advice.toString().isEmpty) {
      throw Exception('AI tidak memberikan jawaban.');
    }

    return advice.toString();
  }
}
