import 'money.dart';

/// How VAT treats one line of a document.
///
/// Kwota previously carried a single document-wide `vatApplies` bool
/// (`models.dart:203`), which made a legally ordinary mixed invoice — an
/// export line beside a standard-rated one — impossible to represent.
enum TaxTreatment {
  /// 15% standard rate.
  standard,

  /// Taxable at 0%: exports, certain foodstuffs, fuel. In the subtotal, in the
  /// VAT base at 0%.
  zeroRated,

  /// Outside VAT entirely: certain financial, residential-rental and
  /// educational supplies. In the subtotal, never in the VAT base.
  exempt,
}

/// The VAT rate on a document.
///
/// Snapshotted per document rather than read from a global, so a historic
/// invoice keeps the rate it was issued under.
class VatRate {
  /// 15% — the SA standard rate since 1 April 2018.
  const VatRate.standard() : _percent = 15.0;

  /// For historic documents (14% before April 2018) or a special rate.
  const VatRate.custom(double percent) : _percent = percent;

  final double _percent;

  double get percent {
    if (_percent < 0) {
      throw ArgumentError.value(_percent, 'percent', 'VAT rate cannot be negative');
    }
    return _percent;
  }
}

/// One line as the VAT engine sees it.
///
/// Deliberately not a consumer's own line-item class — this package must not
/// know about Kwota's or Sparky's models.
typedef VatLine = ({Money lineTotal, TaxTreatment treatment});

/// The computed money on a document.
///
/// ROUNDING POLICY: VAT is computed once on the standard-rated taxable total,
/// never per line, and every value is integer cents throughout so nothing is
/// rounded twice. A percentage discount is apportioned across treatment groups
/// in proportion to their line totals — taking the whole discount off the
/// standard-rated group alone would understate VAT, and taking it off the
/// total without apportioning would overstate it.
class VatBreakdown {
  const VatBreakdown({
    required this.taxableByTreatment,
    required this.subtotal,
    required this.discount,
    required this.vat,
    required this.total,
  });

  /// Per-group taxable amount, after the apportioned discount. Needed for the
  /// `TaxSubtotal` rows of a UBL e-invoice and for a correct printed
  /// breakdown.
  final Map<TaxTreatment, Money> taxableByTreatment;

  /// Sum of all line totals, before discount, all treatments.
  final Money subtotal;

  final Money discount;

  /// VAT on the standard-rated taxable amount only.
  final Money vat;

  /// What the customer owes.
  final Money total;

  static VatBreakdown compute({
    required List<VatLine> lines,
    required double discountPercent,
    required VatRate rate,
  }) {
    if (discountPercent < 0 || discountPercent > 100) {
      throw ArgumentError.value(
          discountPercent, 'discountPercent', 'Must be between 0 and 100');
    }

    var subtotalCents = 0;
    final byTreatment = <TaxTreatment, int>{};
    for (final line in lines) {
      subtotalCents += line.lineTotal.cents;
      byTreatment[line.treatment] =
          (byTreatment[line.treatment] ?? 0) + line.lineTotal.cents;
    }

    final discountCents =
        (subtotalCents * discountPercent / 100).round();

    // Apportion the discount across groups by their share of the subtotal.
    // Sort ascending so the LARGEST group is processed last and absorbs any
    // rounding remainder, guaranteeing parts always sum exactly to discount.
    final taxable = <TaxTreatment, int>{};
    if (subtotalCents != 0 && discountCents != 0) {
      var allocated = 0;
      final keys = byTreatment.keys.toList()
        ..sort((a, b) {
          final cmp = byTreatment[a]!.compareTo(byTreatment[b]!);
          return cmp != 0 ? cmp : a.index.compareTo(b.index);
        });
      for (var i = 0; i < keys.length; i++) {
        final group = byTreatment[keys[i]]!;
        final share = i == keys.length - 1
            ? discountCents - allocated
            : (discountCents * group / subtotalCents).round();
        allocated += share;
        taxable[keys[i]] = group - share;
      }
    } else {
      taxable.addAll(byTreatment);
    }

    final standardTaxable = taxable[TaxTreatment.standard] ?? 0;
    final vatCents = (standardTaxable * rate.percent / 100).round();

    return VatBreakdown(
      taxableByTreatment: {
        for (final e in taxable.entries) e.key: Money(e.value),
      },
      subtotal: Money(subtotalCents),
      discount: Money(discountCents),
      vat: Money(vatCents),
      total: Money(subtotalCents - discountCents + vatCents),
    );
  }

  /// Extracts VAT from a standard-rated VAT-inclusive amount (SARS VAT Act s64).
  ///
  /// Uses `vat = round(total * r / (100 + r))` and `exVat = total - vat`,
  /// guaranteeing `subtotal + vat == total` to the exact cent.
  static VatBreakdown fromInclusive({
    required Money total,
    VatRate rate = const VatRate.standard(),
  }) {
    final pct = rate.percent;
    final vatCents = (total.cents * pct / (100.0 + pct)).round();
    final exVatCents = total.cents - vatCents;
    return VatBreakdown(
      taxableByTreatment: {TaxTreatment.standard: Money(exVatCents)},
      subtotal: Money(exVatCents),
      discount: Money.zero,
      vat: Money(vatCents),
      total: total,
    );
  }
}
