import 'package:material_ui/material_ui.dart';

import 'models/transaction_model.dart';
import 'database/database_helper.dart';
import 'screens/budget_screen.dart';
import 'screens/currency_screen.dart';
import 'screens/ai_screen.dart';

void main() {
  runApp(const FinTrackApp());
}

// Class utama aplikasi FinTrack.
class FinTrackApp extends StatelessWidget {
  const FinTrackApp({super.key});

  // Mengatur tema dan halaman awal aplikasi.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

// Halaman dashboard untuk menampilkan ringkasan dan transaksi.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<TransactionModel> transactions = [];

  // Memuat transaksi dari SQLite saat dashboard dibuka.
  @override
  void initState() {
    super.initState();
    loadTransactions();
  }

  // Mengambil seluruh transaksi dari database.
  Future<void> loadTransactions() async {
    final data = await DatabaseHelper.instance.getTransactions();

    if (!mounted) return;

    setState(() {
      transactions = data;
    });
  }

  // Menghitung total pemasukan.
  double get totalIncome {
    return transactions
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Menghitung total pengeluaran.
  double get totalExpense {
    return transactions
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Menghitung saldo dari pemasukan dikurangi pengeluaran.
  double get balance {
    return totalIncome - totalExpense;
  }

  //Membuka form dan menyimpan transaksi baru.
  Future<void> openAddTransaction() async {
    final transaction = await Navigator.push<TransactionModel>(
      context,
      MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
    );

    if (transaction != null) {
      await DatabaseHelper.instance.insertTransaction(transaction);
      await loadTransactions();
    }
  }

  // Menghapus transaksi dari database.
  Future<void> deleteTransaction(int id) async {
    await DatabaseHelper.instance.deleteTransaction(id);
    await loadTransactions();
  }

  // Membuka form edit dan memperbarui transaksi.
  Future<void> editTransaction(TransactionModel transaction) async {
    final updatedTransaction = await Navigator.push<TransactionModel>(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: transaction),
      ),
    );

    if (updatedTransaction != null) {
      await DatabaseHelper.instance.updateTransaction(updatedTransaction);
      await loadTransactions();
    }
  }

  // Membuat tampilan dashboard.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FinTrack'), centerTitle: false),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ringkasan saldo.
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Saldo Saat Ini'),
                      const SizedBox(height: 8),
                      Text(
                        'Rp ${balance.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Kartu anggaran bulanan
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: const Text('Anggaran Bulanan'),
                subtitle: const Text('Atur batas pengeluaran bulanan'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BudgetScreen(),
                    ),
                  );
                },
              ),
            ),
            //kartu konversi mata uang
            Card(
              child: ListTile(
                leading: const Icon(Icons.currency_exchange),
                title: const Text('Konversi Mata Uang'),
                subtitle: const Text('Lihat kurs mata uang dari API publik'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CurrencyScreen(),
                    ),
                  );
                },
              ),
            ),
            //kartu analisis AI
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.auto_awesome,
                  color: Colors.deepPurple,
                ),
                title: const Text('AI Financial Advisor'),
                subtitle: const Text(
                  'Analisis keuangan dan dapatkan saran penghematan',
                ),
                trailing: const Icon(Icons.chevron_right),

                // Membuka halaman AI saat kartu ditekan.
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AiScreen()),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Ringkasan pemasukan dan pengeluaran.
            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'Pemasukan',
                    amount: totalIncome,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'Pengeluaran',
                    amount: totalExpense,
                    color: Colors.red,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            const Text(
              'Riwayat Transaksi',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // Menampilkan daftar transaksi.
            Expanded(
              child: transactions.isEmpty
                  ? const Center(child: Text('Belum ada transaksi'))
                  : ListView.builder(
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final transaction = transactions[index];

                        final isIncome = transaction.type == 'income';

                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isIncome
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                              child: Icon(
                                isIncome
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                color: isIncome ? Colors.green : Colors.red,
                              ),
                            ),
                            title: Text(transaction.title),
                            subtitle: Text(
                              '${transaction.category} • ${transaction.date.substring(0, 10)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${isIncome ? '+' : '-'} Rp ${transaction.amount.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: isIncome ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    if (transaction.id != null) {
                                      deleteTransaction(transaction.id!);
                                    }
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              editTransaction(transaction);
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // Tombol untuk menambahkan transaksi.
      floatingActionButton: FloatingActionButton(
        onPressed: openAddTransaction,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Widget ringkasan pemasukan atau pengeluaran.
class SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;

  const SummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.color,
  });

  // Menampilkan judul dan nominal ringkasan.
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            const SizedBox(height: 8),
            Text(
              'Rp ${amount.toStringAsFixed(0)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Halaman form untuk memasukkan transaksi baru.
class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? transaction;
  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  String selectedType = 'expense';
  String selectedCategory = 'Makanan';

  // Mengisi form dengan data transaksi lama saat edit.
  @override
  void initState() {
    super.initState();

    final transaction = widget.transaction;

    if (transaction != null) {
      titleController.text = transaction.title;
      amountController.text = transaction.amount.toString();
      selectedType = transaction.type;
      selectedCategory = transaction.category;
    }
  }

  final List<String> categories = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Tagihan',
    'Hiburan',
    'Gaji',
    'Lainnya',
  ];

  // Memvalidasi form dan mengembalikan transaksi baru.
  void saveTransaction() {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text);

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama dan nominal transaksi dengan benar'),
        ),
      );
      return;
    }

    final transaction = TransactionModel(
      id: widget.transaction?.id,
      title: title,
      amount: amount,
      category: selectedCategory,
      type: selectedType,
      date: widget.transaction?.date ?? DateTime.now().toIso8601String(),
    );

    Navigator.pop(context, transaction);
  }

  // Membuat tampilan form transaksi.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Transaksi')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // Input nama transaksi.
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Nama Transaksi',
                hintText: 'Contoh: Makan siang',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            // Input nominal transaksi.
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            // Pilihan tipe transaksi.
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: const InputDecoration(
                labelText: 'Tipe Transaksi',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedType = value;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            // Pilihan kategori transaksi.
            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCategory = value;
                  });
                }
              },
            ),

            const SizedBox(height: 24),

            // Tombol menyimpan transaksi.
            ElevatedButton(
              onPressed: saveTransaction,
              child: Text(
                widget.transaction == null
                    ? 'Simpan Transaksi'
                    : 'Update Transaksi',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Membersihkan controller saat halaman ditutup.
  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }
}
