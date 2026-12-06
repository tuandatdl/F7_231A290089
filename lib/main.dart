// lib/main.dart – Lab F7: Ghi chú CRUD với sqflite & shared_preferences
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'data/cai_dat.dart';
import 'data/csdl.dart';
import 'models/ghi_chu.dart';

const String mssv = '231A290089';

Future<void> main() async {
  // Bắt buộc khi main() là async và gọi plugin trước runApp()
  WidgetsFlutterBinding.ensureInitialized();
  await CaiDat.instance.khoiTao();
  await CaiDat.instance.tangSoLanMo();
  runApp(const UngDungGhiChu());
}

class UngDungGhiChu extends StatefulWidget {
  const UngDungGhiChu({super.key});

  @override
  State<UngDungGhiChu> createState() => _UngDungGhiChuState();
}

class _UngDungGhiChuState extends State<UngDungGhiChu> {
  bool _toi = CaiDat.instance.cheDoToi;

  void _doiCheDo(bool v) {
    setState(() => _toi = v);
    CaiDat.instance.datCheDoToi(v);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'F7 Ghi chú $mssv',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1C5D99),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1C5D99),
        brightness: Brightness.dark,
      ),
      themeMode: _toi ? ThemeMode.dark : ThemeMode.light,
      home: ManDanhSach(toi: _toi, onDoiCheDo: _doiCheDo),
    );
  }
}

// ============================================================================
// MÀN HÌNH DANH SÁCH GHI CHÚ
// ============================================================================
class ManDanhSach extends StatefulWidget {
  final bool toi;
  final ValueChanged<bool> onDoiCheDo;

  const ManDanhSach({
    super.key,
    required this.toi,
    required this.onDoiCheDo,
  });

  @override
  State<ManDanhSach> createState() => _ManDanhSachState();
}

class _ManDanhSachState extends State<ManDanhSach> {
  final _db = Csdl.instance;
  final _timCtl = TextEditingController();
  String _tuKhoa = '';
  KieuSapXep _sapXep = CaiDat.instance.sapXep;

  // Giữ Future trong biến State thay vì tạo trong build() để tránh vòng lặp truy vấn
  late Future<List<GhiChu>> _tuongLai;

  @override
  void initState() {
    super.initState();
    _tuongLai = _truyVan();
  }

  Future<List<GhiChu>> _truyVan() => _db.danhSach(
        tuKhoa: _tuKhoa,
        theoTieuDe: _sapXep == KieuSapXep.tieuDe,
      );

  void _napLai() {
    setState(() {
      _tuongLai = _truyVan();
    });
  }

  @override
  void dispose() {
    _timCtl.dispose();
    super.dispose();
  }

