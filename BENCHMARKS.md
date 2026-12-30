# Performance Benchmarks (`sa_money_core`)

All timings below are measured directly by [`tool/benchmark.dart`](tool/benchmark.dart) on Dart `3.10.4` (Windows x64 VM, 15 timed samples after JIT warmup, exact integer-cent `extension type const Money(int cents)`).

## Reproducing Locally

```bash
dart run tool/benchmark.dart
dart run tool/benchmark.dart --json
```

## Measured Results (2026-12-30)

| Benchmark Kernel | Median (`µs/op`) | P95 (`µs/op`) | Throughput (`ops/s`) |
|---|---:|---:|---:|
| Money ZAR parse + format roundtrip | 1.158 | 5.359 | 863,707 |
| Largest-remainder 12-way `allocate()` | 0.560 | 1.664 | 1,786,352 |
| Mixed-treatment SARS 15% VAT breakdown | 0.807 | 8.340 | 1,239,669 |
| 240-month (20-yr) exact-cent loan schedule | 4.365 | 10.230 | 229,095 |
| Irregular-date Actual/365 XIRR solver | 5.192 | 26.870 | 192,604 |
| SARS 2025/2026 PIT + s6A medical credits | 0.071 | 0.757 | 14,044,944 |
| 50/30/20 budget allocation + reconciliation | 1.449 | 10.952 | 690,131 |
| 4-tier statutory waterfall payment allocation | 0.372 | 2.310 | 2,688,172 |

## Methodology Notes

- Every kernel uses deterministic inputs and prints/returns an invariant checksum so the Dart compiler cannot dead-code-eliminate the calculation.
- Results are single-threaded Dart VM microbenchmarks; actual wall-clock performance on AOT mobile targets (Flutter Android/iOS) will vary with device CPU and memory pressure.
