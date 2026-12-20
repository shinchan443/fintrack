import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrencyApiService {
  Future<Map<String, dynamic>> getExchangeRate(
    String base,
    String quote,
  ) async {
    final url = Uri.parse('https://api.frankfurter.dev/v2/rate/$base/$quote');

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      if (response.statusCode == 404) {
        throw Exception('Data kurs mata uang tidak ditemukan.');
      }

      if (response.statusCode >= 500) {
        throw Exception('Server API sedang bermasalah.');
      }

      throw Exception('Request gagal dengan kode ${response.statusCode}.');
    } on Exception {
      rethrow;
    } catch (e) {
      throw Exception('Tidak dapat terhubung ke API: $e');
    }
  }
}
