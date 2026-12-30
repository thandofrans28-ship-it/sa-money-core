import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('PaymentAllocator', () {
    final sampleObligations = [
      Obligation(id: 'inv-1', balanceDue: Money.fromRand(1000), priority: 1),
      Obligation(id: 'inv-2', balanceDue: Money.fromRand(2000), priority: 3),
      Obligation(id: 'inv-3', balanceDue: Money.fromRand(1500), priority: 2),
    ];

    test('FIFO settles obligations in caller order and preserves overpayment remainder', () {
      final res = PaymentAllocator.allocate(
        payment: Money.fromRand(1600),
        obligations: sampleObligations,
        strategy: PaymentAllocationStrategy.fifo,
      );
      expect(res.items[0].applied, equals(Money.fromRand(1000)));
      expect(res.items[0].isSettled, isTrue);
      expect(res.items[1].applied, equals(Money.fromRand(600)));
      expect(res.items[1].balanceAfter, equals(Money.fromRand(1400)));
      expect(res.items[2].applied, equals(Money.zero));
      expect(res.totalApplied, equals(Money.fromRand(1600)));
      expect(res.unallocatedRemainder, equals(Money.zero));

      final over = PaymentAllocator.allocate(
        payment: Money.fromRand(5000),
        obligations: sampleObligations,
        strategy: PaymentAllocationStrategy.fifo,
      );
      expect(over.totalApplied, equals(Money.fromRand(4500)));
      expect(over.unallocatedRemainder, equals(Money.fromRand(500)));
      expect(over.items.every((i) => i.isSettled), isTrue);
    });

    test('highestPriorityFirst applies statutory waterfall order (fees -> interest -> principal)', () {
      final waterfall = [
        Obligation(id: 'principal', balanceDue: Money.fromRand(5000), priority: 1),
        Obligation(id: 'interest', balanceDue: Money.fromRand(420), priority: 2),
        Obligation(id: 'service_fee', balanceDue: Money.fromRand(69), priority: 3),
      ];
      final res = PaymentAllocator.allocate(
        payment: Money.fromRand(1000),
        obligations: waterfall,
        strategy: PaymentAllocationStrategy.highestPriorityFirst,
      );
      // Output order preserves original obligation indices
      expect(res.items[2].id, equals('service_fee'));
      expect(res.items[2].applied, equals(Money.fromRand(69)));
      expect(res.items[1].id, equals('interest'));
      expect(res.items[1].applied, equals(Money.fromRand(420)));
      expect(res.items[0].id, equals('principal'));
      expect(res.items[0].applied, equals(Money.fromRand(511)));
      expect(res.items[0].balanceAfter, equals(Money.fromRand(4489)));
      expect(res.unallocatedRemainder, equals(Money.zero));
    });

    test('proportional distributes pro-rata with exact penny conservation and zero overpayment', () {
      final res = PaymentAllocator.allocate(
        payment: Money.fromRand(1000),
        obligations: [
          Obligation(id: 'a', balanceDue: Money.fromRand(1000)),
          Obligation(id: 'b', balanceDue: Money.fromRand(1000)),
          Obligation(id: 'c', balanceDue: Money.fromRand(1000)),
        ],
        strategy: PaymentAllocationStrategy.proportional,
      );
      expect(res.totalApplied, equals(Money.fromRand(1000)));
      expect(res.unallocatedRemainder, equals(Money.zero));
      // Largest remainder distributes 100000 cents across 3 equal balances -> 33334, 33333, 33333
      expect(res.items[0].applied.cents, equals(33334));
      expect(res.items[1].applied.cents, equals(33333));
      expect(res.items[2].applied.cents, equals(33333));
    });

    test('property: conservation and non-overpayment hold across all strategies and amounts', () {
      final obligations = [
        Obligation(id: 'a', balanceDue: const Money(137), priority: 2),
        Obligation(id: 'b', balanceDue: const Money(509), priority: 5),
        Obligation(id: 'c', balanceDue: const Money(0), priority: 10),
        Obligation(id: 'd', balanceDue: const Money(283), priority: 2),
      ];
      for (final strat in PaymentAllocationStrategy.values) {
        for (var p = 0; p <= 1100; p += 17) {
          final res = PaymentAllocator.allocate(
            payment: Money(p),
            obligations: obligations,
            strategy: strat,
          );
          expect(
            res.totalApplied.cents + res.unallocatedRemainder.cents,
            equals(p),
          );
          for (final item in res.items) {
            expect(item.applied.cents, greaterThanOrEqualTo(0));
            expect(item.applied.cents, lessThanOrEqualTo(item.balanceBefore.cents));
            expect(
              item.balanceBefore.cents - item.applied.cents,
              equals(item.balanceAfter.cents),
            );
          }
        }
      }
    });

    test('handles empty obligations and rejects negative payments or balances', () {
      final empty = PaymentAllocator.allocate(
        payment: Money.fromRand(250),
        obligations: const [],
      );
      expect(empty.items, isEmpty);
      expect(empty.totalApplied, equals(Money.zero));
      expect(empty.unallocatedRemainder, equals(Money.fromRand(250)));

      expect(
        () => PaymentAllocator.allocate(
          payment: Money.fromRand(-1),
          obligations: sampleObligations,
        ),
        throwsArgumentError,
      );
      expect(
        () => PaymentAllocator.allocate(
          payment: Money.fromRand(10),
          obligations: [Obligation(id: 'bad', balanceDue: Money.fromRand(-5))],
        ),
        throwsArgumentError,
      );
    });
  });
}
