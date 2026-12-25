import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spothunt/main.dart';

void main() {
  testWidgets('SpotHunt initial page renders correctly', (
    WidgetTester tester,
  ) async {
    // Menjalankan aplikasi SpotHuntApp
    await tester.pumpWidget(const SpotHuntApp());

    // Memastikan teks judul dan tagline muncul di layar
    expect(find.text('SpotHunt Camera'), findsOneWidget);
    expect(find.text('Discover. Capture. Remember.'), findsOneWidget);

    // Memastikan ikon kamera muncul
    expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
  });
}
