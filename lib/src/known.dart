/// This [number], if there is one. Nobody can draw or read one like `0 / 0`,
/// which isn't finite, so that is null as well.
double? known(num? number) =>
    number != null && number.isFinite ? number.toDouble() : null;
