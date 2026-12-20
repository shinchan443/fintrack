import 'package:material_ui/material_ui.dart';

import '../services/currency_api_service.dart';

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  final CurrencyApiService apiService = CurrencyApiService();
  final amountController = TextEditingController();

  String selectedCurrency = 'USD';

  double? exchangeRate;
  double? convertedAmount;

  String? rateDate;
  String? errorMessage;

  bool isLoading = false;

  String getErrorMessage(Object error) {
    final message = error.toString();

    if (message.contains('TimeoutException')) {
      return 'Koneksi terlalu lama. Silakan coba lagi.';
    }

    if (message.contains('SocketException')) {
      return 'Tidak ada koneksi internet.';
    }

    if (message.contains('404')) {
      return 'Data kurs tidak ditemukan.';
    }

    if (message.contains('500')) {
      return 'Server API sedang bermasalah.';
    }

    return 'Gagal mengambil data kurs. Silakan coba lagi.';
  }

  Future<void> convertCurrency() async {
    final amount = double.tryParse(amountController.text);

    if (amount == null || amount <= 0) {
      setState(() {
        errorMessage = 'Masukkan nominal yang valid';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      exchangeRate = null;
      convertedAmount = null;
    });

    try {
      final result = await apiService.getExchangeRate(selectedCurrency, 'IDR');

      final rate = (result['rate'] as num).toDouble();

      if (!mounted) return;

      setState(() {
        exchangeRate = rate;
        convertedAmount = amount * rate;
        rateDate = result['date'];
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = getErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konversi Mata Uang')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Konversi ke Rupiah',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              initialValue: selectedCurrency,
              decoration: const InputDecoration(
                labelText: 'Mata uang asal',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'USD', child: Text('USD - US Dollar')),
                DropdownMenuItem(value: 'EUR', child: Text('EUR - Euro')),
                DropdownMenuItem(
                  value: 'SGD',
                  child: Text('SGD - Singapore Dollar'),
                ),
                DropdownMenuItem(
                  value: 'JPY',
                  child: Text('JPY - Japanese Yen'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCurrency = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Nominal',
                hintText: 'Contoh: 100',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : convertCurrency,
                child: const Text('Konversi'),
              ),
            ),

            const SizedBox(height: 20),

            if (isLoading) const Center(child: CircularProgressIndicator()),

            if (errorMessage != null) ...[
              Text(
                errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: isLoading ? null : convertCurrency,
                icon: const Icon(Icons.refresh),
                label: const Text('coba lagi'),
              ),
            ],

            if (convertedAmount != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hasil Konversi'),
                      const SizedBox(height: 10),
                      Text(
                        'Rp ${convertedAmount!.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        '1 $selectedCurrency = '
                        'Rp ${exchangeRate!.toStringAsFixed(2)}',
                      ),
                      Text('Tanggal kurs: $rateDate'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
