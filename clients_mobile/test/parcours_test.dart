import 'dart:convert';

import 'package:clients_mobile/api.dart' as api;
import 'package:clients_mobile/ecrans/reserver.dart';
import 'package:clients_mobile/main.dart';
import 'package:clients_mobile/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

final _bar = {'id': 2, 'name': 'le comptoir', 'address': 'analakely', 'phone': '034 11 222 33'};

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  test('dates et textes écrits comme sur une affiche', () {
    expect(heure(DateTime(2030, 1, 1, 21)), '21 h');
    expect(heure(DateTime(2030, 1, 1, 21, 5)), '21 h 05');
    expect(jour(DateTime.now()), 'ce soir');
    expect(jour(DateTime.now().add(const Duration(days: 1))), 'demain');
    expect(jour(DateTime(2030, 12, 31)), 'mardi 31 décembre');
    expect(api.titre('le comptoir'), 'Le Comptoir');
    expect(telephoneValide.hasMatch('034 12 345 67'), isTrue);
    expect(telephoneValide.hasMatch('+261 34 12 345 67'), isTrue);
    expect(telephoneValide.hasMatch('appelez-moi'), isFalse);
  });

  testWidgets('accueil, fiche de la soirée, puis réservation pour cette soirée', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final debut = DateTime.now().add(const Duration(days: 3));
    final soiree = DateTime(debut.year, debut.month, debut.day, 21);
    Map<String, Object?>? envoye;
    api.client = MockClient((requete) async {
      final chemin = requete.url.path;
      Object? corps;
      if (chemin.endsWith('/info')) {
        corps = {
          'name': 'le comptoir',
          'logo_url': null,
          'phone': null,
          'email': null,
          'address': null,
          'city': 'antananarivo',
          'bars': [_bar],
        };
      } else if (chemin.endsWith('/events')) {
        corps = {
          'items': [
            {
              'id': 5,
              'bar': _bar,
              'title': 'Soirée jazz',
              'description': 'Quartet live',
              'starts_at': soiree.toUtc().toIso8601String(),
              'ends_at': null,
              'image_url': null,
            },
          ],
          'total': 1,
        };
      } else if (chemin.endsWith('/reservations')) {
        envoye = jsonDecode(requete.body) as Map<String, Object?>;
        return http.Response(
          jsonEncode({
            'id': 1,
            'bar': _bar,
            'event_id': 5,
            'customer_name': 'hery rabe',
            'party_size': 3,
            'reserved_for': envoye!['reserved_for'],
            'status': 'PENDING',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(jsonEncode(corps), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });

    await tester.pumpWidget(const AppliBar());
    await tester.pumpAndSettle();
    expect(find.text('Le Comptoir'), findsWidgets);
    expect(find.text('Soirée jazz'), findsOneWidget);

    await tester.tap(find.text('Soirée jazz'));
    await tester.pumpAndSettle();
    expect(find.text('Quartet live'), findsOneWidget);
    await tester.tap(find.text('Réserver pour cette soirée'));
    await tester.pumpAndSettle();

    // Bar, jour et heure repris de la soirée ; reste les convives et les coordonnées.
    expect(find.text('Pour : Soirée jazz'), findsOneWidget);
    final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
    await tester.scrollUntilVisible(find.byTooltip('Une personne de plus'), 200, scrollable: page);
    await tester.tap(find.byTooltip('Une personne de plus'));
    await tester.scrollUntilVisible(find.text('Envoyer la demande'), 200, scrollable: page);
    await tester.enterText(find.widgetWithText(TextFormField, 'Nom'), 'Hery Rabe');
    await tester.enterText(find.widgetWithText(TextFormField, 'Téléphone'), '034 12 345 67');
    await tester.ensureVisible(find.text('Envoyer la demande'));
    await tester.tap(find.text('Envoyer la demande'));
    await tester.pumpAndSettle();

    expect(envoye, containsPair('event_id', 5));
    expect(envoye, containsPair('bar_id', 2));
    expect(envoye, containsPair('party_size', 3));
    expect(DateTime.parse('${envoye!['reserved_for']}').toLocal(), soiree);
    expect(find.text('Demande envoyée'), findsOneWidget);
    expect(find.textContaining('034 12 345 67'), findsOneWidget);
  });
}
