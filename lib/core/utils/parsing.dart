/// Parses user input such as "64.5" or "64,5". Returns null if invalid.
double? parseDecimal(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));
