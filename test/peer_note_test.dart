import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komet/core/storage/peer_note_store.dart';
import 'package:komet/frontend/screens/chats/peer_note_sheet.dart';
import 'package:komet/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _account = 1;
const _peer = 20;

Future<List<String?>> _openSheet(WidgetTester tester, String note) async {
  final results = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                results.add(await showPeerNoteSheet(context, initialNote: note)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  test('a note is kept per account and an empty one is removed', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PeerNoteStore.instance;

    await store.setNote(_account, _peer, '  Synthetic note  ');
    expect(store.noteOf(_account, _peer), 'Synthetic note');
    expect(store.noteOf(_account + 1, _peer), isNull);

    await store.setNote(_account, _peer, '   ');
    expect(store.noteOf(_account, _peer), isNull);
    await store.flush();
  });

  testWidgets('saving returns the edited text', (tester) async {
    final results = await _openSheet(tester, '');
    expect(find.text('Delete note'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Synthetic note');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(results, ['Synthetic note']);
  });

  testWidgets('deleting returns an empty note', (tester) async {
    final results = await _openSheet(tester, 'Synthetic note');

    await tester.tap(find.text('Delete note'));
    await tester.pumpAndSettle();

    expect(results, ['']);
  });
}
