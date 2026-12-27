import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parkspot/main.dart';
import 'package:parkspot/providers/auth_provider.dart';
import 'package:parkspot/providers/parking_provider.dart';
import 'package:parkspot/repositories/auth_repository.dart';
import 'package:parkspot/repositories/parking_repository.dart';
import 'package:parkspot/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<(AuthProvider, ParkingProvider)> createProviders() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    final auth = AuthProvider(AuthRepository(storage));
    final parking = ParkingProvider(ParkingRepository(storage));
    await auth.initialize();
    await parking.initialize();
    return (auth, parking);
  }

  testWidgets('driver login exposes 4 tabs, availability demo banner, and logout',
      (WidgetTester tester) async {
    final (auth, parking) = await createProviders();

    await tester.pumpWidget(
      ParkSpotApp(authProvider: auth, parkingProvider: parking),
    );
    await tester.pumpAndSettle();

    expect(find.text('Username / Mobile Number'), findsOneWidget);
    expect(find.text('Enter Password'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Login'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'demo');
    await tester.enterText(find.byType(TextFormField).at(1), 'demo123');
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    // All four core sections exist.
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    // Map screen renders Coimbatore title and legend.
    expect(find.text('Coimbatore Parking Map'), findsOneWidget);

    // Switch to Availability tab and verify demo banner, logout, and search.
    await tester.tap(find.text('Availability'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Logout'), findsOneWidget);
    expect(find.textContaining('Signed in as Demo Driver'), findsOneWidget);
    expect(find.textContaining('Demo Data:'), findsOneWidget);

    // Bookings tab shows empty state and status filter chips.
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('No bookings yet'), findsOneWidget);
    expect(find.textContaining('Active (0)'), findsOneWidget);

    // Non-admin user sees Admin Access Required prompt on Admin tab.
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Admin Access Required'), findsOneWidget);
  });

  testWidgets('admin login unlocks live analytics and quick actions',
      (WidgetTester tester) async {
    final (auth, parking) = await createProviders();
    await auth.login(identifier: 'admin', password: 'admin123');

    await tester.pumpWidget(
      ParkSpotApp(authProvider: auth, parkingProvider: parking),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Occupancy Overview'), findsOneWidget);
    expect(find.text('Booking Summary'), findsOneWidget);
    expect(find.text('Update Charges'), findsOneWidget);
    expect(find.text('Backup / Export'), findsOneWidget);
  });
}
