import 'package:material_ui/material_ui.dart';

import 'learning_content.dart';
import 'learning_pages.dart';

const _purple = Color(0xff9464f8);

class ExplorationScreen extends StatefulWidget {
  const ExplorationScreen({
    super.key,
    required this.alreadyCompleted,
    required this.onCompleted,
  });
  final bool alreadyCompleted;
  final VoidCallback onCompleted;

  @override
  State<ExplorationScreen> createState() => _ExplorationScreenState();
}

class _ExplorationScreenState extends State<ExplorationScreen> {
  static const _zoneCount = 4;
  late final _visited = <int>{
    if (widget.alreadyCompleted)
      for (var i = 0; i < _zoneCount; i++) i,
  };

  void _visit(int zone, Copy copy) {
    if (_visited.add(zone)) {
      setState(() {});
      if (_visited.length == _zoneCount) widget.onCompleted();
    }
    _showInfo(context, copy.names[zone], copy.descriptions[zone]);
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final title = copy.t('The water’s journey', 'Vannets vei');
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    final count = copy.t(
      '${_visited.length} of $_zoneCount zones explored',
      '${_visited.length} av $_zoneCount soner utforsket',
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: CoursePage(
          children: [
            PageHeading(
              copy.t('Explore the installation', 'Utforsk installasjonen'),
              description: copy.t(
                'Select each zone to see how water moves through the exhibit.',
                'Velg hver sone for å se hvordan vannet beveger seg gjennom installasjonen.',
              ),
            ),
            const SizedBox(height: 16),
            Semantics(liveRegion: true, child: Text(count)),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: _visited.length / _zoneCount,
                minHeight: 7,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),
            if (largeText)
              for (var i = 0; i < _zoneCount; i++)
                ListTile(
                  leading: Icon(_visited.contains(i) ? Icons.check : Icons.add),
                  title: Text(copy.names[i]),
                  onTap: () => _visit(i, copy),
                )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _Photo(
                  copy: copy,
                  visited: _visited,
                  onTap: (zone) => _visit(zone, copy),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => _showInfo(
                context,
                copy.t('About the installation', 'Om installasjonen'),
                copy.t(
                  'Water is pumped up from the reservoir, flows through channels, turns the turbines and returns to the reservoir.',
                  'Vann pumpes opp fra reservoaret, renner gjennom kanaler, driver turbinene og går tilbake til reservoaret.',
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(
                copy.t('About the installation', 'Om installasjonen'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showInfo(BuildContext context, String title, String description) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(description),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(Copy(context).close),
        ),
      ],
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.copy,
    required this.onTap,
    required this.visited,
  });
  final Copy copy;
  final ValueChanged<int> onTap;
  final Set<int> visited;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = w * 740 / 863;
      final positions = [
        (0.34, 0.065),
        (0.06, 0.405),
        (0.67, 0.42),
        (0.40, 0.69),
      ];
      return SizedBox(
        height: h,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: -w * 480 / 863,
                width: w,
                height: w * 1823 / 863,
                child: Image.asset(
                  'assets/quiz_phone_example2.png',
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                ),
              ),
              for (var i = 0; i < positions.length; i++)
                Positioned(
                  left: w * positions[i].$1,
                  top: h * positions[i].$2,
                  width: w * (i == 2 ? .32 : .39),
                  height: (h * .14).clamp(48.0, double.infinity),
                  child: Semantics(
                    label: '${copy.names[i]}: ${copy.descriptions[i]}',
                    selected: visited.contains(i),
                    button: true,
                    child: ExcludeSemantics(
                      child: Material(
                        color: const Color(0xff09131c),
                        borderRadius: BorderRadius.circular(24),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onTap(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: _purple,
                                  child: Icon(
                                    visited.contains(i)
                                        ? Icons.check
                                        : Icons.add,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          copy.names[i],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          copy.descriptions[i],
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
