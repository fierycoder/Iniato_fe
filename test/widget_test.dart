import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iniato_fe/config/theme.dart';
import 'package:iniato_fe/screens/login_screen.dart';
import 'package:iniato_fe/widgets/iniato_button.dart';
import 'package:iniato_fe/widgets/iniato_components.dart';

void main() {
  testWidgets('IniatoButton renders label and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: IniatoTheme.themeData,
        home: Scaffold(
          body: Center(
            child: IniatoButton(
              label: 'Send OTP',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Send OTP'), findsOneWidget);
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('IniatoSeatIndicator shows remaining seats text and icons',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: IniatoTheme.themeData,
        home: const Scaffold(
          body: IniatoSeatIndicator(availableSeats: 2, totalSeats: 4),
        ),
      ),
    );

    expect(find.text('2 seats left'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.person_outline_rounded), findsNWidgets(2));
  });

  testWidgets(
      'IniatoLocationInput renders pickup, destination and submit arrow',
      (tester) async {
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: IniatoTheme.themeData,
        home: Scaffold(
          body: IniatoLocationInput(
            pickupLabel: 'Current location',
            onPickupTap: () {},
            onDestinationTap: () {},
            onSubmitTap: () => submitted = true,
          ),
        ),
      ),
    );

    expect(find.text('Current location'), findsOneWidget);
    expect(find.text('Enter destination'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    expect(submitted, isTrue);
  });

  testWidgets('LoginScreen renders without overflow on small phone viewport',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: IniatoTheme.themeData,
        home: const LoginScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Iniato'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.text('+91'), findsOneWidget);
  });
}
