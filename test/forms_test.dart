import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urbantutorsapp/theme/app_theme.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

class _Form extends StatefulWidget {
  const _Form(this.onSave);
  final VoidCallback onSave;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  int? _board;
  String? _mode;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'Test',
        formKey: _key,
        action: 'Save',
        onAction: () {
          if (_key.currentState!.validate()) widget.onSave();
        },
        children: [
          AppField('Name', _name),
          AppField.phone('Phone', _phone),
          AppSelect<int>('Board',
              value: _board,
              options: const {8: 'CBSE', 9: 'ICSE'},
              onChanged: (v) => setState(() => _board = v)),
          AppChoice('Mode',
              value: _mode,
              options: const ['Online', 'Offline'],
              onChanged: (v) => setState(() => _mode = v)),
        ],
      );
}

void main() {
  testWidgets('a form shows what is missing, then saves once it is complete',
      (tester) async {
    var saved = 0;
    await tester.pumpWidget(_app(_Form(() => saved++)));
    expect(find.text('This is required'), findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 0);
    expect(find.text('This is required'), findsOneWidget);
    expect(find.text('Enter a 10-digit number'), findsOneWidget);
    expect(find.text('Please choose a board'), findsOneWidget);
    expect(find.text('Please choose a mode'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Asha');
    // Letters and extra digits are not accepted.
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone'), '98a7654321099');
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICSE').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offline'));
    await tester.pumpAndSettle();
    expect(find.text('Please choose a board'), findsNothing);
    expect(find.text('Please choose a mode'), findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 1);
  });

  testWidgets('a menu survives a saved value it does not offer',
      (tester) async {
    await tester.pumpWidget(_app(Scaffold(
      body: AppSelect<String>('State',
          value: 'Atlantis',
          options: sameLabels(indianStates),
          onChanged: (_) {}),
    )));
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing several: search, select all, apply and close',
      (tester) async {
    List<int>? result;
    var closed = 0;
    await tester.pumpWidget(_app(Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            result = await showMultiSelect(context,
                title: 'Subjects',
                options: [
                  for (var i = 1; i <= 12; i++) OptionInt(i, 'Subject $i')
                ],
                initial: [
                  1
                ]);
            closed++;
          },
          child: const Text('Open'),
        ),
      ),
    )));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12');
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    await tester.tap(find.text('Subject 12'));
    await tester.pump();
    await tester.tap(find.text('Apply (2 selected)'));
    await tester.pumpAndSettle();
    expect(result, unorderedEquals([1, 12]));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(find.text('Apply (12 selected)'), findsOneWidget);
    // Closing without Apply changes nothing.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(closed, 2);
    expect(result, isNull);
  });
}
