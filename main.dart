import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logic.dart';
import 'model.dart';

const biru = Color(0xFF1F4E5F), kayu = Color(0xFFD9B27C);

ThemeData tema(Brightness b) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: biru, brightness: b));

void main() => runApp(MaterialApp(
    title: 'FurniCut',
    theme: tema(Brightness.light),
    darkTheme: tema(Brightness.dark),
    home: const Beranda()));

class Beranda extends StatefulWidget {
  const Beranda({super.key});
  @override
  State<Beranda> createState() => _Beranda();
}

class _Beranda extends State<Beranda> {
  List<Proyek> daftar = [];
  bool siap = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((s) => setState(() {
          daftar = (jsonDecode(s.getString('proyek') ?? '[]') as List)
              .map((e) => Proyek.dari(e))
              .toList();
          siap = true;
        }));
  }

  Future<void> simpan() async {
    final s = await SharedPreferences.getInstance();
    await s.setString('proyek', jsonEncode(daftar.map((p) => p.toJson()).toList()));
  }

  Future<void> buka(Proyek p) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => Editor(p, simpan)));
    setState(() {});
  }

  Future<void> baru() async {
    var jenis = 'Meja';
    final c = [for (final v in ['120', '60', '75', '3', '2']) TextEditingController(text: v)];
    const label = ['Panjang (cm)', 'Lebar (cm)', 'Tinggi (cm)', 'Jumlah rak', 'Jumlah pintu'];
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, set) => AlertDialog(
                    title: const Text('Proyek baru'),
                    scrollable: true,
                    content: Column(children: [
                      SegmentedButton(
                          segments: [
                            for (final j in ['Meja', 'Lemari', 'Rak'])
                              ButtonSegment(value: j, label: Text(j))
                          ],
                          selected: {jenis},
                          onSelectionChanged: (v) => set(() => jenis = v.first)),
                      for (var i = 0; i < 5; i++)
                        TextField(
                            controller: c[i],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: label[i])),
                    ]),
                    actions: [
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Buat desain'))
                    ])));
    if (ok != true || !mounted) return;
    final v = [for (final e in c) double.tryParse(e.text.replaceAll(',', '.')) ?? -1];
    if (v[0] < 20 || v[1] < 20 || v[2] < 20 || v[3] < 0 || v[4] < 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Ukuran minimal 20 cm, rak 0 atau lebih, pintu 1 atau lebih')));
      return;
    }
    final p = Proyek('$jenis ${daftar.length + 1}', jenis,
        buat(jenis, v[0], v[1], v[2], n: v[3].toInt(), pintu: v[4].toInt()));
    daftar.add(p);
    await simpan();
    await buka(p);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('FurniCut')),
      floatingActionButton: siap
          ? FloatingActionButton.extended(
              onPressed: baru,
              icon: const Icon(Icons.add),
              label: const Text('Buat proyek baru'))
          : null,
      body: daftar.isEmpty
          ? const Center(child: Text('Belum ada proyek. Buat yang pertama.'))
          : ListView(children: [
              for (final p in daftar)
                ListTile(
                    title: Text(p.nama),
                    subtitle: Text('${p.komp.length} komponen'),
                    onTap: () => buka(p),
                    trailing: IconButton(
                        tooltip: 'Duplikasi proyek',
                        icon: const Icon(Icons.copy),
                        onPressed: () {
                          setState(() => daftar.add(Proyek('${p.nama} (salinan)',
                              p.jenis, [for (final k in p.komp) k.salin()])));
                          simpan();
                        }))
            ]));
}

