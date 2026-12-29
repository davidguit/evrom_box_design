import 'package:flutter/material.dart';
import '../core/units.dart';
import '../data/app_store.dart';
import '../data/project.dart';
import 'dialogs.dart';
import 'builder/builder_page.dart';


/// Medidas orientativas (4.5 x 6.25 x 3.5 pulg). Verifica con tu figura.
final _builtIn = Project(
  id: 'builtin',
  name: 'Figura tipo Funko (orientativa)',
  width: 114.3,
  height: 158.75,
  depth: 88.9,
  updatedAt: DateTime(2026),
  isTemplate: true,
);

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});
  final AppStore store;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  AppStore get store => widget.store;

  static const _tabs = [
    (Icons.home_outlined, 'Inicio'),
    (Icons.folder_outlined, 'Proyectos'),
    (Icons.dashboard_outlined, 'Plantillas'),
    (Icons.settings_outlined, 'Ajustes'),
  ];

  Future<void> _create([Project? base]) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => ProjectDialog(store: store, base: base));
    if (ok == true && mounted) setState(() => _tab = 1);
  }

  Widget _tile(Project p, {bool builtIn = false}) {
    final u = store.unit;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text(p.name),
        subtitle: Text(
            '${u.format(p.width)} × ${u.format(p.height)} × ${u.format(p.depth)} ${u.name}'),
        onTap: p.isTemplate
    ? () => _create(p)
    : () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BuilderPage(store: store, project: p),
          ),
        );
      },
        trailing: builtIn
            ? null
            : PopupMenuButton<String>(
                onSelected: (a) async {
                  if (a == 'ren') {
                    final n = await askName(context, p.name);
                    if (n != null && n.isNotEmpty) await store.rename(p, n);
                  } else if (a == 'dup') {
                    await store.duplicate(p);
                  } else if (a == 'tpl') {
                    await store.saveAsTemplate(p);
                  } else {
                    await store.remove(p);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'ren', child: Text('Renombrar')),
                  if (!p.isTemplate) ...const [
                    PopupMenuItem(value: 'dup', child: Text('Duplicar')),
                    PopupMenuItem(value: 'tpl', child: Text('Crear plantilla')),
                  ],
                  const PopupMenuItem(value: 'del', child: Text('Eliminar')),
                ],
              ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final title = Theme.of(context).textTheme.titleLarge;
    final list = store.projects;
    switch (_tab) {
      case 0:
        return [
          Text('EVROM BOX DESIGN',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo proyecto')),
          const SizedBox(height: 24),
          Text('Recientes', style: title),
          if (list.isEmpty) const Text('Aún no hay proyectos.'),
          for (final p in list.take(3)) _tile(p),
          const SizedBox(height: 24),
          const Text('El plano, el editor 2D y la vista 3D llegan en las Fases 2 a 4.'),
        ];
      case 1:
        return [
          Text('Proyectos guardados', style: title),
          if (list.isEmpty) const Text('Aún no hay proyectos.'),
          for (final p in list) _tile(p),
        ];
      case 2:
        return [
          Text('Plantillas', style: title),
          const Text('Toca una para crear un proyecto.'),
          _tile(_builtIn, builtIn: true),
          for (final p in store.templates) _tile(p),
        ];
      default:
        return [
          Text('Unidad de medida', style: title),
          const SizedBox(height: 12),
          SegmentedButton<Unit>(
            segments: [
              for (final u in Unit.values)
                ButtonSegment(value: u, label: Text(u.name))
            ],
            selected: {store.unit},
            onSelectionChanged: (s) => store.setUnit(s.first),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    void go(int i) => setState(() => _tab = i);
    final body = ListenableBuilder(
      listenable: store,
      builder: (context, _) =>
          ListView(padding: const EdgeInsets.all(16), children: _content(context)),
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(children: [
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: go,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(
                          icon: Icon(t.$1), label: Text(t.$2))
                  ],
                ),
                Expanded(child: body),
              ])
            : body,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: go,
              destinations: [
                for (final t in _tabs)
                  NavigationDestination(icon: Icon(t.$1), label: t.$2)
              ],
            ),
    );
  }
}
