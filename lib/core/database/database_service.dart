import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../config/app_config.dart';
import 'ledger_sql.dart';

class DatabaseService {
  late DatabaseFactory _dbFactory;
  late Database _db;
  String dbName = 'distribution_erp.db';

  DatabaseService() {
    sqfliteFfiInit();
    _dbFactory = databaseFactoryFfi;
  }

  /// Initialises database in-memory for testing purposes.
  Future<void> initForTesting([Database? customDb, String? path]) async {
    if (customDb != null) {
      _db = customDb;
    } else {
      _db = await _dbFactory.openDatabase(
        path ?? inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          singleInstance: false,
          version: 21,
          onCreate: (db, version) async {
            await db.execute('PRAGMA foreign_keys = ON');
            await _createSchema(db);
          },
          onOpen: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
            await _ensureProductsMinStockAlert(db);
            await ensureCashAccountsSchema(db);
            await ensureSalesRepsSchema(db);
            await ensurePaymentMethodSchema(db);
            await ensureReversalSchema(db);
            await ensureMonthCloseSchema(db);
          },
        ),
      );
    }
    await _ensureDefaultAdmin();
  }

  Future<void> init() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, dbName);
    _db = await _dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 21,
        onCreate: (db, version) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await db.execute('PRAGMA foreign_keys = ON');

          if (oldVersion < 4) {
            // 1. جلب قائمة الأعمدة الموجودة فعلياً في الجدول
            final columns = await db.rawQuery("PRAGMA table_info(customers)");
            final columnNames = columns.map((c) => c['name']).toList();

            // 2. التحقق قبل الإضافة
            if (!columnNames.contains('tomato_quantity')) {
              await db.execute(
                'ALTER TABLE customers ADD COLUMN tomato_quantity REAL DEFAULT 0',
              );
            }
            if (!columnNames.contains('tomato_amount')) {
              await db.execute(
                'ALTER TABLE customers ADD COLUMN tomato_amount REAL DEFAULT 0',
              );
            }
            if (!columnNames.contains('crates_taken')) {
              await db.execute(
                'ALTER TABLE customers ADD COLUMN crates_taken INTEGER DEFAULT 0',
              );
            }
            if (!columnNames.contains('crates_returned')) {
              await db.execute(
                'ALTER TABLE customers ADD COLUMN crates_returned INTEGER DEFAULT 0',
              );
            }
            if (!columnNames.contains('paid_amount')) {
              await db.execute(
                'ALTER TABLE customers ADD COLUMN paid_amount REAL DEFAULT 0',
              );
            }

            // إضافة جدول المدفوعات (استخدمي IF NOT EXISTS كما فعلتِ سابقاً وهو صحيح)
            await db.execute('''
      CREATE TABLE IF NOT EXISTS payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        payment_number TEXT NOT NULL UNIQUE,
        customer_id INTEGER,
        amount REAL NOT NULL DEFAULT 0,
        method TEXT,
        notes TEXT,
        created_by INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL,
        FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
      )
    ''');

            final settingsColumns = await db.rawQuery(
              "PRAGMA table_info(settings)",
            );

            final hasPrice = settingsColumns.any(
              (c) => c['name'] == 'empty_crate_price',
            );

            if (!hasPrice) {
              await db.execute(
                'ALTER TABLE settings ADD COLUMN empty_crate_price REAL DEFAULT 50',
              );
            }

            await db.execute('''
CREATE TABLE IF NOT EXISTS crate_price_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  old_price REAL NOT NULL,
  new_price REAL NOT NULL,
  changed_at TEXT NOT NULL
)
''');

            final settingsCount = await db.rawQuery(
              'SELECT COUNT(*) as count FROM settings',
            );

            if ((settingsCount.first['count'] as int) == 0) {
              await db.insert('settings', {
                'company_name': 'شركة الرؤية للموارد الغذائية',
                'phone': '',
                'address': '',
                'empty_crate_price': 50,
              });
            }
            // add amount column to invoices if missing
            final cols = await db.rawQuery("PRAGMA table_info(invoices)");
            final hasAmount = cols.any((c) => c['name'] == 'amount');
            if (!hasAmount) {
              await db.execute(
                'ALTER TABLE invoices ADD COLUMN amount REAL NOT NULL DEFAULT 0',
              );
            }
          }
          if (oldVersion < 5) {
            final cols = await db.rawQuery("PRAGMA table_info(invoices)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('customer_name')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN customer_name TEXT DEFAULT ''",
              );
            }
            if (!colNames.contains('status')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN status TEXT DEFAULT 'unpaid'",
              );
            }
            if (!colNames.contains('discount')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN discount REAL DEFAULT 0.0",
              );
            }
            if (!colNames.contains('paid_amount')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN paid_amount REAL DEFAULT 0.0",
              );
            }
            if (!colNames.contains('remaining_amount')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN remaining_amount REAL DEFAULT 0.0",
              );
            }
            if (!colNames.contains('notes')) {
              await db.execute("ALTER TABLE invoices ADD COLUMN notes TEXT");
            }
          }
          if (oldVersion < 6) {
            final cols = await db.rawQuery("PRAGMA table_info(payments)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('remaining_debt')) {
              await db.execute(
                'ALTER TABLE payments ADD COLUMN remaining_debt REAL DEFAULT 0',
              );
            }
            if (!colNames.contains('type')) {
              await db.execute(
                "ALTER TABLE payments ADD COLUMN type TEXT DEFAULT 'collect'",
              );
            }
          }
          // ── إضافة جدول المصاريف (version 10) ──────────────
          if (oldVersion < 10) {
            await db.execute('''
CREATE TABLE IF NOT EXISTS expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  amount REAL NOT NULL DEFAULT 0,
  description TEXT NOT NULL,
  date TEXT NOT NULL,
  category TEXT,
  created_at TEXT NOT NULL
)
''');
          }

          if (oldVersion < 11) {
            final cols = await db.rawQuery("PRAGMA table_info(invoices)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('crates_delivered')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN crates_delivered INTEGER DEFAULT 0",
              );
            }
            if (!colNames.contains('crates_returned')) {
              await db.execute(
                "ALTER TABLE invoices ADD COLUMN crates_returned INTEGER DEFAULT 0",
              );
            }
          }
          if (oldVersion < 12) {
            final cols = await db.rawQuery("PRAGMA table_info(customers)");

            final names = cols.map((e) => e['name']).toList();

            if (!names.contains('deposit_paid')) {
              await db.execute(
                'ALTER TABLE customers '
                'ADD COLUMN deposit_paid REAL DEFAULT 0',
              );
            }

            if (!names.contains('deposit_received')) {
              await db.execute(
                'ALTER TABLE customers '
                'ADD COLUMN deposit_received REAL DEFAULT 0',
              );
            }
          }
          if (oldVersion < 13) {
            await db.execute('''
CREATE TABLE IF NOT EXISTS monthly_reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  year INTEGER NOT NULL,
  month INTEGER NOT NULL,
  total_sales REAL NOT NULL DEFAULT 0,
  total_collected REAL NOT NULL DEFAULT 0,
  total_expenses REAL NOT NULL DEFAULT 0,
  net_profit REAL NOT NULL DEFAULT 0,
  snapshot_at TEXT NOT NULL,
  UNIQUE(year, month)
)
''');
            // أضف عمود remote_id لجدول backups إذا لم يكن موجوداً
            final backupCols = await db.rawQuery("PRAGMA table_info(backups)");
            final backupColNames = backupCols.map((c) => c['name']).toList();
            if (!backupColNames.contains('remote_id')) {
              await db.execute('ALTER TABLE backups ADD COLUMN remote_id TEXT');
            }
          }
          if (oldVersion < 14) {
            final cols = await db.rawQuery("PRAGMA table_info(invoices)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('unit_price')) {
              await db.execute(
                'ALTER TABLE invoices ADD COLUMN unit_price REAL DEFAULT 0.0',
              );
            }
          }
          if (oldVersion < 16) {
            final cols = await db.rawQuery("PRAGMA table_info(expenses)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('related_bill_invoice_id')) {
              await db.execute(
                'ALTER TABLE expenses ADD COLUMN related_bill_invoice_id INTEGER',
              );
            }
          }

          // ── v17: ERP expansion ──────────────────────────────────────────
          if (oldVersion < 17) {
            await _migrateToV17(db);
          }
          // ── v18: five-page simplification ───────────────────────────────
          if (oldVersion < 18) {
            await _migrateToV18(db);
          }
          // ── v20: sale returns ───────────────────────────────────────────
          if (oldVersion < 20) {
            await _migrateToV20(db);
          }
          // ── v21: sales reps (تيم) ──────────────────────────────────────
          if (oldVersion < 21) {
            await _migrateToV21(db);
          }
        },

        onOpen: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          try {
            final cols = await db.rawQuery("PRAGMA table_info(invoices)");
            final colNames = cols.map((c) => c['name']).toList();
            if (!colNames.contains('unit_price')) {
              await db.execute(
                'ALTER TABLE invoices ADD COLUMN unit_price REAL DEFAULT 0.0',
              );
            }
          } catch (_) {}

          // إنشاء جدول المصاريف بشكل آمن عند الفتح (للأجهزة القديمة)
          await db.execute('''
CREATE TABLE IF NOT EXISTS expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  amount REAL NOT NULL DEFAULT 0,
  description TEXT NOT NULL,
  date TEXT NOT NULL,
  category TEXT,
  created_at TEXT NOT NULL
)
''');
          // إنشاء جدول التقارير الشهرية
          await db.execute('''
CREATE TABLE IF NOT EXISTS monthly_reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  year INTEGER NOT NULL,
  month INTEGER NOT NULL,
  total_sales REAL NOT NULL DEFAULT 0,
  total_collected REAL NOT NULL DEFAULT 0,
  total_expenses REAL NOT NULL DEFAULT 0,
  net_profit REAL NOT NULL DEFAULT 0,
  snapshot_at TEXT NOT NULL,
  UNIQUE(year, month)
)
''');

          // أضف عمود remote_id لجدول backups إذا لم يكن موجوداً
          try {
            final backupCols = await db.rawQuery("PRAGMA table_info(backups)");
            final hasRemoteId = backupCols.any((c) => c['name'] == 'remote_id');
            if (!hasRemoteId) {
              await db.execute('ALTER TABLE backups ADD COLUMN remote_id TEXT');
            }
          } catch (_) {}
          try {
            final expCols = await db.rawQuery("PRAGMA table_info(expenses)");
            final hasLink = expCols.any(
              (c) => c['name'] == 'related_bill_invoice_id',
            );
            if (!hasLink) {
              await db.execute(
                'ALTER TABLE expenses ADD COLUMN related_bill_invoice_id INTEGER',
              );
            }
          } catch (_) {}

          // ── v17 tables (safe re-creation on every open) ───────────────
          await _ensureV17Tables(db);
          await _ensureProductsMinStockAlert(db);
          await ensureCashAccountsSchema(db);
          await ensureSalesRepsSchema(db);
          await ensurePaymentMethodSchema(db);
          await ensureReversalSchema(db);
          await ensureMonthCloseSchema(db);
        },
      ),
    );
    await _ensureDefaultAdmin();
  }

  Future<void> _createSchema(Database db) async {
    // users
    await db.execute('''
    CREATE TABLE users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL,
      created_at TEXT NOT NULL
    )''');

    // customers
    await db.execute('''
CREATE TABLE customers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,

  name TEXT NOT NULL,
  phone TEXT,
  address TEXT,
  notes TEXT,

  opening_tomato_debt REAL DEFAULT 0,
  opening_crates INTEGER DEFAULT 0,
  opening_deposit_paid REAL DEFAULT 0,

  tomato_quantity REAL DEFAULT 0,
  tomato_amount REAL DEFAULT 0,

  crates_taken INTEGER DEFAULT 0,
  crates_returned INTEGER DEFAULT 0,

  paid_amount REAL DEFAULT 0,

  deposit_paid REAL DEFAULT 0,
  deposit_received REAL DEFAULT 0,

  is_archived INTEGER DEFAULT 0,

  created_at TEXT NOT NULL
)''');

    // inventory
    await db.execute('''
    CREATE TABLE inventory (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      total_crates_owned INTEGER NOT NULL DEFAULT 0,
      warehouse_crates INTEGER NOT NULL DEFAULT 0,
      customer_crates INTEGER NOT NULL DEFAULT 0,
      damaged_crates INTEGER NOT NULL DEFAULT 0,
      lost_crates INTEGER NOT NULL DEFAULT 0,
      updated_at TEXT NOT NULL
    )''');

    // transactions
    await db.execute('''
    CREATE TABLE transactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      transaction_number TEXT NOT NULL UNIQUE,
      customer_id INTEGER,
      type TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      previous_balance INTEGER NOT NULL,
      new_balance INTEGER NOT NULL,
      notes TEXT,
      created_by INTEGER,
      created_at TEXT NOT NULL,
      FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL,
      FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
    )''');

    // invoices
    await db.execute('''
    CREATE TABLE invoices (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      invoice_number TEXT NOT NULL UNIQUE,
      customer_id INTEGER,
      customer_name TEXT DEFAULT '',
      date TEXT NOT NULL,
      transaction_type TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      previous_balance INTEGER NOT NULL,
      current_balance INTEGER NOT NULL,
      amount REAL NOT NULL DEFAULT 0,
      crates_delivered INTEGER DEFAULT 0,
      crates_returned INTEGER DEFAULT 0,
      pdf_path TEXT,
      created_at TEXT NOT NULL,
      notes TEXT,
      status TEXT DEFAULT 'unpaid',
      discount REAL DEFAULT 0.0,
      paid_amount REAL DEFAULT 0.0,
      remaining_amount REAL DEFAULT 0.0,
      unit_price REAL DEFAULT 0.0,
      cost_snapshot REAL,
      product_id INTEGER,
      hub_id INTEGER,
      payment_method TEXT,
      rep_id INTEGER,
      FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL
    )''');

    // audit_logs
    await db.execute('''
    CREATE TABLE audit_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER,
      action TEXT NOT NULL,
      old_value TEXT,
      new_value TEXT,
      timestamp TEXT NOT NULL,
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE SET NULL
    )''');

    // backups
    await db.execute('''
    CREATE TABLE backups (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      file_path TEXT NOT NULL,
      remote_id TEXT,
      created_at TEXT NOT NULL
    )''');

    // settings
    await db.execute('''
    CREATE TABLE settings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      company_name TEXT,
      phone TEXT,
      address TEXT,
      empty_crate_price REAL DEFAULT 50
    )''');
    await db.insert('settings', {
      'company_name': 'شركة الرؤية للموارد الغذائية',
      'phone': '',
      'address': '',
      'empty_crate_price': 50,
    });
    await db.execute('''
CREATE TABLE payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  payment_number TEXT NOT NULL UNIQUE,
  customer_id INTEGER,
  amount REAL NOT NULL DEFAULT 0,
  method TEXT,
  notes TEXT,
  type TEXT DEFAULT 'collect',
  created_by INTEGER,
  created_at TEXT NOT NULL,
  date TEXT,
  remaining_debt REAL DEFAULT 0,
  FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL,
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
)
''');
    //history

    await db.execute('''
CREATE TABLE crate_price_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  old_price REAL NOT NULL,
  new_price REAL NOT NULL,
  changed_at TEXT NOT NULL
)
''');
    // insert initial inventory row
    await db.insert('inventory', {
      'total_crates_owned': 0,
      'warehouse_crates': 0,
      'customer_crates': 0,
      'damaged_crates': 0,
      'lost_crates': 0,
      'updated_at': DateTime.now().toIso8601String(),
    });

    // ── جدول المصاريف ─────────────────────────────────────
    await db.execute('''
CREATE TABLE expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  amount REAL NOT NULL DEFAULT 0,
  description TEXT NOT NULL,
  date TEXT NOT NULL,
  category TEXT,
  related_bill_invoice_id INTEGER,
  created_at TEXT NOT NULL
)
''');

    // ── جدول التقارير الشهرية ──────────────────────────────
    await db.execute('''
CREATE TABLE IF NOT EXISTS monthly_reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  year INTEGER NOT NULL,
  month INTEGER NOT NULL,
  total_sales REAL NOT NULL DEFAULT 0,
  total_collected REAL NOT NULL DEFAULT 0,
  total_expenses REAL NOT NULL DEFAULT 0,
  net_profit REAL NOT NULL DEFAULT 0,
  snapshot_at TEXT NOT NULL,
  UNIQUE(year, month)
)
''');

    // ── جداول ERP الموسّعة (v17) ───────────────────────────
    await _createErpSchema(db);
    await _seedDefaultErpData(db);
  }

  Future<void> _ensureDefaultAdmin() async {
    final res = await _db.rawQuery('SELECT COUNT(*) as c FROM users');
    final count = res.isNotEmpty ? (res.first['c'] as int) : 0;
    if (count == 0) {
      final pw = _hashPassword('admin123');
      await _db.insert('users', {
        'username': 'admin',
        'password_hash': pw,
        'role': 'admin',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Expose helper methods as needed by repositories/services
  Future<int> insert(String table, Map<String, Object?> values) =>
      _db.insert(table, values);

  Future<int> insertWithConflict(String table, Map<String, Object?> values) =>
      _db.insert(table, values, conflictAlgorithm: ConflictAlgorithm.abort);

  Future<int> update(
    String table,
    Map<String, Object?> values,
    String where,
    List<Object?> whereArgs,
  ) => _db.update(table, values, where: where, whereArgs: whereArgs);
  Future<int> delete(String table, String where, List<Object?> whereArgs) =>
      _db.delete(table, where: where, whereArgs: whereArgs);
  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?>? arguments,
  ]) => _db.rawQuery(sql, arguments);

  Future<double> getEmptyCratePrice() async {
    final result = await _db.query(
      'settings',
      columns: ['empty_crate_price'],
      limit: 1,
    );

    if (result.isEmpty) return 50;

    return (result.first['empty_crate_price'] as num?)?.toDouble() ?? 50;
  }

  Future<void> updateEmptyCratePrice(double newPrice) async {
    final currentPrice = await getEmptyCratePrice();

    await _db.transaction((txn) async {
      await txn.rawUpdate(
        '''
      UPDATE settings
      SET empty_crate_price = ?
      ''',
        [newPrice],
      );

      await txn.insert('crate_price_history', {
        'old_price': currentPrice,
        'new_price': newPrice,
        'changed_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // 1. لجلب العدد (من جدول inventory وليس inventory_settings)
  Future<int> getTotalCrates() async {
    // نقوم بجلب الصف الأول من جدول inventory
    final data = await _db.query('inventory', limit: 1);

    if (data.isNotEmpty) {
      // استخدمي اسم العمود الموجود في جدولك الفعلي
      return data.first['total_crates_owned'] as int? ?? 0;
    }
    return 0;
  }

  // 2. لتحديث العدد
  Future<void> updateTotalCrates(int count) async {
    await _db.transaction((txn) async {
      final data = await txn.query('inventory', limit: 1);
      if (data.isNotEmpty) {
        final current = data.first;
        final oldTotal = (current['total_crates_owned'] as int?) ?? 0;
        final diff = count - oldTotal;

        final currentWarehouse = (current['warehouse_crates'] as int?) ?? 0;
        final newWarehouse = currentWarehouse + diff;

        await txn.update(
          'inventory',
          {
            'total_crates_owned': count,
            'warehouse_crates': newWarehouse,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [1],
        );
      } else {
        await txn.insert('inventory', {
          'id': 1,
          'total_crates_owned': count,
          'warehouse_crates': count,
          'customer_crates': 0,
          'damaged_crates': 0,
          'lost_crates': 0,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  Future<void> runInTransaction(
    Future<void> Function(Transaction txn) action,
  ) => _db.transaction(action);

  /// إغلاق قاعدة البيانات (مطلوب قبل الاستعادة)
  Future<void> closeDatabase() async {
    await _db.close();
  }

  /// إعادة فتح قاعدة البيانات (بعد الاستعادة)
  Future<void> reopenDatabase() async {
    await init();
  }

  // ── التقارير الشهرية ──────────────────────────────────────

  /// تسجيل لقطة شهرية للمبيعات/التحصيل/المصاريف/الربح
  Future<void> upsertMonthlyReport({
    required int year,
    required int month,
    required double totalSales,
    required double totalCollected,
    required double totalExpenses,
    required double netProfit,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _db.rawInsert(
      '''
      INSERT INTO monthly_reports (year, month, total_sales, total_collected, total_expenses, net_profit, snapshot_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(year, month) DO UPDATE SET
        total_sales = excluded.total_sales,
        total_collected = excluded.total_collected,
        total_expenses = excluded.total_expenses,
        net_profit = excluded.net_profit,
        snapshot_at = excluded.snapshot_at
    ''',
      [year, month, totalSales, totalCollected, totalExpenses, netProfit, now],
    );
  }

  /// جلب كل التقارير الشهرية المسجّلة مرتبة من الأحدث للأقدم
  Future<List<Map<String, Object?>>> getMonthlyReports() async {
    return _db.rawQuery('''
      SELECT * FROM monthly_reports
      ORDER BY year DESC, month DESC
    ''');
  }

  /// حساب إجماليات شهر معين من الجداول مباشرة
  Future<Map<String, double>> calcMonthTotals(int year, int month) async {
    final monthStr =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

    final salesRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM invoices WHERE strftime('%Y-%m', date) = ?",
      [monthStr],
    );
    final invoiceSales = (salesRows.first['s'] as num?)?.toDouble() ?? 0.0;
    final openingDebtRows = await _db.rawQuery(
      """
  SELECT COALESCE(SUM(opening_tomato_debt),0) as s
  FROM customers
  WHERE strftime('%Y-%m', created_at) = ?
  """,
      [monthStr],
    );

    final openingDebts =
        (openingDebtRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final sales = invoiceSales + openingDebts;

    final collectRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM payments WHERE type='collect' AND strftime('%Y-%m', created_at) = ?",
      [monthStr],
    );
    final collected = (collectRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final expRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM expenses WHERE strftime('%Y-%m', date) = ?",
      [monthStr],
    );
    final expenses = (expRows.first['s'] as num?)?.toDouble() ?? 0.0;

    return {
      'sales': sales,
      'collected': collected,
      'expenses': expenses,
      'profit': collected - expenses,
    };
  }

  /// جلب تاريخ آخر فاتورة لكل عميل (لحساب عدد أيام الاحتفاظ بالصناديق)
  Future<Map<int, String>> getLastInvoiceDatePerCustomer() async {
    final rows = await _db.rawQuery('''
    SELECT customer_id, MAX(date) as last_date
    FROM invoices
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
  ''');

    final map = <int, String>{};
    for (final r in rows) {
      final cid = r['customer_id'] as int?;
      final date = r['last_date'] as String?;
      if (cid != null && date != null) {
        map[cid] = date;
      }
    }
    return map;
  }

  /// حساب إجماليات يوم واحد محدد (بنفس منطق calcMonthTotals لكن لتاريخ واحد فقط)
  /// = مبيعات الفواتير (date) + مديونية العملاء الجدد بنفس اليوم (created_at)
  Future<Map<String, double>> calcDayTotals(
    int year,
    int month,
    int day,
  ) async {
    final dayStr =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

    final salesRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM invoices WHERE date = ?",
      [dayStr],
    );
    final invoiceSales = (salesRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final openingDebtRows = await _db.rawQuery(
      """
  SELECT COALESCE(SUM(opening_tomato_debt),0) as s
  FROM customers
  WHERE date(created_at) = ?
  """,
      [dayStr],
    );
    final openingDebts =
        (openingDebtRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final sales = invoiceSales + openingDebts;

    final collectRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM payments WHERE type='collect' AND date(created_at) = ?",
      [dayStr],
    );
    final collected = (collectRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final expRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM expenses WHERE date = ?",
      [dayStr],
    );
    final expenses = (expRows.first['s'] as num?)?.toDouble() ?? 0.0;

    return {
      'sales': sales,
      'collected': collected,
      'expenses': expenses,
      'profit': sales - expenses,
    };
  }

  Future<void> recalculateCustomerCrates() async {
    final rows = await _db.rawQuery('''
    SELECT COALESCE(SUM(opening_crates + crates_taken - crates_returned), 0) as total
    FROM customers
    WHERE is_archived = 0
  ''');

    final customerCrates = (rows.first['total'] as num?)?.toInt() ?? 0;

    await _db.rawUpdate(
      '''
    UPDATE inventory
    SET customer_crates = ?, updated_at = ?
    WHERE id = 1
    ''',
      [customerCrates, DateTime.now().toIso8601String()],
    );
  }

  /// حساب إجماليات سنة كاملة (كل شهورها)
  Future<Map<String, double>> calcYearTotals(int year) async {
    final yearStr = year.toString();

    final salesRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM invoices WHERE strftime('%Y', date) = ?",
      [yearStr],
    );
    final invoiceSales = (salesRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final openingDebtRows = await _db.rawQuery(
      """
SELECT COALESCE(SUM(opening_tomato_debt),0) as s
FROM customers
WHERE strftime('%Y', created_at) = ?
""",
      [yearStr],
    );
    final openingDebts =
        (openingDebtRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final sales = invoiceSales + openingDebts;

    final collectRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM payments WHERE type='collect' AND strftime('%Y', created_at) = ?",
      [yearStr],
    );
    final collected = (collectRows.first['s'] as num?)?.toDouble() ?? 0.0;

    final expRows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as s FROM expenses WHERE strftime('%Y', date) = ?",
      [yearStr],
    );
    final expenses = (expRows.first['s'] as num?)?.toDouble() ?? 0.0;

    return {
      'sales': sales,
      'collected': collected,
      'expenses': expenses,
      'profit': sales - expenses,
    };
  }

  // ════════════════════════════════════════════════════════════════
  // ERP v17 — Schema creation & migration helpers
  // ════════════════════════════════════════════════════════════════

  Future<void> _createErpSchema(Database db) async {
    // products
    await db.execute('''
CREATE TABLE IF NOT EXISTS products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  unit TEXT NOT NULL DEFAULT 'carton',
  description TEXT,
  min_stock_alert REAL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
)''');

    // suppliers
    await db.execute('''
CREATE TABLE IF NOT EXISTS suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  phone TEXT,
  address TEXT,
  notes TEXT,
  opening_balance REAL NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
)''');

    // hubs (central warehouse + vehicles)
    await db.execute('''
CREATE TABLE IF NOT EXISTS hubs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  hub_type TEXT NOT NULL DEFAULT 'warehouse',
  description TEXT,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
)''');

    // product stock per hub
    await db.execute('''
CREATE TABLE IF NOT EXISTS hub_stock (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  hub_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  quantity REAL NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  FOREIGN KEY(hub_id) REFERENCES hubs(id),
  FOREIGN KEY(product_id) REFERENCES products(id),
  UNIQUE(hub_id, product_id)
)''');

    // company-wide weighted average cost per product
    await db.execute('''
CREATE TABLE IF NOT EXISTS product_wac (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL UNIQUE,
  current_wac REAL NOT NULL DEFAULT 0,
  total_quantity REAL NOT NULL DEFAULT 0,
  total_value REAL NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  FOREIGN KEY(product_id) REFERENCES products(id)
)''');

    // WAC change audit log
    await db.execute('''
CREATE TABLE IF NOT EXISTS wac_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  wac_before REAL NOT NULL DEFAULT 0,
  wac_after REAL NOT NULL,
  qty_before REAL NOT NULL DEFAULT 0,
  qty_added REAL NOT NULL,
  cost_per_unit REAL NOT NULL,
  trigger_ref TEXT NOT NULL,
  trigger_type TEXT NOT NULL DEFAULT 'purchase',
  recorded_at TEXT NOT NULL,
  FOREIGN KEY(product_id) REFERENCES products(id)
)''');

    // purchase headers
    await db.execute('''
CREATE TABLE IF NOT EXISTS purchase_documents (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  document_number TEXT NOT NULL UNIQUE,
  supplier_id INTEGER,
  hub_id INTEGER NOT NULL DEFAULT 1,
  purchase_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'posted',
  total_amount REAL NOT NULL DEFAULT 0,
  transport_cost REAL NOT NULL DEFAULT 0,
  paid_amount REAL NOT NULL DEFAULT 0,
  notes TEXT,
  created_by INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY(supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL,
  FOREIGN KEY(hub_id) REFERENCES hubs(id),
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
)''');

    // purchase line items (each line has WAC snapshot before/after)
    await db.execute('''
CREATE TABLE IF NOT EXISTS purchase_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  purchase_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  quantity REAL NOT NULL,
  unit_cost REAL NOT NULL,
  transport_cost_allocated REAL NOT NULL DEFAULT 0,
  effective_unit_cost REAL NOT NULL,
  wac_before REAL NOT NULL DEFAULT 0,
  wac_after REAL NOT NULL DEFAULT 0,
  FOREIGN KEY(purchase_id) REFERENCES purchase_documents(id) ON DELETE CASCADE,
  FOREIGN KEY(product_id) REFERENCES products(id)
)''');

    // internal stock transfers (warehouse ↔ vehicle, vehicle ↔ vehicle)
    await db.execute('''
CREATE TABLE IF NOT EXISTS stock_transfers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transfer_ref TEXT NOT NULL UNIQUE,
  source_hub_id INTEGER NOT NULL,
  dest_hub_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  quantity REAL NOT NULL,
  wac_at_transfer REAL NOT NULL DEFAULT 0,
  value_transferred REAL NOT NULL DEFAULT 0,
  transfer_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'completed',
  notes TEXT,
  created_by INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY(source_hub_id) REFERENCES hubs(id),
  FOREIGN KEY(dest_hub_id) REFERENCES hubs(id),
  FOREIGN KEY(product_id) REFERENCES products(id),
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
)''');

    // immutable inventory movement ledger (source of truth)
    await db.execute('''
CREATE TABLE IF NOT EXISTS inventory_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  movement_ref TEXT NOT NULL UNIQUE,
  movement_type TEXT NOT NULL,
  product_id INTEGER NOT NULL,
  source_hub_id INTEGER,
  dest_hub_id INTEGER,
  quantity REAL NOT NULL,
  wac_at_movement REAL NOT NULL DEFAULT 0,
  value_moved REAL NOT NULL DEFAULT 0,
  related_doc_id INTEGER,
  related_doc_type TEXT,
  posted_date TEXT NOT NULL,
  posted_by INTEGER,
  node_id TEXT NOT NULL DEFAULT 'A',
  sync_status TEXT NOT NULL DEFAULT 'local',
  created_at TEXT NOT NULL,
  FOREIGN KEY(product_id) REFERENCES products(id),
  FOREIGN KEY(source_hub_id) REFERENCES hubs(id),
  FOREIGN KEY(dest_hub_id) REFERENCES hubs(id),
  FOREIGN KEY(posted_by) REFERENCES users(id) ON DELETE SET NULL
)''');

    // frozen cost snapshot per sold line
    await db.execute('''
CREATE TABLE IF NOT EXISTS sale_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  invoice_id INTEGER,
  product_id INTEGER NOT NULL,
  hub_id INTEGER NOT NULL,
  quantity REAL NOT NULL,
  sale_price REAL NOT NULL,
  wac_at_sale REAL NOT NULL,
  profit_per_unit REAL NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY(invoice_id) REFERENCES invoices(id) ON DELETE SET NULL,
  FOREIGN KEY(product_id) REFERENCES products(id),
  FOREIGN KEY(hub_id) REFERENCES hubs(id)
)''');

    // payments to suppliers
    await db.execute('''
CREATE TABLE IF NOT EXISTS supplier_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  payment_ref TEXT NOT NULL UNIQUE,
  supplier_id INTEGER NOT NULL,
  purchase_id INTEGER,
  amount REAL NOT NULL,
  payment_date TEXT NOT NULL,
  method TEXT DEFAULT 'cash',
  notes TEXT,
  created_by INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY(supplier_id) REFERENCES suppliers(id),
  FOREIGN KEY(purchase_id) REFERENCES purchase_documents(id) ON DELETE SET NULL,
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
)''');

    // ── Treasury Transactions (سجل حركة الخزينة العامة) ──────
    await db.execute('''
CREATE TABLE IF NOT EXISTS treasury_transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transaction_ref TEXT NOT NULL UNIQUE,
  transaction_type TEXT NOT NULL,
  amount REAL NOT NULL,
  related_id INTEGER,
  related_type TEXT,
  driver_id INTEGER,
  notes TEXT,
  date TEXT NOT NULL,
  created_by INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY(driver_id) REFERENCES users(id) ON DELETE SET NULL
)''');

    // ── Driver Custodies & Advances (عهد وسلف السائقين) ──────
    await db.execute('''
CREATE TABLE IF NOT EXISTS driver_custodies (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  custody_ref TEXT NOT NULL UNIQUE,
  driver_id INTEGER NOT NULL,
  driver_name TEXT NOT NULL,
  hub_id INTEGER,
  type TEXT NOT NULL,
  amount REAL NOT NULL,
  date TEXT NOT NULL,
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TEXT NOT NULL,
  FOREIGN KEY(driver_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY(hub_id) REFERENCES hubs(id) ON DELETE SET NULL
)''');

    await _createSaleReturnsSchema(db);
  }

  Future<void> _createSaleReturnsSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS sale_returns (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  return_number TEXT NOT NULL UNIQUE,
  customer_id INTEGER,
  customer_name TEXT,
  hub_id INTEGER NOT NULL DEFAULT 1,
  return_date TEXT NOT NULL,
  total_amount REAL NOT NULL DEFAULT 0,
  refund_cash INTEGER NOT NULL DEFAULT 0,
  paid_amount REAL NOT NULL DEFAULT 0,
  cash_account_id INTEGER NOT NULL DEFAULT 1,
  notes TEXT,
  created_by INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL,
  FOREIGN KEY(hub_id) REFERENCES hubs(id),
  FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL
)''');

    // A return may point at the sale invoice it came from (nullable, so
    // returns recorded without an invoice keep working).
    final returnCols = await db.rawQuery('PRAGMA table_info(sale_returns)');
    if (!returnCols.any((c) => c['name'] == 'invoice_id')) {
      await db.execute('ALTER TABLE sale_returns ADD COLUMN invoice_id INTEGER');
    }

    await db.execute('''
CREATE TABLE IF NOT EXISTS sale_return_lines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  return_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  quantity REAL NOT NULL,
  unit_price REAL NOT NULL,
  wac_at_return REAL NOT NULL DEFAULT 0,
  line_total REAL NOT NULL DEFAULT 0,
  FOREIGN KEY(return_id) REFERENCES sale_returns(id) ON DELETE CASCADE,
  FOREIGN KEY(product_id) REFERENCES products(id)
)''');
  }

  /// Seed default ERP data on first creation or v17 migration.
  /// Uses INSERT OR IGNORE to be idempotent.
  Future<void> _seedDefaultErpData(Database db) async {
    final now = DateTime.now().toIso8601String();

    // 1. Default admin user
    final usersCount = await db.rawQuery('SELECT COUNT(*) as c FROM users');
    if ((usersCount.first['c'] as int? ?? 0) == 0) {
      final pw = _hashPassword('admin123');
      await db.rawInsert(
        "INSERT OR IGNORE INTO users (id, username, password_hash, role, created_at) VALUES (1, 'admin', ?, 'admin', ?)",
        [pw, now],
      );
    }

    // 2. Default products
    for (final p in [
      {'name': 'كراتين بطاطس', 'unit': 'كرتون', 'alert': 50.0},
      {'name': 'كراتين كاتشب', 'unit': 'كرتون', 'alert': 30.0},
      {'name': 'أكياس مايونيز', 'unit': 'كيس', 'alert': 40.0},
      {'name': 'موزاريلا', 'unit': 'كيلو', 'alert': 25.0},
    ]) {
      final exists = await db.rawQuery(
        'SELECT 1 FROM products WHERE TRIM(name) = ? LIMIT 1',
        [p['name']],
      );
      if (exists.isNotEmpty) continue;
      await db.rawInsert(
        'INSERT OR IGNORE INTO products (name, unit, min_stock_alert, is_active, created_at) VALUES (?, ?, ?, 1, ?)',
        [p['name'], p['unit'], p['alert'], now],
      );
    }

    // 3. Default central warehouse hub (id=1)
    await db.rawInsert(
      "INSERT OR IGNORE INTO hubs (id, name, hub_type, is_active, created_at) VALUES (1, 'المخزن الرئيسي', 'warehouse', 1, ?)",
      [now],
    );

    // 4. Default main cashbox / treasury transaction
    final txCount = await db.rawQuery('SELECT COUNT(*) as c FROM treasury_transactions');
    if ((txCount.first['c'] as int? ?? 0) == 0) {
      await db.rawInsert(
        "INSERT OR IGNORE INTO treasury_transactions (transaction_ref, transaction_type, amount, date, notes, created_at) VALUES ('TRZ_INIT_001', 'capital_deposit', 0.0, ?, 'افتتاح الخزينة الرئيسية', ?)",
        [AppConfig.openingDateIso, now],
      );
    }

    // 5. Seed product_wac rows for each product
    final products = await db.rawQuery('SELECT id FROM products');
    for (final p in products) {
      await db.rawInsert(
        'INSERT OR IGNORE INTO product_wac (product_id, current_wac, total_quantity, total_value, updated_at) VALUES (?, 0, 0, 0, ?)',
        [p['id'] as int, now],
      );
    }

    // 6. Ensure default company name in settings
    try {
      final settings = await db.rawQuery('SELECT * FROM settings LIMIT 1');
      if (settings.isEmpty) {
        await db.rawInsert(
          "INSERT OR IGNORE INTO settings (company_name, phone, address, empty_crate_price) VALUES ('شركة الرؤية للموارد الغذائية', '', '', 50)",
        );
      } else {
        final current = settings.first['company_name'] as String?;
        if (current == null || current.isEmpty || current == 'شركة عابدين للتوزيع') {
          await db.rawUpdate(
            "UPDATE settings SET company_name = 'شركة الرؤية للموارد الغذائية'",
          );
        }
      }
    } catch (_) {}
  }

  /// Defensive check: ensures min_stock_alert column exists in products table.
  Future<void> _ensureProductsMinStockAlert(DatabaseExecutor db) async {
    try {
      final prodCols = await db.rawQuery("PRAGMA table_info(products)");
      final hasMinAlert = prodCols.any((c) => c['name'] == 'min_stock_alert');
      if (!hasMinAlert) {
        await db.execute(
          'ALTER TABLE products ADD COLUMN min_stock_alert REAL DEFAULT 0',
        );
      }
    } catch (_) {}
  }

  /// Full v17 migration for existing databases (oldVersion < 17).
  Future<void> _migrateToV17(Database db) async {
    // 1. Alter existing tables (guard with PRAGMA check)
    final paymentCols = await db.rawQuery("PRAGMA table_info(payments)");
    final payColNames = paymentCols.map((c) => c['name']).toSet();
    if (!payColNames.contains('date')) {
      await db.execute('ALTER TABLE payments ADD COLUMN date TEXT');
      // Back-fill date from created_at
      await db.rawUpdate(
        "UPDATE payments SET date = substr(created_at, 1, 10) WHERE date IS NULL",
      );
    }

    final invoiceCols = await db.rawQuery("PRAGMA table_info(invoices)");
    final invColNames = invoiceCols.map((c) => c['name']).toSet();
    if (!invColNames.contains('product_id')) {
      await db.execute('ALTER TABLE invoices ADD COLUMN product_id INTEGER');
    }
    if (!invColNames.contains('hub_id')) {
      await db.execute('ALTER TABLE invoices ADD COLUMN hub_id INTEGER');
    }
    if (!invColNames.contains('cost_snapshot')) {
      await db.execute(
        'ALTER TABLE invoices ADD COLUMN cost_snapshot REAL DEFAULT 0.0',
      );
    }

    // 2. Create all new ERP tables
    await _createErpSchema(db);

    // 3. Defensive check for min_stock_alert
    await _ensureProductsMinStockAlert(db);

    // 4. Seed default data
    await _seedDefaultErpData(db);
  }

  /// v18: five-page simplification. The data is not real, so no copy is kept.
  ///  - returns, reconciliations and the node A/B sync queue are removed
  ///  - every stock line moves to the main warehouse
  ///  - treasury rows that duplicated an operation are removed; the treasury
  ///    page now reads every operation from its source (see [ledgerSql])
  Future<void> _migrateToV18(Database db) async {
    for (final t in ['returns', 'stock_reconciliations', 'sync_outbox', 'sync_inbox']) {
      await db.execute('DROP TABLE IF EXISTS $t');
    }
    await moveAllStockToMainWarehouse(db);
    await db.execute(
      "DELETE FROM treasury_transactions WHERE transaction_type IN "
      "('expense', 'supplier_payment', 'sale_return_refund', 'purchase_return_refund') "
      "OR (transaction_type = 'collection' AND COALESCE(related_type, '') != 'invoice')",
    );
  }

  /// v19 (safe on every open): cash accounts (الخزنة، الأشخاص، المحفظة),
  /// transfers between them, the account of each money row, and the product
  /// color and size.
  Future<void> ensureCashAccountsSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS cash_accounts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  kind TEXT NOT NULL DEFAULT 'person',
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
)''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS cash_transfers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  from_account_id INTEGER NOT NULL,
  to_account_id INTEGER NOT NULL,
  amount REAL NOT NULL,
  date TEXT NOT NULL,
  notes TEXT,
  created_at TEXT NOT NULL
)''');
    final now = DateTime.now().toIso8601String();
    await db.rawInsert(
      "INSERT OR IGNORE INTO cash_accounts (id, name, kind, is_active, created_at) "
      "VALUES (1, 'الخزنة', 'box', 1, ?)",
      [now],
    );
    Future<void> addColumn(String table, String column, String type) async {
      final cols = await db.rawQuery('PRAGMA table_info($table)');
      if (cols.isEmpty) return;
      if (!cols.any((c) => c['name'] == column)) {
        await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
      }
    }

    for (final t in [
      'purchase_documents',
      'supplier_payments',
      'payments',
      'expenses',
      'treasury_transactions',
      'invoices',
    ]) {
      await addColumn(t, 'cash_account_id', 'INTEGER NOT NULL DEFAULT 1');
    }
    await addColumn('products', 'color', "TEXT NOT NULL DEFAULT ''");
    await addColumn('products', 'size', "TEXT NOT NULL DEFAULT ''");
    await addColumn('invoices', 'payment_method', 'TEXT');
  }

  /// v20: customer sale returns tables.
  Future<void> _migrateToV20(Database db) async {
    await _createSaleReturnsSchema(db);
  }

  /// v21: sales reps (تيم المناديب) and the rep on each sale invoice.
  /// Additive only: the new table and one nullable column, so existing data
  /// and older backup files keep working.
  Future<void> _migrateToV21(Database db) async {
    await ensureSalesRepsSchema(db);
    await ensurePaymentMethodSchema(db);
  }

  /// Called on every DB open — the reps table and the invoice column, safe on
  /// any schema version.
  Future<void> ensureSalesRepsSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS sales_reps (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  phone TEXT,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
)''');
    final cols = await db.rawQuery('PRAGMA table_info(invoices)');
    if (cols.isNotEmpty && !cols.any((c) => c['name'] == 'rep_id')) {
      await db.execute('ALTER TABLE invoices ADD COLUMN rep_id INTEGER');
    }
  }

  /// v22: طريقة الدفع (كاش / تحويل / آجل) on sale and purchase invoices.
  /// Additive: one nullable column each, safe on every open.
  Future<void> ensurePaymentMethodSchema(Database db) async {
    for (final table in ['invoices', 'purchase_documents']) {
      final cols = await db.rawQuery('PRAGMA table_info($table)');
      if (cols.isEmpty) continue;
      if (!cols.any((c) => c['name'] == 'payment_method')) {
        await db.execute('ALTER TABLE $table ADD COLUMN payment_method TEXT');
      }
    }
  }

  /// v23: إلغاء عملية مسجّلة (reversal).
  ///
  /// Every document that can be reversed carries `cancelled_at` and
  /// `cancelled_by`, so the row stays in the database for the record while the
  /// ledger, the balances and the pages stop counting it. `reversals` keeps one
  /// row per reversal with who did it and why. Additive and safe on every open.
  Future<void> ensureReversalSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS reversals (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  doc_type TEXT NOT NULL,
  doc_id INTEGER NOT NULL,
  doc_ref TEXT,
  reason TEXT,
  amount REAL DEFAULT 0,
  reversed_by INTEGER,
  reversed_by_name TEXT,
  reversed_at TEXT NOT NULL
)''');
    const tables = [
      'invoices',
      'purchase_documents',
      'supplier_payments',
      'payments',
      'expenses',
      'sale_returns',
      'treasury_transactions',
      'cash_transfers',
    ];
    for (final table in tables) {
      final cols = await db.rawQuery('PRAGMA table_info($table)');
      if (cols.isEmpty) continue;
      if (!cols.any((c) => c['name'] == 'cancelled_at')) {
        await db.execute('ALTER TABLE $table ADD COLUMN cancelled_at TEXT');
      }
      if (!cols.any((c) => c['name'] == 'cancelled_by')) {
        await db.execute('ALTER TABLE $table ADD COLUMN cancelled_by INTEGER');
      }
    }
  }

  /// v24: تقفيل الشهر (monthly close).
  ///
  /// One row per closed month, holding the totals of that month at the moment
  /// it was closed and who closed it. Closing a month does not move any money
  /// or stock: balances carry over on their own, and the dashboard starts its
  /// flows from the first day after the last close.
  Future<void> ensureMonthCloseSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS month_closes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  period TEXT NOT NULL UNIQUE,
  closed_at TEXT NOT NULL,
  closed_by INTEGER,
  closed_by_name TEXT,
  snapshot TEXT
)''');
  }

  /// Puts each product's total stock in the main warehouse (hub 1).
  Future<void> moveAllStockToMainWarehouse(DatabaseExecutor db) async {
    final now = DateTime.now().toIso8601String();
    final totals = await db.rawQuery(
      'SELECT product_id, SUM(quantity) AS q FROM hub_stock GROUP BY product_id',
    );
    await db.execute('DELETE FROM hub_stock');
    for (final r in totals) {
      await db.insert('hub_stock', {
        'hub_id': AppConfig.mainWarehouseId,
        'product_id': r['product_id'],
        'quantity': (r['q'] as num?)?.toDouble() ?? 0.0,
        'updated_at': now,
      });
    }
  }

  /// Called on every DB open — ensures v17 tables exist (safe for all versions).
  Future<void> _ensureV17Tables(Database db) async {
    await _createErpSchema(db);
    await _ensureProductsMinStockAlert(db);
  }

  // ════════════════════════════════════════════════════════════════
  // ERP helper queries (used by WacService & InventoryService)
  // ════════════════════════════════════════════════════════════════

  /// Get current WAC data for a product (company-wide).
  Future<Map<String, dynamic>?> getProductWac(
    int productId, [
    DatabaseExecutor? executor,
  ]) async {
    final db = executor ?? _db;
    final rows = await db.rawQuery(
      'SELECT * FROM product_wac WHERE product_id = ?',
      [productId],
    );
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  /// Get stock quantity for product at a specific hub.
  Future<double> getHubStock(
    int hubId,
    int productId, [
    DatabaseExecutor? executor,
  ]) async {
    final db = executor ?? _db;
    final rows = await db.rawQuery(
      'SELECT quantity FROM hub_stock WHERE hub_id = ? AND product_id = ?',
      [hubId, productId],
    );
    if (rows.isEmpty) return 0.0;
    return (rows.first['quantity'] as num?)?.toDouble() ?? 0.0;
  }

  /// Upsert hub_stock (insert or update atomically).
  Future<void> upsertHubStock(
    Transaction txn,
    int hubId,
    int productId,
    double newQty,
  ) async {
    final now = DateTime.now().toIso8601String();
    await txn.rawInsert('''
      INSERT INTO hub_stock (hub_id, product_id, quantity, updated_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(hub_id, product_id)
      DO UPDATE SET quantity = excluded.quantity, updated_at = excluded.updated_at
    ''', [hubId, productId, newQty, now]);
  }

  /// Update product_wac after a purchase (company-wide).
  Future<void> updateProductWac(
    Transaction txn,
    int productId,
    double newWac,
    double newTotalQty,
    double newTotalValue,
  ) async {
    final now = DateTime.now().toIso8601String();
    await txn.rawInsert('''
      INSERT INTO product_wac (product_id, current_wac, total_quantity, total_value, updated_at)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(product_id)
      DO UPDATE SET
        current_wac = excluded.current_wac,
        total_quantity = excluded.total_quantity,
        total_value = excluded.total_value,
        updated_at = excluded.updated_at
    ''', [productId, newWac, newTotalQty, newTotalValue, now]);
  }

  /// Get all hubs.
  Future<List<Map<String, Object?>>> getHubs({bool activeOnly = true}) async {
    final where = activeOnly ? 'WHERE is_active = 1' : '';
    return _db.rawQuery('SELECT * FROM hubs $where ORDER BY hub_type, name');
  }

  /// Get all products.
  Future<List<Map<String, Object?>>> getProducts({
    bool activeOnly = true,
  }) async {
    final where = activeOnly ? 'WHERE is_active = 1' : '';
    return _db.rawQuery('SELECT * FROM products $where ORDER BY name');
  }

  /// Cash in the treasury: every money operation from every page
  /// (see [ledgerSql]).
  Future<double> getTreasuryBalance() async {
    final rows = await _db.rawQuery(cashBalanceSql);
    return (rows.first['balance'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get total unsettled custody/advances for a driver.
  Future<double> getDriverCustodyBalance(int driverId) async {
    final rows = await _db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS balance FROM driver_custodies WHERE driver_id = ? AND status = 'pending'",
      [driverId],
    );
    return (rows.first['balance'] as num?)?.toDouble() ?? 0.0;
  }
}
