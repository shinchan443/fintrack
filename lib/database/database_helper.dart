import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/transaction_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDB('fintrack.db');

    return _database!;
  }

  // Membuka database versi 2.
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  // Membuat tabel saat database pertama kali dibuat.
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount DOUBLE NOT NULL,
        category TEXT NOT NULL,
        type TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL,
        amount DOUBLE NOT NULL,
        UNIQUE(month, year)
      )
    ''');
  }

  // Menambahkan tabel budget pada database lama.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE budgets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          month INTEGER NOT NULL,
          year INTEGER NOT NULL,
          amount DOUBLE NOT NULL,
          UNIQUE(month, year)
        )
      ''');
    }
  }

  // Menambahkan transaksi.
  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await database;
    return await db.insert('transactions', transaction.toMap());
  }

  // Mengambil seluruh transaksi.
  Future<List<TransactionModel>> getTransactions() async {
    final db = await database;

    final result = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );

    return result.map((map) => TransactionModel.fromMap(map)).toList();
  }

  // Menghitung total pengeluaran pada bulan dan tahun tertentu.
  Future<double> getMonthlyExpenseTotal(int month, int year) async {
    final db = await database;

    final monthString = month.toString().padLeft(2, '0');
    final yearMonth = '$year-$monthString';

    final result = await db.rawQuery(
      '''
    SELECT SUM(amount) AS total
    FROM transactions
    WHERE type = 'expense'
    AND substr(date, 1, 7) = ?
    ''',
      [yearMonth],
    );

    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Menghapus transaksi.
  Future<int> deleteTransaction(int id) async {
    final db = await database;

    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // Memperbarui transaksi.
  Future<int> updateTransaction(TransactionModel transaction) async {
    final db = await database;

    return await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  // Menyimpan atau memperbarui anggaran bulanan.
  Future<void> saveBudget(int month, int year, double amount) async {
    final db = await database;

    await db.insert('budgets', {
      'month': month,
      'year': year,
      'amount': amount,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Mengambil anggaran berdasarkan bulan dan tahun.
  Future<double?> getBudget(int month, int year) async {
    final db = await database;

    final result = await db.query(
      'budgets',
      where: 'month = ? AND year = ?',
      whereArgs: [month, year],
    );

    if (result.isEmpty) {
      return null;
    }

    return (result.first['amount'] as num).toDouble();
  }

  // Mengambil ringkasan pemasukan, pengeluaran, dan kategori bulan ini.
  Future<Map<String, dynamic>> getMonthlyFinancialSummary() async {
    final db = await database;

    // Menentukan bulan berjalan dalam format YYYY-MM.
    final now = DateTime.now();
    final monthString = now.month.toString().padLeft(2, '0');
    final yearMonth = '${now.year}-$monthString';

    // Mengambil total pemasukan dan pengeluaran bulan ini.
    final totals = await db.rawQuery(
      '''
    SELECT type, SUM(amount) AS total
    FROM transactions
    WHERE substr(date, 1, 7) = ?
    GROUP BY type
    ''',
      [yearMonth],
    );

    // Menyimpan total pemasukan dan pengeluaran.
    double income = 0;
    double expense = 0;

    for (final row in totals) {
      final total = (row['total'] as num?)?.toDouble() ?? 0.0;

      if (row['type'] == 'income') {
        income = total;
      } else if (row['type'] == 'expense') {
        expense = total;
      }
    }

    // Mengambil total pengeluaran berdasarkan kategori.
    final categoryRows = await db.rawQuery(
      '''
    SELECT category, SUM(amount) AS total
    FROM transactions
    WHERE type = 'expense'
    AND substr(date, 1, 7) = ?
    GROUP BY category
    ''',
      [yearMonth],
    );

    // Mengubah hasil query menjadi Map kategori dan total pengeluaran.
    final Map<String, double> categories = {};

    for (final row in categoryRows) {
      categories[row['category'].toString()] =
          (row['total'] as num?)?.toDouble() ?? 0.0;
    }

    // Mengembalikan ringkasan keuangan untuk digunakan oleh AI.
    return {'income': income, 'expense': expense, 'categories': categories};
  }
}