  // --- CÁC THAO TÁC NGHIỆP VỤ ---
  Future<void> _moSoan({GhiChu? ghiChu}) async {
    final ketQua = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ManSoan(ghiChu: ghiChu)),
    );
    if (!mounted) return;
    if (ketQua == true) _napLai();
  }

  Future<void> _xoa(GhiChu gc) async {
    await _db.xoa(gc.id!);
    if (!mounted) return;
    _napLai();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã xóa "${gc.tieuDe}"'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () async {
              // Dựng đối tượng mới không mang id cũ để SQLite cấp id mới
              await _db.them(
                GhiChu(
                  tieuDe: gc.tieuDe,
                  noiDung: gc.noiDung,
                  ghim: gc.ghim,
                  capNhatLuc: gc.capNhatLuc,
                ),
              );
              if (mounted) _napLai();
            },
          ),
        ),
      );
  }

  Future<void> _doiGhim(GhiChu gc) async {
    await _db.doiGhim(gc.id!, !gc.ghim);
    if (mounted) _napLai();
  }

  Future<void> _hoiXoaHet() async {
    final dongY = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa toàn bộ?'),
        content: const Text('Thao tác này không hoàn tác được.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa hết'),
          ),
        ],
      ),
    );
    if (dongY != true) return;
    final n = await _db.xoaHet();
    if (!mounted) return;
    _napLai();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Đã xóa $n ghi chú')));
  }

  void _doiSapXep(KieuSapXep v) {
    CaiDat.instance.datSapXep(v);
    setState(() {
      _sapXep = v;
      _tuongLai = _truyVan();
    });
  }

  /// Bài nâng cao: Xuất toàn bộ ghi chú ra tệp .txt chuẩn UTF-8 bằng path_provider
  Future<void> _xuatTxt() async {
    final ds = await _db.danhSach();
    if (!mounted) return;
    if (ds.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Danh sách ghi chú đang trống')));
      return;
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/ghi_chu_$mssv.txt');
    final buf = StringBuffer()
      ..writeln('DANH SÁCH GHI CHÚ – ĐỖ LÊ TUẤN ĐẠT ($mssv)')
      ..writeln('====================================================');
    for (final gc in ds) {
      buf
        ..writeln('[${gc.ghim ? "ĐÃ GHIM" : "THƯỜNG"}] ${gc.tieuDe} (${gc.thoiGianNgan})')
        ..writeln('Nội dung: ${gc.noiDung.isEmpty ? "(trống)" : gc.noiDung}')
        ..writeln('----------------------------------------------------');
    }
    await file.writeAsString(buf.toString(), flush: true);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Đã xuất tệp UTF-8: ${file.path}')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ghi chú $mssv'),
            Text(
              'Đỗ Lê Tuấn Đạt • Mở lần ${CaiDat.instance.soLanMo}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.toi ? 'Chế độ sáng' : 'Chế độ tối',
            icon: Icon(widget.toi ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onDoiCheDo(!widget.toi),
          ),
          PopupMenuButton<KieuSapXep>(
            tooltip: 'Sắp xếp',
            icon: const Icon(Icons.sort),
            initialValue: _sapXep,
            onSelected: _doiSapXep,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: KieuSapXep.moiNhat,
                child: Text('Mới nhất trước'),
              ),
              PopupMenuItem(
                value: KieuSapXep.tieuDe,
                child: Text('Theo tiêu đề A → Z'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Xuất tệp .txt (UTF-8)',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _xuatTxt,
          ),
          IconButton(
            tooltip: 'Xóa hết',
            icon: const Icon(Icons.delete_sweep),
            onPressed: _hoiXoaHet,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SearchBar(
              controller: _timCtl,
              hintText: 'Tìm trong tiêu đề và nội dung...',
              leading: const Icon(Icons.search),
              trailing: [
                if (_tuKhoa.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _timCtl.clear();
                      _tuKhoa = '';
                      _napLai();
                    },
                  ),
              ],
              onChanged: (v) {
                _tuKhoa = v;
                _napLai();
              },
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<GhiChu>>(
        future: _tuongLai,
        builder: (context, snap) {
          // 1. Đang chờ
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2. Lỗi
          if (snap.hasError) {
            return _Trong(
              icon: Icons.error_outline,
              chu: 'Lỗi đọc cơ sở dữ liệu:\n${snap.error}',
            );
          }
          // 3. Rỗng
          final ds = snap.data ?? const <GhiChu>[];
          if (ds.isEmpty) {
            return _Trong(
              icon: _tuKhoa.isEmpty ? Icons.note_add : Icons.search_off,
              chu: _tuKhoa.isEmpty
                  ? 'Chưa có ghi chú nào.\nBấm nút + để tạo.'
                  : 'Không tìm thấy ghi chú nào khớp "$_tuKhoa".',
            );
          }
          // 4. Có dữ liệu
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: ds.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final gc = ds[i];
              return Dismissible(
                key: ValueKey(gc.id), // Key gắn với id dữ liệu thật, không dùng index i
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red.shade600,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _xoa(gc),
                child: ListTile(
                  leading: IconButton(
                    icon: Icon(
                      gc.ghim ? Icons.push_pin : Icons.push_pin_outlined,
                      color: gc.ghim
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onPressed: () => _doiGhim(gc),
                  ),
                  title: Text(
                    gc.tieuDe,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    gc.noiDung.isEmpty ? '(trống)' : gc.noiDung,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    gc.thoiGianNgan,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  onTap: () => _moSoan(ghiChu: gc),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _moSoan(),
        icon: const Icon(Icons.add),
        label: const Text('Ghi chú mới'),
      ),
    );
  }
}

class _Trong extends StatelessWidget {
  final IconData icon;
  final String chu;

  const _Trong({required this.icon, required this.chu});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            Text(chu, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// MÀN HÌNH SOẠN / SỬA GHI CHÚ
// ============================================================================
class ManSoan extends StatefulWidget {
  final GhiChu? ghiChu; // null = tạo mới

  const ManSoan({super.key, this.ghiChu});

  @override
  State<ManSoan> createState() => _ManSoanState();
}

class _ManSoanState extends State<ManSoan> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tieuDeCtl;
  late final TextEditingController _noiDungCtl;
  bool _dangLuu = false;

  bool get _laSua => widget.ghiChu != null;

  @override
  void initState() {
    super.initState();
    _tieuDeCtl = TextEditingController(text: widget.ghiChu?.tieuDe ?? '');
    _noiDungCtl = TextEditingController(text: widget.ghiChu?.noiDung ?? '');
  }

  @override
  void dispose() {
    _tieuDeCtl.dispose();
    _noiDungCtl.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _dangLuu = true);

    final bayGio = DateTime.now();
    final db = Csdl.instance;

    if (_laSua) {
      await db.capNhat(
        widget.ghiChu!.copyWith(
          tieuDe: _tieuDeCtl.text.trim(),
          noiDung: _noiDungCtl.text.trim(),
          capNhatLuc: bayGio,
        ),
      );
    } else {
      await db.them(
        GhiChu(
          tieuDe: _tieuDeCtl.text.trim(),
          noiDung: _noiDungCtl.text.trim(),
          capNhatLuc: bayGio,
        ),
      );
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_laSua ? 'Sửa ghi chú' : 'Ghi chú mới'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _dangLuu ? null : _luu,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tieuDeCtl,
              autofocus: !_laSua,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề *',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Chưa nhập tiêu đề';
                if (v.trim().length > 80) return 'Tiêu đề tối đa 80 ký tự';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noiDungCtl,
              minLines: 8,
              maxLines: 20,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nội dung',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _dangLuu ? null : _luu,
              icon: const Icon(Icons.save),
              label: Text(_laSua ? 'Cập nhật' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}