class Editor extends StatefulWidget {
  final Proyek p;
  final Future<void> Function() simpan;
  const Editor(this.p, this.simpan, {super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  int view = 0; // 0 depan, 1 atas, 2 samping, 3 isometrik
  Komp? pilih;
  final riwayat = <String>[];
  double sisaX = 0, sisaY = 0;
  List<Komp> get k => widget.p.komp;

  void catat() {
    riwayat.add(jsonEncode(k.map((e) => e.toJson()).toList()));
    if (riwayat.length > 50) riwayat.removeAt(0);
  }

  void ubah(VoidCallback f) {
    catat();
    setState(f);
    widget.simpan();
  }

  void undo() {
    if (riwayat.isEmpty) return;
    setState(() {
      widget.p.komp = [for (final e in jsonDecode(riwayat.removeLast())) Komp.dari(e)];
      pilih = null;
    });
    widget.simpan();
  }

  Future<void> properti() async {
    final a = pilih!;
    final c = [
      for (final v in [a.dx, a.dy, a.dz, a.x, a.y, a.z])
        TextEditingController(text: v.toStringAsFixed(1))
    ];
    const label = ['Ukuran X', 'Ukuran Y (tinggi)', 'Ukuran Z', 'Posisi X', 'Posisi Y', 'Posisi Z'];
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(a.nama),
                scrollable: true,
                content: Column(children: [
                  for (var i = 0; i < 6; i++)
                    TextField(
                        controller: c[i],
                        decoration: InputDecoration(labelText: '${label[i]} (cm)'))
                ]),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Terapkan'))
                ]));
    final v = [for (final e in c) double.tryParse(e.text.replaceAll(',', '.'))];
    if (ok != true || v.contains(null) || v.take(3).any((e) => e! <= 0)) return;
    ubah(() {
      a.dx = v[0]!; a.dy = v[1]!; a.dz = v[2]!;
      a.x = v[3]!; a.y = v[4]!; a.z = v[5]!;
    });
  }

  Widget tombol(String t, IconData i, VoidCallback? f) =>
      IconButton(tooltip: t, icon: Icon(i), onPressed: f);

  @override
  Widget build(BuildContext context) {
    final a = pilih;
    return Scaffold(
      appBar: AppBar(title: Text(widget.p.nama), actions: [
        tombol('Undo', Icons.undo, undo),
        tombol('Hasil potong & biaya', Icons.receipt_long, () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => Laporan(widget.p)))),
      ]),
      body: Column(children: [
        SegmentedButton(
            segments: const [
              ButtonSegment(value: 0, label: Text('Depan')),
              ButtonSegment(value: 1, label: Text('Atas')),
              ButtonSegment(value: 2, label: Text('Samping')),
              ButtonSegment(value: 3, label: Text('3D')),
            ],
            selected: {view},
            onSelectionChanged: (v) => setState(() => view = v.first)),
        Expanded(
            child: LayoutBuilder(builder: (_, box) {
          final g = Gambar(k, view, a);
          final size = box.biggest;
          return GestureDetector(
              onTapDown: (d) => setState(() => pilih = g.kena(d.localPosition, size)),
              onPanStart: (_) {
                if (pilih != null && view < 3) catat();
                sisaX = sisaY = 0;
              },
              onPanUpdate: (d) {
                final s = pilih;
                if (s == null || view == 3) return;
                final skala = g.skala(size);
                sisaX += d.delta.dx / skala;
                sisaY += d.delta.dy / skala;
                // snap 0,5 cm
                final gx = (sisaX * 2).truncate() / 2, gy = (sisaY * 2).truncate() / 2;
                sisaX -= gx;
                sisaY -= gy;
                setState(() {
                  if (view == 0) { s.x += gx; s.y -= gy; }
                  if (view == 1) { s.x += gx; s.z += gy; }
                  if (view == 2) { s.z += gx; s.y -= gy; }
                });
              },
              onPanEnd: (_) => widget.simpan(),
              child: CustomPaint(size: size, painter: g));
        })),
        Text(a == null
            ? 'Ketuk komponen untuk memilih, geser untuk memindah'
            : '${a.nama}: ${a.panjangPotong.toStringAsFixed(1)} x ${a.lebarPotong.toStringAsFixed(1)} x ${a.tebal.toStringAsFixed(1)} cm'),
        SafeArea(
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          tombol('Tambah panel/rak', Icons.add_box,
              () => ubah(() => k.add(pilih = Komp('Panel', 0, 10, 0, 60, 1.8, 30)))),
          tombol('Duplikasi', Icons.copy,
              a == null ? null : () => ubah(() => k.add(pilih = a.salin()..y += 10))),
          tombol('Putar 90°', Icons.rotate_90_degrees_ccw, a == null ? null : () => ubah(() {
                final t = a.dx; a.dx = a.dz; a.dz = t;
              })),
          tombol('Ukuran & posisi', Icons.straighten, a == null ? null : properti),
          tombol('Hapus', Icons.delete, a == null ? null : () {
            ubah(() { k.remove(a); pilih = null; });
            if (a.nama == 'Kaki') {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Peringatan: meja bisa tidak stabil tanpa 4 kaki')));
            }
          }),
        ])),
      ]),
    );
  }
}

/// Proyeksi 2D dan isometrik.
class Gambar extends CustomPainter {
  final List<Komp> k;
  final int view;
  final Komp? pilih;
  Gambar(this.k, this.view, this.pilih);

  Offset titik(double x, double y, double z) => switch (view) {
        0 => Offset(x, -y),
        1 => Offset(x, z),
        2 => Offset(z, -y),
        _ => Offset((x - z) * .866, (x + z) * .5 - y),
      };

  List<Offset> sudut(Komp c) => [
        for (final x in [c.x, c.x + c.dx])
          for (final y in [c.y, c.y + c.dy])
            for (final z in [c.z, c.z + c.dz]) titik(x, y, z)
      ];

  // Bingkai dihitung dari 5 komponen pertama.
  Rect get batas {
    var r = Rect.fromPoints(titik(0, 0, 0), titik(100, 100, 60));
    for (final c in k.take(5)) {
      for (final o in sudut(c)) {
        r = r.expandToInclude(Rect.fromCircle(center: o, radius: 5));
      }
    }
    return r;
  }

  double skala(Size s) =>
      .85 * (s.width / batas.width < s.height / batas.height
          ? s.width / batas.width
          : s.height / batas.height);

