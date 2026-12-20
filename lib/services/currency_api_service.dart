import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrencyApiService {
  Future<Map<String, dynamic>> getExchangeRate(
    String base,
    String quote,
  ) async {
    final url = Uri.parse('https://api.frankfurter.dev/v2/rate/$base/$quote');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Gagal mengambil data kurs (${response.statusCode})');
  }
}
