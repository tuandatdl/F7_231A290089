// lib/models/ghi_chu.dart
class GhiChu {
  final int? id; // null khi chưa lưu xuống CSDL
  final String tieuDe;
  final String noiDung;
  final bool ghim;
  final DateTime capNhatLuc;

  const GhiChu({
    this.id,
    required this.tieuDe,
    required this.noiDung,
    this.ghim = false,
    required this.capNhatLuc,
  });

  /// Tạo bản sao cập nhật vài trường.
  /// Lưu ý: id ?? this.id không thể gán về null; khi Hoàn tác xóa phải dựng đối tượng mới.
  GhiChu copyWith({
    int? id,
    String? tieuDe,
    String? noiDung,
    bool? ghim,
    DateTime? capNhatLuc,
  }) {
    return GhiChu(
      id: id ?? this.id,
      tieuDe: tieuDe ?? this.tieuDe,
      noiDung: noiDung ?? this.noiDung,
      ghim: ghim ?? this.ghim,
      capNhatLuc: capNhatLuc ?? this.capNhatLuc,
    );
  }

  /// Chuyển sang Map để ghi xuống sqflite.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id, // Bỏ khóa id khi null để SQLite tự cấp AUTOINCREMENT
      'tieu_de': tieuDe,
      'noi_dung': noiDung,
      'ghim': ghim ? 1 : 0, // SQLite không có kiểu bool -> quy ước 1/0
      'cap_nhat_luc': capNhatLuc.millisecondsSinceEpoch, // Lưu mili giây để ORDER BY chính xác
    };
  }

  /// Đọc ngược từ Map mà sqflite trả về.
  factory GhiChu.fromMap(Map<String, Object?> m) {
    return GhiChu(
      id: m['id'] as int?,
      tieuDe: (m['tieu_de'] as String?) ?? '',
      noiDung: (m['noi_dung'] as String?) ?? '',
      ghim: ((m['ghim'] as int?) ?? 0) == 1,
      capNhatLuc: DateTime.fromMillisecondsSinceEpoch(
        (m['cap_nhat_luc'] as int?) ?? 0,
      ),
    );
  }

  /// Định dạng "14:05 06/12" gọn nhẹ không cần gói ngoài.
  String get thoiGianNgan {
    String hai(int n) => n.toString().padLeft(2, '0');
    return '${hai(capNhatLuc.hour)}:${hai(capNhatLuc.minute)} '
        '${hai(capNhatLuc.day)}/${hai(capNhatLuc.month)}';
  }
}
