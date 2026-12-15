import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taskflow/l10n/app_strings.dart';
import 'package:taskflow/presentation/advice_screen.dart';
import 'package:taskflow/services/advice_service.dart';

void main() {
  test('REST request decodes quotes and uses the expected endpoint', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'dummyjson.com');
      expect(request.url.path, '/quotes');
      expect(request.url.queryParameters['limit'], '12');
      return http.Response(
        '{"quotes":[{"quote":"Un pas à la fois","author":"Auteur"}]}',
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final advice = await AdviceService(client: client).fetchAdvice();
    expect(advice.single.quote, 'Un pas à la fois');
    expect(advice.single.author, 'Auteur');
  });

  for (final response in [
    http.Response('Unavailable', 503),
    http.Response('invalid json', 200),
    http.Response('{"quotes":{}}', 200),
    http.Response('{"quotes":[{"quote":4,"author":"A"}]}', 200),
    http.Response('{"quotes":[{"quote":"","author":"A"}]}', 200),
  ]) {
    test(
      'REST rejects bad response ${response.statusCode}: ${response.body}',
      () async {
        final client = MockClient((_) async => response);
        addTearDown(client.close);
        await expectLater(
          AdviceService(client: client).fetchAdvice(),
          throwsFormatException,
        );
      },
    );
  }

  testWidgets(
    'loading, empty data, retry after error, and refresh render correctly',
    (tester) async {
      var pending = Completer<List<Advice>>();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppStringsDelegate()],
          home: AdviceScreen(
            loadAdvice: () {
              calls++;
              return pending.future;
            },
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(calls, 1);
      pending.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('No ideas are available right now.'), findsOneWidget);

      pending = Completer<List<Advice>>();
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      pending.completeError(const FormatException('Service unavailable'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);

      pending = Completer<List<Advice>>();
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      pending.complete([const Advice(quote: 'Start small', author: 'A')]);
      await tester.pumpAndSettle();
      expect(find.text('“Start small”'), findsOneWidget);

      pending = Completer<List<Advice>>();
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      expect(find.text('“Start small”'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      pending.complete([]);
      await tester.pumpAndSettle();
      expect(calls, 4);
    },
  );
}
