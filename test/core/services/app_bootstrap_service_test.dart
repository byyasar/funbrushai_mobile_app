import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/services/app_bootstrap_service.dart';

void main() {
  group('AppBootstrapService', () {
    test('runs all steps in order and marks completed', () async {
      final order = <int>[];
      final service = AppBootstrapService.forTesting(
        steps: [
          () async => order.add(1),
          () async => order.add(2),
          () async => order.add(3),
        ],
      );

      expect(service.isCompleted, isFalse);
      await service.initialize();

      expect(order, equals([1, 2, 3]));
      expect(service.isCompleted, isTrue);
    });

    test('is idempotent when called concurrently or repeatedly', () async {
      var callCount = 0;
      final gate = Completer<void>();
      final service = AppBootstrapService.forTesting(
        steps: [
          () async {
            callCount++;
            await gate.future;
          },
        ],
      );

      final f1 = service.initialize();
      final f2 = service.initialize();
      gate.complete();
      await Future.wait([f1, f2]);
      await service.initialize();

      expect(callCount, equals(1));
      expect(service.isCompleted, isTrue);
    });

    test('continues executing remaining steps when one throws', () async {
      final ran = <String>[];
      final service = AppBootstrapService.forTesting(
        steps: [
          () async => ran.add('first'),
          () async => throw Exception('boom'),
          () async => ran.add('third'),
        ],
      );

      await service.initialize();

      expect(ran, equals(['first', 'third']));
      expect(service.isCompleted, isTrue);
    });

    test('completes gracefully when a step exceeds timeout', () async {
      final service = AppBootstrapService.forTesting(
        steps: [
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        ],
        timeout: const Duration(milliseconds: 50),
      );

      await service.initialize();

      expect(service.isCompleted, isTrue);
    });
  });
}
