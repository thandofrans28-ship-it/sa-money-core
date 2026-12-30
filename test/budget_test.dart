import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('BudgetAllocator', () {
    test('fiftyThirtyTwenty conserves exact cents including indivisible prime incomes', () {
      for (final cents in [0, 1, 7, 100, 99999, 1234567, 4589313]) {
        final income = Money(cents);
        final split = BudgetAllocator.fiftyThirtyTwenty(income);
        expect(split.keys, equals(['needs', 'wants', 'savings']));
        final sum = split.values.fold<int>(0, (acc, m) => acc + m.cents);
        expect(sum, equals(cents));
      }
      final r10k = BudgetAllocator.fiftyThirtyTwenty(Money.fromRand(10000));
      expect(r10k['needs'], equals(Money.fromRand(5000)));
      expect(r10k['wants'], equals(Money.fromRand(3000)));
      expect(r10k['savings'], equals(Money.fromRand(2000)));
    });

    test('allocateByRatio supports fractional percentage weights and zero weights', () {
      final split = BudgetAllocator.allocateByRatio(
        income: Money.fromRand(1000),
        weights: const {'housing': 37.5, 'food': 25.0, 'utilities': 12.5, 'savings': 25.0, 'misc': 0},
      );
      expect(split['housing'], equals(Money.fromRand(375)));
      expect(split['food'], equals(Money.fromRand(250)));
      expect(split['utilities'], equals(Money.fromRand(125)));
      expect(split['savings'], equals(Money.fromRand(250)));
      expect(split['misc'], equals(Money.zero));
    });

    test('reconcile tracks under-budget, over-budget, and unbudgeted actual categories', () {
      final report = BudgetAllocator.reconcile(
        planned: {
          'rent': Money.fromRand(8000),
          'groceries': Money.fromRand(3000),
          'transport': Money.fromRand(1500),
        },
        actual: {
          'rent': Money.fromRand(8000),
          'groceries': Money.fromRand(3450),
          'emergency': Money.fromRand(600),
        },
      );

      expect(report.totalPlanned, equals(Money.fromRand(12500)));
      expect(report.totalActual, equals(Money.fromRand(12050)));
      expect(report.totalRemaining, equals(Money.fromRand(450)));
      expect(report.isWithinTotalBudget, isTrue);
      expect(report.overBudgetCategories, equals(['groceries', 'emergency']));

      final groceries = report.items.firstWhere((i) => i.category == 'groceries');
      expect(groceries.remaining, equals(Money.fromRand(-450)));
      expect(groceries.utilizationPercent, closeTo(115.0, 1e-9));

      final transport = report.items.firstWhere((i) => i.category == 'transport');
      expect(transport.actual, equals(Money.zero));
      expect(transport.remaining, equals(Money.fromRand(1500)));
      expect(transport.utilizationPercent, equals(0.0));

      final emergency = report.items.firstWhere((i) => i.category == 'emergency');
      expect(emergency.planned, equals(Money.zero));
      expect(emergency.isOverBudget, isTrue);
      expect(emergency.utilizationPercent, equals(double.infinity));
    });

    test('rejects invalid income, weights, or negative reconcile amounts', () {
      expect(
        () => BudgetAllocator.allocateByRatio(
          income: Money.fromRand(-1),
          weights: const {'a': 1},
        ),
        throwsArgumentError,
      );
      expect(
        () => BudgetAllocator.allocateByRatio(
          income: Money.fromRand(100),
          weights: const {},
        ),
        throwsArgumentError,
      );
      expect(
        () => BudgetAllocator.allocateByRatio(
          income: Money.fromRand(100),
          weights: const {'a': 0, 'b': 0},
        ),
        throwsArgumentError,
      );
      expect(
        () => BudgetAllocator.allocateByRatio(
          income: Money.fromRand(100),
          weights: const {'a': -5},
        ),
        throwsArgumentError,
      );
      expect(
        () => BudgetAllocator.reconcile(
          planned: {'a': Money.fromRand(-10)},
          actual: const {},
        ),
        throwsArgumentError,
      );
    });
  });
}
