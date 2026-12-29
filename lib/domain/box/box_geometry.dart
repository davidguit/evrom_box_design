/// Geometría de caja con solapas invertidas (reverse tuck). Dart puro, en mm.
/// No compensa el grosor del cartón. Origen arriba a la izquierda, y hacia abajo.
library;

import 'dart:math' as math;

typedef Pt = ({double x, double y});

enum LineType { cut, fold }

enum PanelId {
  front('Frente'),
  right('Lateral der.'),
  back('Reverso'),
  left('Lateral izq.'),
  top('Tapa'),
  bottom('Base'),
  topTuck('Pestaña sup.'),
  bottomTuck('Pestaña inf.'),
  dustTopRight('Solapa'),
  dustTopLeft('Solapa'),
  dustBottomRight('Solapa'),
  dustBottomLeft('Solapa'),
  glue('Pegado');

  const PanelId(this.label);
  final String label;
}

class Panel {
  const Panel(this.id, this.points);
  final PanelId id;
  final List<Pt> points;

  double get minX => points.map((p) => p.x).reduce(math.min);
  double get maxX => points.map((p) => p.x).reduce(math.max);
  double get minY => points.map((p) => p.y).reduce(math.min);
  double get maxY => points.map((p) => p.y).reduce(math.max);
  double get width => maxX - minX;
  double get height => maxY - minY;
}

class Segment {
  const Segment(this.a, this.b, this.type);
  final Pt a, b;
  final LineType type;
}

class BoxSpec {
  BoxSpec({
    required this.width,
    required this.height,
    required this.depth,
    double? glue,
    double? tuck,
    double? dust,
  })  : glue = glue ?? math.min(15, depth),
        tuck = tuck ?? math.min(15, depth),
        dust = dust ?? math.min(depth * 0.6, width / 2);

  final double width, height, depth, glue, tuck, dust;

  /// Mensaje de error, o null si las medidas son válidas.
  String? validate() {
    if ([width, height, depth, glue, tuck, dust]
        .any((v) => !v.isFinite || v <= 0)) {
      return 'Todas las medidas deben ser mayores que 0.';
    }
    if (glue > depth) return 'El área de pegado no puede superar la profundidad.';
    if (tuck > depth) return 'La pestaña no puede superar la profundidad.';
    if (dust > width / 2) return 'La solapa no puede superar la mitad del ancho.';
    return null;
  }
}

class BoxNet {
  BoxNet._(this.panels, this.segments, this.width, this.height);
  final List<Panel> panels;
  final List<Segment> segments;
  final double width, height;

  Panel panel(PanelId id) => panels.firstWhere((p) => p.id == id);

  factory BoxNet.from(BoxSpec s) {
    final error = s.validate();
    if (error != null) throw ArgumentError(error);

    final x0 = s.glue;
    final x1 = x0 + s.width;
    final x2 = x1 + s.depth;
    final x3 = x2 + s.width;
    final x4 = x3 + s.depth;
    final y0 = s.depth + s.tuck;
    final y1 = y0 + s.height;

    Panel rect(PanelId id, double l, double t, double r, double b) => Panel(id,
        [(x: l, y: t), (x: r, y: t), (x: r, y: b), (x: l, y: b)]);

    // Aleta con base en y=base; h negativa sube, positiva baja.
    Panel flap(PanelId id, double l, double r, double base, double h) {
      final c = math.min(r - l, h.abs()) * 0.15;
      return Panel(id, [
        (x: l, y: base),
        (x: l + c, y: base + h),
        (x: r - c, y: base + h),
        (x: r, y: base),
      ]);
    }

    final g = math.min(s.glue, s.height * 0.1);
    final panels = [
      Panel(PanelId.glue, [
        (x: x0, y: y0),
        (x: 0.0, y: y0 + g),
        (x: 0.0, y: y1 - g),
        (x: x0, y: y1),
      ]),
      rect(PanelId.front, x0, y0, x1, y1),
      rect(PanelId.right, x1, y0, x2, y1),
      rect(PanelId.back, x2, y0, x3, y1),
      rect(PanelId.left, x3, y0, x4, y1),
      rect(PanelId.top, x0, y0 - s.depth, x1, y0),
      flap(PanelId.topTuck, x0, x1, y0 - s.depth, -s.tuck),
      rect(PanelId.bottom, x2, y1, x3, y1 + s.depth),
      flap(PanelId.bottomTuck, x2, x3, y1 + s.depth, s.tuck),
      flap(PanelId.dustTopRight, x1, x2, y0, -s.dust),
      flap(PanelId.dustTopLeft, x3, x4, y0, -s.dust),
      flap(PanelId.dustBottomRight, x1, x2, y1, s.dust),
      flap(PanelId.dustBottomLeft, x3, x4, y1, s.dust),
    ];

    // Una arista compartida por dos paneles es doblez; el resto es corte.
    String key(Pt p) => '${p.x.toStringAsFixed(4)},${p.y.toStringAsFixed(4)}';
    final edges = <String, (Pt, Pt, int)>{};
    for (final p in panels) {
      for (var i = 0; i < p.points.length; i++) {
        final a = p.points[i];
        final b = p.points[(i + 1) % p.points.length];
        final k = ([key(a), key(b)]..sort()).join('|');
        edges[k] = (a, b, (edges[k]?.$3 ?? 0) + 1);
      }
    }
    return BoxNet._(
      panels,
      [
        for (final e in edges.values)
          Segment(e.$1, e.$2, e.$3 > 1 ? LineType.fold : LineType.cut)
      ],
      x4,
      y1 + s.depth + s.tuck,
    );
  }
}
