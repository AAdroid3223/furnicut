import 'package:flutter_test/flutter_test.dart';
import 'package:furnicut/logic.dart';
import 'package:furnicut/model.dart';

void main() {
  test('meja 120x60x75', () {
    final k = buat('Meja', 120, 60, 75);
    expect(k.length, 9);
    expect(optimasi(k).gagal, isEmpty);
  });
  test('lemari 3 pintu: engsel 6, potongan di dalam lembar', () {
    final p = Proyek('L', 'Lemari', buat('Lemari', 100, 50, 200, n: 4, pintu: 3));
    final h = optimasi(p.komp);
    expect(h.gagal, isEmpty);
    expect(bom(p, h).firstWhere((i) => i.nama == 'Engsel').qty, 6);
    for (final r in h.lembar.expand((l) => l.isi)) {
      expect(r.x + r.w <= 121.5001 && r.y + r.h <= 243.5001, isTrue);
    }
  });
}
