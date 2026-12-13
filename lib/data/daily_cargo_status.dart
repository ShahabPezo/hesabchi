import 'package:shamsi_date/shamsi_date.dart';

import 'models.dart';

/// عنوان «ورود کارتن مشتری» (پیش از نرمال‌سازی ی/ک).
const dailyCustomerCartonTitle = 'ورود کارتن مشتری';

// متن‌های HCH فارسی‌سازی (ی/ک) شده‌اند؛ هر دو طرف مقایسه نرمال می‌شوند.
String _normalizeFa(String text) =>
    text.replaceAll('\u064A', '\u06CC').replaceAll('\u0643', '\u06A9').trim();

/// عنوان دقیقاً «ورود کارتن مشتری» یا «ورود کارتن مشتری - <کیفیت>» است.
bool isCustomerCartonTitle(String title) {
  final base = _normalizeFa(dailyCustomerCartonTitle);
  final value = _normalizeFa(title);
  return value == base || value.startsWith('$base - ');
}

/// وضعیت روزانه‌ی کارتن برای یک روز (هم‌سان بخش «وضعیت روزانه کارتن» ویندوز).
class DailyCargoStatus {
  const DailyCargoStatus({
    required this.storeWeight,
    required this.customerGross,
    required this.customerNet,
    required this.deductionPercent,
    required this.cargoAmount,
    required this.avgPriceToman,
    required this.totalWeight,
    required this.customerInvoiceCount,
    required this.missingEntryCount,
    required this.storeEntryCount,
  });

  /// بار فروشگاهی: جمع وزن خالص «ورود کارتن فروشگاه».
  final num storeWeight;

  /// بار ناخالص مشتری (فاکتورها + ردیف‌های «نبود مبلغ»).
  final num customerGross;

  /// بار خالص مشتری (فاکتورها + ردیف‌های «نبود مبلغ»).
  final num customerNet;

  /// درصد کسر بار = (ناخالص − خالص) ÷ ناخالص × ۱۰۰ (اگر ناخالص صفر بود ۰).
  final double deductionPercent;

  /// مبلغ بار مشتری: جمع `total` فاکتورها، هم‌واحد با مبالغ HCH (ریال).
  final int cargoAmount;

  /// فی بار مشتری به **تومان** بر کیلو (اگر وزن خالص صفر بود ۰).
  final double avgPriceToman;

  /// مجموع بار = بار فروشگاهی + بار خالص مشتری.
  final num totalWeight;

  final int customerInvoiceCount;
  final int missingEntryCount;
  final int storeEntryCount;

  /// درصد کسر با یک رقم اعشار (مثل ۹٫۶).
  double get deductionPercentRounded => (deductionPercent * 10).round() / 10;

  bool get hasData =>
      customerInvoiceCount > 0 || missingEntryCount > 0 || storeEntryCount > 0;
}

DailyCargoStatus computeDailyCargoStatus({
  required Iterable<Invoice> invoices,
  required Iterable<StoreCargoEntry> storeEntries,
  required Jalali day,
  Iterable<MissingAmountEntry> missingEntries = const [],
}) {
  // HCH تاریخ را میلادی می‌دهد؛ فقط روز/ماه/سال مقایسه می‌شود (بدون منطقه‌ی زمانی).
  final target = day.toDateTime();
  bool sameDay(DateTime date) =>
      date.year == target.year &&
      date.month == target.month &&
      date.day == target.day;

  num storeWeight = 0;
  var storeCount = 0;
  for (final entry in storeEntries) {
    if (!sameDay(entry.date)) continue;
    storeWeight += entry.netWeightKg;
    storeCount++;
  }

  num gross = 0;
  num net = 0;
  var amount = 0;
  var invoiceCount = 0;
  for (final invoice in invoices) {
    if (!sameDay(invoice.issuedAt)) continue;
    final item = invoice.items.first;
    if (!isCustomerCartonTitle(item.title)) continue;
    gross += item.grossWeight ?? 0;
    net += item.quantity;
    amount += invoice.total;
    invoiceCount++;
  }

  var missingCount = 0;
  for (final entry in missingEntries) {
    if (!sameDay(entry.date) || !isCustomerCartonTitle(entry.title)) continue;
    gross += entry.grossWeightKg;
    net += entry.netWeightKg;
    missingCount++;
  }

  return DailyCargoStatus(
    storeWeight: storeWeight,
    customerGross: gross,
    customerNet: net,
    deductionPercent: gross > 0 ? (gross - net) / gross * 100 : 0.0,
    cargoAmount: amount,
    avgPriceToman: net > 0 ? (amount / 10) / net : 0.0,
    totalWeight: storeWeight + net,
    customerInvoiceCount: invoiceCount,
    missingEntryCount: missingCount,
    storeEntryCount: storeCount,
  );
}
