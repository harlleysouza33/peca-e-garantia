import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({
    this.customPath,
    this.databaseFactoryOverride,
  });

  static const String databaseName = 'peca_e_garantia.db';
  static const int databaseVersion = 1;

  final String? customPath;
  final DatabaseFactory? databaseFactoryOverride;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final dbPath = customPath ?? p.join(await factory.getDatabasesPath(), databaseName);

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE appliances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        brand_model TEXT,
        notes TEXT,
        FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE service_orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        appliance_id INTEGER NOT NULL,
        service_date TEXT NOT NULL,
        defect_description TEXT NOT NULL,
        parts_replaced TEXT NOT NULL,
        amount_cents INTEGER NOT NULL DEFAULT 0,
        no_warranty INTEGER NOT NULL DEFAULT 0,
        warranty_months INTEGER NOT NULL DEFAULT 3,
        warranty_end_date TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (appliance_id) REFERENCES appliances(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_clients_search ON clients(name, phone, address)',
    );
    await db.execute(
      'CREATE INDEX idx_os_service_date ON service_orders(service_date DESC, id DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_appliances_client ON appliances(client_id)',
    );
    await db.execute(
      'CREATE INDEX idx_os_appliance ON service_orders(appliance_id)',
    );
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _db = null;
  }
}
