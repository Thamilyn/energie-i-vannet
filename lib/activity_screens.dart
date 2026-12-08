import 'package:material_ui/material_ui.dart';

import 'learning_content.dart';
import 'learning_pages.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.onCompleted});
  final VoidCallback onCompleted;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int? _selected;
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final correct = _selected == 1;
    final options = [
      copy.t('The water heats the turbine.', 'Vannet varmer opp turbinen.'),
      copy.t(
        'Moving water pushes the turbine blades.',
        'Vann i bevegelse skyver på turbinbladene.',
      ),
      copy.t(
        'The turbine spins as the water stands still.',
        'Turbinen snurrer mens vannet står stille.',
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(Activity.quiz.title(copy))),
      body: SafeArea(
        child: CoursePage(
          children: [
            PageHeading(
              copy.t(
                'What makes the turbine spin?',
                'Hva får turbinen til å snurre?',
              ),
            ),
            const SizedBox(height: 16),
            Card.outlined(
              margin: EdgeInsets.zero,
              child: RadioGroup<int>(
                groupValue: _selected,
                onChanged: (value) => setState(() {
                  _selected = value;
                  _checked = false;
                }),
                child: Column(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      RadioListTile<int>(value: i, title: Text(options[i])),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_checked)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    correct
                        ? copy.t(
                            'Correct. Flowing water transfers energy to the blades and makes them turn.',
                            'Riktig. Vannstrømmen overfører energi til bladene og får dem til å rotere.',
                          )
                        : copy.t(
                            'Try again. Think about what happens when moving water hits a blade.',
                            'Prøv igjen. Tenk på hva som skjer når vann i bevegelse treffer et blad.',
                          ),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            FilledButton(
              onPressed: _selected == null || (_checked && !correct)
                  ? null
                  : () {
                      if (_checked) {
                        widget.onCompleted();
                        Navigator.of(context).pop();
                      } else {
                        setState(() => _checked = true);
                      }
                    },
              child: Text(
                _checked && correct
                    ? copy.t('Finish quiz', 'Fullfør quizen')
                    : copy.t('Check answer', 'Sjekk svaret'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, required this.onCompleted});
  final VoidCallback onCompleted;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _draft = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  String? _answer;

  @override
  void dispose() {
    _draft.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final answer = _draft.text.trim();
    if (answer.isEmpty) return;
    setState(() => _answer = answer);
    _draft.clear();
    _focus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _edit() {
    final answer = _answer!;
    _draft.value = TextEditingValue(
      text: answer,
      selection: TextSelection.collapsed(offset: answer.length),
    );
    setState(() => _answer = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final answer = _answer;
    return Scaffold(
      appBar: AppBar(title: Text(Activity.practice.title(copy))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(20),
                    children: [
                      PageHeading(
                        copy.t('Explain what you see', 'Forklar det du ser'),
                        description: copy.t(
                          'Use everyday words, as if you were talking to a 10-year-old at the exhibit.',
                          'Bruk enkle ord, som om du snakket med en tiåring i utstillingen.',
                        ),
                      ),
                      const SizedBox(height: 18),
                      _Turn(
                        author: copy.t('Visitor', 'Besøkende'),
                        message: copy.t(
                          'Why does the wheel spin when the water hits it?',
                          'Hvorfor snurrer hjulet når vannet treffer det?',
                        ),
                      ),
                      if (answer != null) ...[
                        const SizedBox(height: 12),
                        _Turn(
                          author: copy.t('You', 'Du'),
                          message: answer,
                          isLearner: true,
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: _Turn(
                            author: copy.t('Self-check', 'Sjekk svaret ditt'),
                            message: copy.t(
                              'Did you say what the water pushes? Did you use words a child would know? Invite the visitor to watch what happens when the water flows faster.',
                              'Sa du hva vannet skyver på? Brukte du ord et barn kjenner? Be den besøkende se hva som skjer når vannet renner raskere.',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: answer == null
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _draft,
                                focusNode: _focus,
                                minLines: 1,
                                maxLines: 3,
                                maxLength: 500,
                                buildCounter: (
                                  _, {
                                  required currentLength,
                                  required isFocused,
                                  required maxLength,
                                }) => null,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: copy.t(
                                    'Your explanation',
                                    'Din forklaring',
                                  ),
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ValueListenableBuilder(
                              valueListenable: _draft,
                              builder: (context, value, _) => IconButton.filled(
                                tooltip: copy.t('Send answer', 'Send svar'),
                                onPressed: value.text.trim().isEmpty
                                    ? null
                                    : _send,
                                icon: const Icon(Icons.send_outlined),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                              ),
                            ),
                          ],
                        )
                      : OverflowBar(
                          alignment: MainAxisAlignment.end,
                          spacing: 8,
                          overflowSpacing: 8,
                          children: [
                            TextButton(
                              onPressed: _edit,
                              child: Text(copy.t('Edit answer', 'Endre svar')),
                            ),
                            FilledButton(
                              onPressed: () {
                                widget.onCompleted();
                                Navigator.of(context).pop();
                              },
                              child: Text(
                                copy.t('Finish practice', 'Fullfør øvingen'),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      backgroundColor: colors.surface,
    );
  }
}

class _Turn extends StatelessWidget {
  const _Turn({
    required this.author,
    required this.message,
    this.isLearner = false,
  });
  final String author;
  final String message;
  final bool isLearner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Align(
      alignment: isLearner ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: .9,
        child: Card(
          margin: EdgeInsets.zero,
          color: isLearner
              ? colors.primaryContainer
              : colors.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  author,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isLearner
                        ? colors.onPrimaryContainer
                        : colors.primary,
                  ),
                ),
                Text(
                  message,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: isLearner
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
