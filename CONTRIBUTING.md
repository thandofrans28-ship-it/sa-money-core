# Contributing to `sa_money_core`

Thank you for contributing to `sa_money_core`!

## Engineering Standards
- **Zero runtime dependencies:** Keep `dependencies:` empty in `pubspec.yaml`.
- **Integer-cent invariant:** Never store money as floating-point `double` in business logic; use `Money(int cents)`.
- **Verification required:** Every pull request must pass:
  ```bash
  dart analyze --fatal-infos
  dart test -r expanded
  ```
- **Regression tests:** Include focused unit or property-based invariant tests for every bug fix or feature.
- **Transparency:** Disclose AI-assisted contributions accurately in your PR description.
