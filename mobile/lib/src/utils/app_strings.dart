/// Bilingual English / Khmer copy helper for mobile screens.
/// Keeps English defaults exact while offering natural Khmer translations
/// whenever `isKhmer` is true.
String wmText(bool isKhmer, String en, String km) => isKhmer ? km : en;
