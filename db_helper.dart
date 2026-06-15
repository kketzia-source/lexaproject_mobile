import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  static Future<Database> initDB() async {
    String path = join(await getDatabasesPath(), 'kasir.db');

    return await openDatabase(
      path,
      version: 2, // 🔥 WAJIB NAIK VERSION
      onCreate: (db, version) async {
        // 🔷 TABLE PRODUK
        await db.execute('''
          CREATE TABLE products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            price INTEGER,
            image TEXT,
            updated_at TEXT,
            synced INTEGER
          )
        ''');

        // 🔷 TABLE RIWAYAT
        await db.execute('''
          CREATE TABLE riwayat(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            jam TEXT,
            nama TEXT,
            produk TEXT,
            total INTEGER,
            created_at TEXT
          )
        ''');
      },

      // 🔥 MIGRASI (SUPAYA DATA LAMA TIDAK HILANG)
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE riwayat(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              jam TEXT,
              nama TEXT,
              produk TEXT,
              total INTEGER,
              created_at TEXT
            )
          ''');
        }
      },
    );
  }

  // ========================
  // 🔥 PRODUK
  // ========================

  static Future<int> insertProduk(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('products', data);
  }

  static Future<List<Map<String, dynamic>>> getProduk() async {
    final db = await database;
    return await db.query('products');
  }

  // ========================
  // 🔥 RIWAYAT
  // ========================

  static Future<int> insertRiwayat(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('riwayat', data);
  }

  static Future<List<Map<String, dynamic>>> getRiwayat() async {
    final db = await database;
    return await db.query('riwayat', orderBy: 'id DESC');
  }
}