import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

/// ROUNDING POLICY, enforced by these tests:
///
/// VAT is computed ONCE on the standard-rated taxable total (that group's
/// line totals, less its share of the discount), never per line. This is the
/// simpler method SARS permits, and it is what Kwota already did. No
/// intermediate value is rounded before further arithmetic — all values are
/// integer cents throughout, so there is no float drift to round away.
///
/// The first group ports Kwota's four original golden cases verbatim (from
/// kwota/test/money_correctness_test.dart) so the existing safety net
/// transfers before the old implementation is deleted.
void main() {
  VatBreakdown compute(
    List<VatLine> lines, {
    double discountPercent = 0,
    VatRate rate = const VatRate.standard(),
  }) =>
      VatBreakdown.compute(
          lines: lines, discountPercent: discountPercent, rate: rate);

  group('ported from Kwota money_correctness_test', () {
    test('fractional quantity + discount + VAT', () {
      // 2.5 x R120.50 = R301.25, plus 3 x R45 = R135. Subtotal R436.25.
      // Less 10% = R392.625 -> 39263 cents (half-up at the half-cent).
      // VAT 15% of 39263 = 5889.45 -> 5889 cents.
      final b = compute(
        [
          (lineTotal: Money.fromRand(120.50) * 2.5, treatment: TaxTreatment.standard),
          (lineTotal: Money.fromRand(45) * 3, treatment: TaxTreatment.standard),
        ],
        discountPercent: 10,
      );
      expect(b.subtotal.cents, 43625);
      expect(b.discount.cents, 4363); // 10% of 43625 = 4362.5 -> half-up
      expect(b.taxableByTreatment[TaxTreatment.standard]!.cents, 39262);
      expect(b.vat.cents, 5889);
      expect(b.total.cents, 45151);
    });

    test('no VAT when nothing is standard-rated', () {
      final b = compute([
        (lineTotal: Money.fromRand(1000), treatment: TaxTreatment.zeroRated),
      ]);
      expect(b.vat, Money.zero);
      expect(b.total.cents, 100000);
    });

    test('VAT comes off the total, not summed per line', () {
      // Three lines that sum to exactly R100. Per-line VAT rounded
      // separately would give 500+500+500=1500 or 499+499+501; on the total
      // it is exactly 1500. This pins the method, not just the number.
      final b = compute([
        (lineTotal: Money.fromRand(33.33), treatment: TaxTreatment.standard),
        (lineTotal: Money.fromRand(33.33), treatment: TaxTreatment.standard),
        (lineTotal: Money.fromRand(33.34), treatment: TaxTreatment.standard),
      ]);
      expect(b.subtotal.cents, 10000);
      expect(b.vat.cents, 1500);
      expect(b.total.cents, 11500);
    });

    test('zero-rated document total equals its subtotal', () {
      final b = compute([
        (lineTotal: Money.fromRand(88.88) * 4.5, treatment: TaxTreatment.zeroRated),
      ]);
      expect(b.subtotal.cents, 39996);
      expect(b.total.cents, 39996);
    });
  });

  group('mixed-rate invoice', () {
    // THE CASE KWOTA COULD NOT EXPRESS. models.dart:203 had a single
    // document-wide `vatApplies` bool, so one zero-rated line beside a
    // standard-rated line was unrepresentable. Legally common: an export
    // line or certain foodstuffs alongside normal supplies.
    test('VAT applies only to the standard-rated portion', () {
      final b = compute([
        (lineTotal: Money.fromRand(1000), treatment: TaxTreatment.standard),
        (lineTotal: Money.fromRand(500), treatment: TaxTreatment.zeroRated),
      ]);
      expect(b.subtotal.cents, 150000);
      expect(b.taxableByTreatment[TaxTreatment.standard]!.cents, 100000);
      expect(b.taxableByTreatment[TaxTreatment.zeroRated]!.cents, 50000);
      expect(b.vat.cents, 15000); // 15% of 1000, not of 1500
      expect(b.total.cents, 165000);
    });

    test('exempt lines are in the subtotal but never in the VAT base', () {
      final b = compute([
        (lineTotal: Money.fromRand(1000), treatment: TaxTreatment.standard),
        (lineTotal: Money.fromRand(200), treatment: TaxTreatment.exempt),
      ]);
      expect(b.subtotal.cents, 120000);
      expect(b.vat.cents, 15000);
      expect(b.total.cents, 135000);
    });

    test('discount is apportioned across treatments, not taken off VAT base only', () {
      // R1000 standard + R1000 zero-rated, 10% discount. The discount must
      // reduce each group proportionally, else VAT is overstated.
      final b = compute(
        [
          (lineTotal: Money.fromRand(1000), treatment: TaxTreatment.standard),
          (lineTotal: Money.fromRand(1000), treatment: TaxTreatment.zeroRated),
        ],
        discountPercent: 10,
      );
      expect(b.subtotal.cents, 200000);
      expect(b.discount.cents, 20000);
      expect(b.taxableByTreatment[TaxTreatment.standard]!.cents, 90000);
      expect(b.vat.cents, 13500); // 15% of 900, not of 1800
      expect(b.total.cents, 193500);
    });
  });

  group('edge cases', () {
    test('empty line list', () {
      final b = compute([]);
      expect(b.subtotal, Money.zero);
      expect(b.vat, Money.zero);
      expect(b.total, Money.zero);
    });

    test('100% discount', () {
      final b = compute(
        [(lineTotal: Money.fromRand(1000), treatment: TaxTreatment.standard)],
        discountPercent: 100,
      );
      expect(b.discount.cents, 100000);
      expect(b.vat, Money.zero);
      expect(b.total, Money.zero);
    });

    test('custom historic rate', () {
      // Pre-2018 invoices were 14%. A historic document keeps its own rate.
      final b = compute(
        [(lineTotal: Money.fromRand(1000), treatment: TaxTreatment.standard)],
        rate: const VatRate.custom(14),
      );
      expect(b.vat.cents, 14000);
    });

    test('standard rate is 15 percent', () {
      expect(const VatRate.standard().percent, 15.0);
    });

    test('rejects a nonsensical discount', () {
      expect(
        () => compute(
            [(lineTotal: Money.fromRand(100), treatment: TaxTreatment.standard)],
            discountPercent: 101),
        throwsArgumentError,
      );
      expect(
        () => compute(
            [(lineTotal: Money.fromRand(100), treatment: TaxTreatment.standard)],
            discountPercent: -1),
        throwsArgumentError,
      );
    });

    test('rejects a negative rate', () {
      expect(() => const VatRate.custom(-1).percent, throwsArgumentError);
    });
  });
}
