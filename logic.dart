// Optimasi potong (MaxRects, rotasi 90°), hardware, dan biaya.
import 'dart:math';
import 'model.dart';

class R {
  final double x, y, w, h;
  final String nama;
  R(this.x, this.y, this.w, this.h, [this.nama = '']);
}

class Lembar {
  final double tebal;
  final List<R> isi = [], bebas;
  Lembar(this.tebal, double w, double h) : bebas = [R(0, 0, w, h)];
}

class Hasil {
  final List<Lembar> lembar = [];
  final List<String> gagal = [];
  double waste(Lembar s) =>
      100 * (1 - s.isi.fold(0.0, (a, r) => a + r.w * r.h) / (122 * 244));
}

Hasil optimasi(List<Komp> komp, {double kerf = .3, double margin = .5}) {
  final hasil = Hasil();
  final w = 122 - 2 * margin + kerf, h = 244 - 2 * margin + kerf;
  final list = komp.where((k) => !k.balok).toList()
    ..sort((a, b) => (b.panjangPotong * b.lebarPotong)
        .compareTo(a.panjangPotong * a.lebarPotong));
  for (final k in list) {
    final a = k.lebarPotong + kerf, b = k.panjangPotong + kerf;
    if (!((a <= w && b <= h) || (b <= w && a <= h))) {
      hasil.gagal.add(k.nama);
      continue;
    }
    Lembar? s;
    R? pos;
    var skor = double.infinity;
    void cari(Lembar l) {
      for (final f in l.bebas) {
        for (final u in [(a, b), (b, a)]) {
          if (u.$1 <= f.w + 1e-6 && u.$2 <= f.h + 1e-6) {
            final n = min(f.w - u.$1, f.h - u.$2);
            if (n < skor) {
              skor = n;
              s = l;
              pos = R(f.x, f.y, u.$1, u.$2, k.nama);
            }
          }
        }
      }
    }

    for (final l in hasil.lembar.where((l) => (l.tebal - k.tebal).abs() < .01)) {
      cari(l);
    }
    if (s == null) {
      final baru = Lembar(k.tebal, w, h);
      hasil.lembar.add(baru);
      cari(baru);
    }
    _tempatkan(s!, pos!);
    final p = pos!;
    s!.isi.add(R(p.x + margin, p.y + margin, p.w - kerf, p.h - kerf, p.nama));
  }
  return hasil;
}

void _tempatkan(Lembar l, R p) {
  final baru = <R>[];
  for (final f in l.bebas) {
    if (p.x >= f.x + f.w || p.x + p.w <= f.x || p.y >= f.y + f.h || p.y + p.h <= f.y) {
      baru.add(f);
      continue;
    }
    if (p.x > f.x) baru.add(R(f.x, f.y, p.x - f.x, f.h));
    if (p.x + p.w < f.x + f.w) {
      baru.add(R(p.x + p.w, f.y, f.x + f.w - p.x - p.w, f.h));
    }
    if (p.y > f.y) baru.add(R(f.x, f.y, f.w, p.y - f.y));
    if (p.y + p.h < f.y + f.h) {
      baru.add(R(f.x, p.y + p.h, f.w, f.y + f.h - p.y - p.h));
    }
  }
  bool di(R a, R b) =>
      a.x >= b.x && a.y >= b.y && a.x + a.w <= b.x + b.w && a.y + a.h <= b.y + b.h;
  l.bebas.clear();
  for (var i = 0; i < baru.length; i++) {
    var buang = false;
    for (var j = 0; j < baru.length; j++) {
      if (i != j && di(baru[i], baru[j]) && (!di(baru[j], baru[i]) || j < i)) {
        buang = true;
      }
    }
    if (!buang) l.bebas.add(baru[i]);
  }
}

class Item {
  final String nama, satuan;
  final double qty, harga;
  Item(this.nama, this.qty, this.satuan, this.harga);
  double get total => qty * harga;
}

/// Harga contoh (Rp); sesuaikan dengan toko setempat.
List<Item> bom(Proyek p, Hasil h) {
  int jml(String a) => p.komp.where((k) => k.nama.startsWith(a)).length;
  final tebal = <double, int>{};
  for (final l in h.lembar) {
    tebal[l.tebal] = (tebal[l.tebal] ?? 0) + 1;
  }
  final pintu = jml('Pintu');
  // Perkiraan: 2 sambungan per komponen selain top/pintu, 2 sekrup per sambungan.
  final sekrup = 4 * (p.komp.length - pintu - jml('Top'));
  final balok = p.komp.where((k) => k.balok).fold(0.0, (a, k) => a + k.panjangPotong);
  final tepi = p.komp
      .where((k) => !k.balok && k.nama != 'Belakang')
      .fold(0.0, (a, k) => a + k.panjangPotong / 100);
  return [
    for (final e in tebal.entries)
      Item('Multiplek ${(e.key * 10).round()} mm', e.value.toDouble(), 'lembar',
          e.key < 1.2 ? 130000 : 230000),
    if (balok > 0) Item('Balok 5x5 cm', balok / 100, 'm', 20000),
    Item('Sekrup 4x30 mm', sekrup.toDouble(), 'pcs', 300),
    if (pintu > 0) Item('Engsel', 2.0 * pintu, 'pcs', 8000),
    if (pintu > 0) Item('Handle', pintu.toDouble(), 'pcs', 12000),
    Item('Lem kayu', 1, 'botol', 25000),
    Item('Edge banding', tepi.ceilToDouble(), 'm', 3000),
  ];
}
