import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volunteer_connect/providers/opportunity_provider.dart';
import 'package:volunteer_connect/providers/user_provider.dart';
import 'package:volunteer_connect/widgets/vc_empty_state.dart';
import 'package:volunteer_connect/widgets/vc_card.dart';

// ── Test 1: OpportunityProvider search + category filtering ──────────────────
void main() {
  group('OpportunityProvider filtering', () {
    late OpportunityProvider provider;

    setUp(() => provider = OpportunityProvider());

    test('returns all opportunities by default', () {
      expect(provider.opportunities.length, greaterThan(0));
    });

    test('search filters by title', () {
      provider.setSearch('beach');
      final results = provider.opportunities;
      expect(results.every((o) =>
          o.title.toLowerCase().contains('beach') ||
          o.organization.toLowerCase().contains('beach') ||
          o.category.toLowerCase().contains('beach')), isTrue);
    });

    test('search with no match returns empty list', () {
      provider.setSearch('xyznothing123');
      expect(provider.opportunities, isEmpty);
    });

    test('category filter shows only matching opportunities', () {
      provider.setCategory('Education');
      final results = provider.opportunities;
      expect(results.isNotEmpty, isTrue);
      expect(results.every((o) => o.category == 'Education'), isTrue);
    });

    test('setting category back to All restores full list', () {
      provider.setCategory('Education');
      final filtered = provider.opportunities.length;
      provider.setCategory('All');
      expect(provider.opportunities.length, greaterThan(filtered));
    });

    test('register increments registeredCount', () {
      final opp = provider.opportunities.first;
      final before = opp.registeredCount;
      provider.registerForOpportunity(opp.id);
      expect(opp.registeredCount, before + 1);
    });

    test('cannot register for a full opportunity', () {
      final full =
          provider.opportunities.firstWhere((o) => o.isFull);
      final before = full.registeredCount;
      provider.registerForOpportunity(full.id);
      expect(full.registeredCount, before); // unchanged
    });
  });

  // ── Test 2: UserProvider hours + registration ────────────────────────────
  group('UserProvider state', () {
    late UserProvider user;

    setUp(() => user = UserProvider());

    test('initial totalHours is sum of seed data', () {
      expect(user.totalHours, greaterThan(0));
    });

    test('logHours increases totalHours correctly', () {
      final before = user.totalHours;
      user.logHours(
        opportunityId: 'test-id',
        opportunityTitle: 'Test Event',
        date: DateTime(2026, 5, 1),
        hours: 3.0,
      );
      expect(user.totalHours, closeTo(before + 3.0, 0.001));
    });

    test('register + isRegistered returns true', () {
      user.register('opp-42');
      expect(user.isRegistered('opp-42'), isTrue);
    });

    test('unregister removes registration', () {
      user.register('opp-99');
      user.unregister('opp-99');
      expect(user.isRegistered('opp-99'), isFalse);
    });

    test('saveCauseCompassTags marks compassDone and stores tags', () {
      user.saveCauseCompassTags(['Education', 'Environment']);
      expect(user.compassDone, isTrue);
      expect(user.compassTags, containsAll(['Education', 'Environment']));
    });

    test('updateProfile changes name and email', () {
      user.updateProfile('Alex Test', 'alex@test.com');
      expect(user.name, 'Alex Test');
      expect(user.email, 'alex@test.com');
    });
  });

  // ── Test 3: VCEmptyState widget renders ──────────────────────────────────
  group('VCEmptyState widget', () {
    Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('shows icon, title, and subtitle', (tester) async {
      await tester.pumpWidget(wrap(
        VCEmptyState(
          icon: Icons.inbox,
          title: 'Nothing here',
          subtitle: 'Check back later.',
        ),
      ));
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Check back later.'), findsOneWidget);
      expect(find.byIcon(Icons.inbox), findsOneWidget);
    });

    testWidgets('shows action button when actionLabel provided', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(wrap(
        VCEmptyState(
          icon: Icons.search_off,
          title: 'No results',
          subtitle: 'Try again.',
          actionLabel: 'Clear',
          onAction: () => tapped = true,
        ),
      ));
      expect(find.text('Clear'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      expect(tapped, isTrue);
    });

    testWidgets('hides action button when actionLabel is null', (tester) async {
      await tester.pumpWidget(wrap(
        VCEmptyState(
          icon: Icons.inbox,
          title: 'Empty',
          subtitle: 'Nothing.',
        ),
      ));
      expect(find.byType(ElevatedButton), findsNothing);
    });
  });

  // ── Test 4: VCCard renders child and fires onTap ─────────────────────────
  group('VCCard widget', () {
    Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('renders child content', (tester) async {
      await tester.pumpWidget(wrap(
        const VCCard(child: Text('Hello card')),
      ));
      expect(find.text('Hello card'), findsOneWidget);
    });

    testWidgets('fires onTap when tapped', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(wrap(
        VCCard(
          onTap: () => tapped = true,
          child: const Text('Tap me'),
        ),
      ));
      await tester.tap(find.text('Tap me'));
      expect(tapped, isTrue);
    });

    testWidgets('no InkWell when onTap is null', (tester) async {
      await tester.pumpWidget(wrap(
        const VCCard(child: Text('No tap')),
      ));
      expect(find.byType(InkWell), findsNothing);
    });
  });
}
