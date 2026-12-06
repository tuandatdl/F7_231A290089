import 'package:f7_ghi_chu/data/cai_dat.dart';
import 'package:f7_ghi_chu/main.dart';
import 'package:f7_ghi_chu/models/ghi_chu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('GhiChu toMap/fromMap và thoiGianNgan hoạt động đúng', () {
    final luc = DateTime(2026, 12, 6, 14, 5);
    final gc = GhiChu(
      tieuDe: 'Kiểm thử',
      noiDung: 'Nội dung',
      ghim: true,
      capNhatLuc: luc,
    );

    final map = gc.toMap();
    expect(map.containsKey('id'), isFalse);
    expect(map['ghim'], 1);
    expect(map['cap_nhat_luc'], luc.millisecondsSinceEpoch);

    final khoiPhuc = GhiChu.fromMap({...map, 'id': 7});
    expect(khoiPhuc.id, 7);
    expect(khoiPhuc.tieuDe, 'Kiểm thử');
    expect(khoiPhuc.ghim, isTrue);
    expect(khoiPhuc.thoiGianNgan, '14:05 06/12');
  });

  testWidgets('ManSoan kiểm tra tiêu đề trống', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await CaiDat.instance.khoiTao();

    await tester.pumpWidget(const MaterialApp(home: ManSoan()));
    await tester.tap(find.byIcon(Icons.check));
    await tester.pump();

    expect(find.text('Chưa nhập tiêu đề'), findsOneWidget);
  });
}
