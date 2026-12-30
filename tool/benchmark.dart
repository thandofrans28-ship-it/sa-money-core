import 'dart:convert';
import 'dart:io';

import 'package:sa_money_core/sa_money_core.dart';

class _BenchRow {
  const _BenchRow({
    required this.name,
    required this.iterations,
    required this.medianUs,
    required this.p95Us,
    required this.opsPerSec,
    required this.checksum,
  });

  final String name;
  final int iterations;
  final double medianUs;
  final double p95Us;
  final double opsPerSec;
  final String checksum;

  Map<String, Object> toJson() => {
        'benchmark': name,
        'repo': 'sa-money-core',
        'runtime': 'dart-${Platform.version.split(' ').first}',
        'iterations_per_sample': iterations,
        'median_us_per_op': double.parse(medianUs.toStringAsFixed(4)),
        'p95_us_per_op': double.parse(p95Us.toStringAsFixed(4)),
        'ops_per_sec': double.parse(opsPerSec.toStringAsFixed(1)),
        'checksum': checksum,
      };
}

_BenchRow _measure(
  String name,
  int iterations,
  Object Function() work, {
  int samples = 15,
}) {
  // Warmup for Dart JIT
  Object last = 0;
  for (var i = 0; i < (iterations ~/ 5).clamp(10, 500); i++) {
    last = work();
  }

  final usPerOp = <double>[];
  final sw = Stopwatch();
  for (var s = 0; s < samples; s++) {
    sw
      ..reset()
      ..start();
    for (var i = 0; i < iterations; i++) {
      last = work();
    }
    sw.stop();
    usPerOp.add(sw.elapsedMicroseconds / iterations);
  }
  usPerOp.sort();
  final median = usPerOp[usPerOp.length ~/ 2];
  final p95 = usPerOp[((usPerOp.length * 0.95).ceil() - 1).clamp(0, usPerOp.length - 1)];
  final ops = median > 0 ? 1e6 / median : 0.0;
  return _BenchRow(
    name: name,
    iterations: iterations,
    medianUs: median,
    p95Us: p95,
    opsPerSec: ops,
    checksum: last.toString(),
  );
}

void main(List<String> args) {
  final vatRate = const VatRate.standard();
  final invoiceLines = [
    (lineTotal: Money.fromRand(1250.50), treatment: TaxTreatment.standard),
    (lineTotal: Money.fromRand(399.99), treatment: TaxTreatment.standard),
    (lineTotal: Money.fromRand(185.00), treatment: TaxTreatment.zeroRated),
    (lineTotal: Money.fromRand(450.00), treatment: TaxTreatment.exempt),
  ];
  final weights12 = List<int>.filled(12, 1);
  final datedFlows = [
    DatedCashFlow(date: DateTime.utc(2026, 1, 15), amount: Money.fromRand(-85000)),
    DatedCashFlow(date: DateTime.utc(2026, 7, 15), amount: Money.fromRand(18500)),
    DatedCashFlow(date: DateTime.utc(2027, 1, 15), amount: Money.fromRand(19200)),
    DatedCashFlow(date: DateTime.utc(2028, 1, 15), amount: Money.fromRand(38000)),
    DatedCashFlow(date: DateTime.utc(2029, 1, 15), amount: Money.fromRand(39500)),
  ];
  final obligations = [
    Obligation(id: 'principal', balanceDue: Money.fromRand(5000), priority: 1),
    Obligation(id: 'interest', balanceDue: Money.fromRand(420), priority: 2),
    Obligation(id: 'service_fee', balanceDue: Money.fromRand(69), priority: 3),
    Obligation(id: 'insurance', balanceDue: Money.fromRand(145), priority: 4),
  ];

  final rows = <_BenchRow>[
    _measure('Money ZAR parse + format roundtrip', 5000, () {
      final m = Money.parse('R 12 345,67');
      return Zar.format(m);
    }),
    _measure('Largest-remainder 12-way allocate()', 5000, () {
      final parts = Money.fromRand(100000.00).allocate(weights12);
      return parts.first.cents;
    }),
    _measure('Mixed-treatment SARS 15% VAT breakdown', 3000, () {
      final v = VatBreakdown.compute(
        lines: invoiceLines,
        discountPercent: 5.0,
        rate: vatRate,
      );
      return v.total.cents;
    }),
    _measure('240-month (20-yr) exact-cent loan schedule', 200, () {
      final sched = LoanCalculator.amortisationSchedule(
        principal: Money.fromRand(1500000),
        annualRate: 0.1175,
        months: 240,
      );
      return sched.last.remainingBalance.cents;
    }),
    _measure('Irregular-date Actual/365 XIRR solver', 500, () {
      return CashFlowCalculator.xirr(datedFlows).toStringAsFixed(6);
    }),
    _measure('SARS 2025/2026 PIT + s6A medical credits', 5000, () {
      final r = SarsTaxYear20252026.calculateAnnualPit(
        taxableIncome: Money.fromRand(650000),
        ageYears: 45,
        medicalBeneficiaries: 3,
      );
      return r.netTaxPayable.cents;
    }),
    _measure('50/30/20 budget allocation + reconciliation', 3000, () {
      final planned = BudgetAllocator.fiftyThirtyTwenty(Money.fromRand(28500));
      final rep = BudgetAllocator.reconcile(planned: planned, actual: planned);
      return rep.totalPlanned.cents;
    }),
    _measure('4-tier statutory waterfall payment allocation', 3000, () {
      final res = PaymentAllocator.allocate(
        payment: Money.fromRand(1000),
        obligations: obligations,
        strategy: PaymentAllocationStrategy.highestPriorityFirst,
      );
      return res.totalApplied.cents;
    }),
  ];

  final payload = {
    'generated_at_utc': DateTime.now().toUtc().toIso8601String(),
    'dart_version': Platform.version,
    'os': Platform.operatingSystem,
    'benchmark_count': rows.length,
    'benchmarks': rows.map((r) => r.toJson()).toList(),
  };

  if (args.contains('--json')) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(payload));
  } else {
    stdout.writeln('sa_money_core Dart Benchmarks (${Platform.version.split(' ').first}, ${Platform.operatingSystem}):');
    for (final r in rows) {
      stdout.writeln(
        '  ${r.name.padRight(46)} | med=${r.medianUs.toStringAsFixed(3).padLeft(8)} us/op | '
        'p95=${r.p95Us.toStringAsFixed(3).padLeft(8)} us/op | ${r.opsPerSec.toStringAsFixed(0).padLeft(9)} ops/s',
      );
    }
  }
}
