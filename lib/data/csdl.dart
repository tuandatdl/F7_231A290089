// lib/data/csdl.dart
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/ghi_chu.dart';

class Csdl {
  // Singleton: cả app chỉ mở MỘT kết nối tới tệp .db
  Csdl._tao();
  static final Csdl instance = Csdl._tao();

  static const String _tenTep = 'ghi_chu.db';
  static const int _phienBan = 2;

  static const String bang = 'ghi_chu';
  static const String cId = 'id';
  static const String cTieuDe = 'tieu_de';
  static const String cNoiDung = 'noi_dung';
  static const String cGhim = 'ghim';
  static const String cCapNhat = 'cap_nhat_luc';

  Database? _db;

  Future<Database> _moDb() async {
    if (_db != null) return _db!;

    final duongDan = p.join(await getDatabasesPath(), _tenTep);
    _db = await openDatabase(
      duongDan,
      version: _phienBan,
      onCreate: _taoBang,
      onUpgrade: _nangCap,
      onConfigure: (db) async {
        // Bật ràng buộc khóa ngoại (mặc định SQLite tắt)
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _db!;
  }

  Future<void> _taoBang(Database db, int phienBan) async {
    await db.execute('''
      CREATE TABLE $bang (
        $cId INTEGER PRIMARY KEY AUTOINCREMENT,
        $cTieuDe TEXT NOT NULL,
        $cNoiDung TEXT NOT NULL DEFAULT '',
        $cGhim INTEGER NOT NULL DEFAULT 0,
        $cCapNhat INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_cap_nhat ON $bang($cCapNhat DESC)');
    await _themMau(db);
  }

  /// Nâng cấp cấu trúc bảng bằng ALTER TABLE để bảo toàn dữ liệu cũ của người dùng.
  Future<void> _nangCap(Database db, int cu, int moi) async {
    if (cu < 2) {
      await db.execute(
        'ALTER TABLE $bang ADD COLUMN $cGhim INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _themMau(Database db) async {
    final gio = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    batch.insert(bang, {
      cTieuDe: 'Chào mừng Đỗ Lê Tuấn Đạt',
      cNoiDung: 'Vuốt sang trái để xóa. Bấm vào ghi chú để sửa nội dung.',
      cGhim: 1,
      cCapNhat: gio,
    });
    batch.insert(bang, {
      cTieuDe: 'Mẹo tìm kiếm & sắp xếp',
      cNoiDung: 'Dùng ô tìm kiếm ở trên để lọc theo tiêu đề hoặc nội dung.',
      cGhim: 0,
      cCapNhat: gio - 60000,
    });
    await batch.commit(noResult: true);
  }

  // --- CREATE ---
  Future<int> them(GhiChu gc) async {
    final db = await _moDb();
    return db.insert(bang, gc.toMap());
  }

  // --- READ ---
  Future<List<GhiChu>> danhSach({
    String tuKhoa = '',
    bool theoTieuDe = false,
  }) async {
    final db = await _moDb();
    String? dieuKien;
    List<Object?>? thamSo;

    if (tuKhoa.trim().isNotEmpty) {
      dieuKien = '$cTieuDe LIKE ? OR $cNoiDung LIKE ?';
      final mau = '%${tuKhoa.trim()}%';
      thamSo = [mau, mau];
    }

    final rows = await db.query(
      bang,
      where: dieuKien,
      whereArgs: thamSo,
      orderBy: theoTieuDe
          ? '$cGhim DESC, $cTieuDe COLLATE NOCASE ASC'
          : '$cGhim DESC, $cCapNhat DESC',
    );
    return rows.map(GhiChu.fromMap).toList();
  }

  Future<int> dem() async {
    final db = await _moDb();
    final kq = await db.rawQuery('SELECT COUNT(*) FROM $bang');
    return Sqflite.firstIntValue(kq) ?? 0;
  }

  // --- UPDATE ---
  Future<int> capNhat(GhiChu gc) async {
    if (gc.id == null) {
      throw ArgumentError('Ghi chú chưa có id thì phải gọi them(), không phải capNhat()');
    }
    final db = await _moDb();
    return db.update(
      bang,
      gc.toMap(),
      where: '$cId = ?',
      whereArgs: [gc.id],
    );
  }

  Future<int> doiGhim(int id, bool ghim) async {
    final db = await _moDb();
    return db.update(
      bang,
      {
        cGhim: ghim ? 1 : 0,
        cCapNhat: DateTime.now().millisecondsSinceEpoch,
      },
      where: '$cId = ?',
      whereArgs: [id],
    );
  }

  // --- DELETE ---
  Future<int> xoa(int id) async {
    final db = await _moDb();
    return db.delete(bang, where: '$cId = ?', whereArgs: [id]);
  }

  /// Xóa toàn bộ bảng trong MỘT giao dịch (Transaction) duy nhất.
  Future<int> xoaHet() async {
    final db = await _moDb();
    late int n;
    await db.transaction((txn) async {
      n = await txn.delete(bang);
    });
    return n;
  }

  Future<void> dong() async {
    await _db?.close();
    _db = null;
  }
}
