import 'package:flutter/material.dart';
import '../../core/units.dart';
import '../../data/app_store.dart';
import '../../data/project.dart';
import '../../domain/box/box_geometry.dart';
import 'net_painter.dart';

class BuilderPage extends StatefulWidget {
  const BuilderPage({super.key, required this.store, required this.project});
  final AppStore store;
  final Project project;
  @override
  State<BuilderPage> createState() => _BuilderPageState();
}

class _BuilderPageState extends State<BuilderPage> {
  static const _labels = [
    'Ancho', 'Alto', 'Profundidad', 'Pegado', 'Pestaña', 'Solapa'
  ];
  late final List<TextEditingController> _fields;
  BoxNet? _net;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    final s = BoxSpec(
        width: p.width, height: p.height, depth: p.depth,
        glue: p.glue, tuck: p.tuck, dust: p.dust);
    _fields = [
      for (final v in [s.width, s.height, s.depth, s.glue, s.tuck, s.dust])
        TextEditingController(text: Unit.mm.format(v))
    ];
    _error = s.validate();
    if (_error == null) _net = BoxNet.from(s);
  }

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _apply() async {
    final v = [for (final c in _fields) parseMeasure(c.text)];
    if (v.contains(null)) {
      setState(() => _error = 'Todas las medidas deben ser mayores que 0.');
      return;
    }
    final s = BoxSpec(
        width: v[0]!, height: v[1]!, depth: v[2]!,
        glue: v[3], tuck: v[4], dust: v[5]);
    final error = s.validate();
    setState(() {
      _error = error;
      if (error == null) _net = BoxNet.from(s);
    });
    if (error == null) {
      await widget.store.update(widget.project.copyWith(
          width: s.width, height: s.height, depth: s.depth,
          glue: s.glue, tuck: s.tuck, dust: s.dust));
    }
  }

  @override
  Widget build(BuildContext context) {
    final net = _net;
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 12, runSpacing: 8, children: [
          for (var i = 0; i < _fields.length; i++)
            SizedBox(
              width: 140,
              child: TextField(
                controller: _fields[i],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: _labels[i], suffixText: 'mm'),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: _apply, child: const Text('Generar y guardar')),
        if (_error != null)
          Text(_error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (net != null) ...[
          const SizedBox(height: 12),
          Text('Plano: ${net.width.toStringAsFixed(1)} × '
              '${net.height.toStringAsFixed(1)} mm. Rojo: corte. Azul: doblez.'),
          const SizedBox(height: 8),
          Container(
            height: MediaQuery.sizeOf(context).height * 0.6,
            color: Colors.white,
            child: InteractiveViewer(
              maxScale: 8,
              child: CustomPaint(
                  size: Size.infinite, painter: NetPainter(net)),
            ),
          ),
          for (final id in PanelId.values.take(6))
            Text('${id.label}: ${net.panel(id).width.toStringAsFixed(1)} × '
                '${net.panel(id).height.toStringAsFixed(1)} mm'),
        ],
      ]),
    );
  }
}