  Offset layar(Offset o, Size s) =>
      (o - batas.center) * skala(s) + s.center(Offset.zero);

  Rect kotak(Komp c, Size s) {
    final p = sudut(c).map((o) => layar(o, s)).toList();
    var r = Rect.fromPoints(p.first, p.first);
    for (final o in p) {
      r = r.expandToInclude(Rect.fromPoints(o, o));
    }
    return r;
  }

  // Ambil komponen terkecil di bawah jari.
  Komp? kena(Offset o, Size s) {
    final h = k.where((c) => kotak(c, s).inflate(6).contains(o)).toList()
      ..sort((a, b) => (kotak(a, s).width * kotak(a, s).height)
          .compareTo(kotak(b, s).width * kotak(b, s).height));
    return h.isEmpty ? null : h.first;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final garis = Paint()..style = PaintingStyle.stroke;
    for (final c in k) {
      final warna = c == pilih ? Colors.orange : (c.balok ? biru : kayu);
      garis
        ..color = c == pilih ? Colors.orange : biru
        ..strokeWidth = c == pilih ? 3 : 1;
      if (view < 3) {
        canvas.drawRect(kotak(c, size), Paint()..color = warna.withOpacity(.35));
        canvas.drawRect(kotak(c, size), garis);
      } else {
        final p = sudut(c).map((o) => layar(o, size)).toList();
        // indeks sudut = 4*x + 2*y + z
        for (final f in [[2, 3, 7, 6], [1, 3, 7, 5], [4, 5, 7, 6]]) {
          final path = Path()..addPolygon([for (final i in f) p[i]], true);
          canvas.drawPath(path, Paint()..color = warna.withOpacity(.3));
          canvas.drawPath(path, garis);
        }
      }
    }
  }

  @override
  bool shouldRepaint(Gambar old) => true;
}

class Laporan extends StatelessWidget {
  final Proyek p;
  const Laporan(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final h = optimasi(p.komp);
    final item = bom(p, h);
    final total = item.fold(0.0, (a, i) => a + i.total);
    final baris = <String>[
      'DAFTAR POTONG (cm)',
      for (final k in p.komp)
        '${k.nama}: ${k.panjangPotong.toStringAsFixed(1)} x ${k.lebarPotong.toStringAsFixed(1)} x ${k.tebal.toStringAsFixed(1)}',
      'BIAYA (harga contoh)',
      for (final i in item)
        '${i.nama}: ${i.qty.toStringAsFixed(i.satuan == 'm' ? 1 : 0)} ${i.satuan} = Rp${i.total.round()}',
      'Total: Rp${total.round()}',
      if (h.gagal.isNotEmpty) 'TIDAK MUAT DI LEMBAR: ${h.gagal.join(', ')}',
    ];
    return Scaffold(
        appBar: AppBar(title: const Text('Hasil potong & biaya'), actions: [
          IconButton(
              tooltip: 'Bagikan PDF',
              icon: const Icon(Icons.share),
              onPressed: () async {
                final d = pw.Document()
                  ..addPage(pw.MultiPage(build: (_) => [
                        pw.Header(text: p.nama),
                        for (final b in baris) pw.Text(b),
                        for (var n = 0; n < h.lembar.length; n++) ...[
                          pw.Header(text: 'Lembar ${n + 1}: posisi (x, y)'),
                          for (final r in h.lembar[n].isi)
                            pw.Text('${r.nama}: (${r.x.toStringAsFixed(1)}, ${r.y.toStringAsFixed(1)}), ${r.w.toStringAsFixed(1)} x ${r.h.toStringAsFixed(1)}'),
                        ]
                      ]));
                await Printing.sharePdf(bytes: await d.save(), filename: 'furnicut.pdf');
              })
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final b in baris) Text(b),
          for (var n = 0; n < h.lembar.length; n++) ...[
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    'Lembar ${n + 1}, tebal ${(h.lembar[n].tebal * 10).round()} mm, sisa ${h.waste(h.lembar[n]).round()}%')),
            AspectRatio(
                aspectRatio: .5,
                child: CustomPaint(painter: Potong(h.lembar[n]))),
          ]
        ]));
  }
}

class Potong extends CustomPainter {
  final Lembar l;
  Potong(this.l);
  @override
  void paint(Canvas c, Size s) {
    final f = s.width / 122;
    c.drawRect(Offset.zero & s, Paint()..color = kayu);
    for (final r in l.isi) {
      final q = Rect.fromLTWH(r.x * f, r.y * f, r.w * f, r.h * f);
      c.drawRect(q, Paint()..color = Colors.white);
      c.drawRect(q, Paint()..color = biru..style = PaintingStyle.stroke);
      (TextPainter(
              text: TextSpan(text: r.nama, style: const TextStyle(color: biru, fontSize: 10)),
              textDirection: TextDirection.ltr)
            ..layout(maxWidth: q.width))
          .paint(c, q.topLeft + const Offset(2, 2));
    }
  }

  @override
  bool shouldRepaint(Potong old) => false;
}
