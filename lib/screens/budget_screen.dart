import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final amountController = TextEditingController();

  double? currentBudget;
  double monthlyExpense = 0;
  bool isLoading = true;

  // Menghitung sisa anggaran.
  double get remainingBudget => (currentBudget ?? 0) - monthlyExpense;

  // Menghitung persentase anggaran yang terpakai.
  double get budgetPercentage {
    if (currentBudget == null || currentBudget! <= 0) {
      return 0;
    }

    return monthlyExpense / currentBudget!;
  }

  // Mengambil anggaran dan pengeluaran bulan berjalan.
  Future<void> loadBudget() async {
    final now = DateTime.now();

    final budget = await DatabaseHelper.instance.getBudget(now.month, now.year);

    final expense = await DatabaseHelper.instance.getMonthlyExpenseTotal(
      now.month,
      now.year,
    );

    if (!mounted) return;

    setState(() {
      currentBudget = budget;
      monthlyExpense = expense;
      isLoading = false;
    });
  }

  // Menyimpan anggaran ke database.
  Future<void> saveBudget() async {
    final amount = double.tryParse(amountController.text);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal anggaran yang valid')),
      );
      return;
    }

    final now = DateTime.now();

    await DatabaseHelper.instance.saveBudget(now.month, now.year, amount);

    if (!mounted) return;

    setState(() {
      currentBudget = amount;
    });

    amountController.clear();

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Anggaran berhasil disimpan')));
  }

  @override
  void initState() {
    super.initState();
    loadBudget();
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Anggaran Bulanan')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Anggaran bulan ini',
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    currentBudget == null
                        ? 'Belum ada anggaran'
                        : 'Rp ${currentBudget!.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 25),

                  // Ringkasan realisasi anggaran.
                  if (currentBudget != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Realisasi Anggaran',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Pengeluaran: Rp ${monthlyExpense.toStringAsFixed(0)}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sisa Anggaran: Rp ${remainingBudget.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: remainingBudget < 0
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),
                            const SizedBox(height: 16),
                            LinearProgressIndicator(
                              value: budgetPercentage.clamp(0.0, 1.0),
                              color: budgetPercentage >= 0.8
                                  ? Colors.red
                                  : Colors.green,
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(budgetPercentage * 100).toStringAsFixed(1)}% anggaran terpakai',
                            ),
                            if (budgetPercentage >= 0.8)
                              const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: Text(
                                  'Peringatan: Anggaran hampir habis atau sudah terlampaui!',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 25),

                  const Text('Tetapkan anggaran pengeluaran'),
                  const SizedBox(height: 10),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nominal anggaran',
                      hintText: 'Contoh: 1000000',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saveBudget,
                      child: const Text('Simpan Anggaran'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
