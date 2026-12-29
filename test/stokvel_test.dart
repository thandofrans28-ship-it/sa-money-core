import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('StokvelLedger', () {
    test('distributes year-end dividend pool with exact cent conservation', () {
      final members = [
        StokvelMember(id: 'thando', contributed: Money.fromRand(6000)),
        StokvelMember(id: 'lerato', contributed: Money.fromRand(4000)),
        StokvelMember(id: 'sipho', contributed: Money.fromRand(2000)),
      ];
      // Total contributions R12,000 + R1,000.01 interest = R13,000.01
      final pool = Money.fromRand(13000.01);
      final payouts = StokvelLedger.distributeDividends(
        members: members,
        totalPool: pool,
      );
      final totalPaid = payouts.values.fold<Money>(Money.zero, (a, b) => a + b);
      expect(totalPaid, equals(pool));
      expect(payouts['thando']! > payouts['lerato']!, isTrue);
      expect(payouts['lerato']! > payouts['sipho']!, isTrue);
    });

    test('rotationalSchedule generates full cycle with exact pot size', () {
      final sched = StokvelLedger.rotationalSchedule(
        memberOrder: ['A', 'B', 'C', 'D'],
        monthlyContribution: Money.fromRand(500),
      );
      expect(sched.length, equals(4));
      expect(sched.first.cycle, equals(1));
      expect(sched.first.recipientId, equals('A'));
      expect(sched.first.pot, equals(Money.fromRand(2000)));
      expect(sched.last.cycle, equals(4));
      expect(sched.last.recipientId, equals('D'));
    });

    test('latePenalty respects optional cap', () {
      final uncapped = StokvelLedger.latePenalty(
        missedAmount: Money.fromRand(500),
        penaltyPercent: 10.0,
      );
      expect(uncapped, equals(Money.fromRand(50)));

      final capped = StokvelLedger.latePenalty(
        missedAmount: Money.fromRand(5000),
        penaltyPercent: 10.0,
        maxCap: Money.fromRand(150),
      );
      expect(capped, equals(Money.fromRand(150)));
    });
  });
}
