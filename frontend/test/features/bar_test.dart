import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';
import '../support/test_app.dart';

Map<String, Object?> _reservation({String status = 'PENDING'}) => {
  'id': 7,
  'store': storeJson(id: 2, name: 'le comptoir', central: false),
  'event': {'id': 3, 'title': 'Soirée jazz', 'starts_at': '2030-12-31T18:00:00Z'},
  'customer_name': 'hery rabe',
  'phone': '034 12 345 67',
  'party_size': 4,
  'reserved_for': '2030-12-31T18:00:00Z',
  'note': null,
  'status': status,
  'created_at': '2030-12-01T10:00:00Z',
  'updated_at': '2030-12-01T10:00:00Z',
};

void main() {
  setUpAll(initFrenchDates);

  testWidgets('réservations : en attente par défaut, confirmée en un geste', (tester) async {
    setScreenSize(tester, mobileSize);
    final api = FakeApi();
    stubAdminBasics(api);
    api.on('GET', '/reservations', (_) => page([_reservation()]));
    api.on('PATCH', '/reservations/7', (_) => _reservation(status: 'CONFIRMED'));
    await pumpApp(tester, api, loggedIn: meJson(admin: true));
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/reservations');
    await settle(tester);

    final query = api.calls('GET', '/reservations').first.queryParameters;
    expect(query['status'], 'PENDING');
    expect(query['date_from'], isNotNull);
    expect(find.text('Hery Rabe'), findsOneWidget);
    expect(find.text('Soirée jazz'), findsOneWidget);

    await tester.tap(find.byTooltip('Confirmer'));
    await settle(tester);
    expect(api.calls('PATCH', '/reservations/7').single.data, {'status': 'CONFIRMED'});
  });
}
