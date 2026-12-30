// Model data dan generator parametrik. Satuan cm; x=panjang, y=tinggi, z=lebar.
class Komp {
  String nama;
  double x, y, z, dx, dy, dz;
  bool balok; // balok tidak ikut dipotong dari lembaran
  Komp(this.nama, this.x, this.y, this.z, this.dx, this.dy, this.dz, {this.balok = false});
  List<double> get urut => [dx, dy, dz]..sort();
  double get tebal => urut[0];
  double get lebarPotong => urut[1];
  double get panjangPotong => urut[2];
  Komp salin() => Komp.dari(toJson());
  Map<String, dynamic> toJson() =>
      {'n': nama, 'v': [x, y, z, dx, dy, dz], 'b': balok};
  factory Komp.dari(Map<String, dynamic> j) {
    final v = (j['v'] as List).map((e) => (e as num).toDouble()).toList();
    return Komp(j['n'], v[0], v[1], v[2], v[3], v[4], v[5], balok: j['b']);
  }
}

class Proyek {
  String nama, jenis;
  List<Komp> komp;
  Proyek(this.nama, this.jenis, this.komp);
  Map<String, dynamic> toJson() =>
      {'nama': nama, 'jenis': jenis, 'komp': komp.map((k) => k.toJson()).toList()};
  factory Proyek.dari(Map<String, dynamic> j) => Proyek(j['nama'], j['jenis'],
      (j['komp'] as List).map((e) => Komp.dari(e)).toList());
}

/// p, l, t = ukuran luar; tb = tebal papan; n = jumlah rak; pintu = jumlah pintu.
List<Komp> buat(String jenis, double p, double l, double t,
    {double tb = 1.8, int n = 3, int pintu = 2}) {
  final r = <Komp>[];
  void k(String nm, double x, double y, double z, double dx, double dy, double dz,
          [bool b = false]) =>
      r.add(Komp(nm, x, y, z, dx, dy, dz, balok: b));
  if (jenis == 'Meja') {
    const s = 5.0; // kaki balok 5x5 agar kokoh
    k('Top', 0, t - tb, 0, p, tb, l);
    for (final x in [0.0, p - s]) {
      for (final z in [0.0, l - s]) {
        k('Kaki', x, 0, z, s, t - tb, s, true);
      }
    }
    for (final z in [0.0, l - tb]) {
      k('Apron panjang', s, t - tb - 10, z, p - 2 * s, 10, tb);
    }
    for (final x in [0.0, p - tb]) {
      k('Apron lebar', x, t - tb - 10, s, tb, 10, l - 2 * s);
    }
  } else {
    final dalam = p - 2 * tb;
    k('Sisi kiri', 0, 0, 0, tb, t, l);
    k('Sisi kanan', p - tb, 0, 0, tb, t, l);
    k('Bawah', tb, 0, 0, dalam, tb, l);
    k('Atas', tb, t - tb, 0, dalam, tb, l);
    k('Belakang', 0, 0, l - tb / 2, p, t, tb / 2);
    for (var i = 1; i <= n; i++) {
      k('Rak $i', tb, i * (t - tb) / (n + 1), 0, dalam, tb, l - tb);
    }
    if (jenis == 'Lemari') {
      for (var i = 0; i < pintu; i++) {
        k('Pintu ${i + 1}', i * p / pintu, 0, -tb, p / pintu, t, tb);
      }
    }
  }
  return r;
}
