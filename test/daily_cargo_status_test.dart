import 'package:flutter_test/flutter_test.dart';
import 'package:namayeshyar/data/daily_cargo_status.dart';
import 'package:namayeshyar/data/models.dart';
import 'package:shamsi_date/shamsi_date.dart';

Invoice _invoice({
  required DateTime issuedAt,
  required String title,
  required num quantity,
  required int total,
  num? gross,
}) {
  return Invoice(
    id: 'INV-1',
    customerId: 'C-1',
    customerName: 'مشتری',
    issuedAt: issuedAt,
    dueAt: issuedAt,
    total: total,
    paid: 0,
    status: InvoiceStatus.unpaid,
    items: [
      InvoiceItem(
        title: title,
        quantity: quantity,
        unitPrice: 1,
        total: total,
        grossWeight: gross,
      ),
    ],
  );
}

StoreCargoEntry _store({required DateTime date, required num net}) {
  return StoreCargoEntry(
    id: 'SC-1',
    storeId: 'S-1',
    storeName: 'فروشگاه',
    date: date,
    grossWeightKg: net + 10,
    netWeightKg: net,
    plateOrHelper: '',
    description: '',
    createdAt: date,
  );
}

MissingAmountEntry _missing({
  required DateTime date,
  required num net,
  required num gross,
  String title = 'ورود کارتن مشتری',
}) {
  return MissingAmountEntry(
    id: 'M-1',
    customerId: 'C-1',
    customerName: 'مشتری',
    date: date,
    title: title,
    grossWeightKg: gross,
    netWeightKg: net,
  );
}

void main() {
  final day = Jalali.fromDateTime(DateTime(2026, 10, 20));
  final noon = DateTime(2026, 10, 20, 12, 30);
  final otherDay = DateTime(2026, 10, 21, 12, 30);

  test('هفت عدد روز مثل ویندوز حساب می‌شود (با ردیف نبود مبلغ)', () {
    final status = computeDailyCargoStatus(
      day: day,
      invoices: [
        _invoice(
          issuedAt: noon,
          title: 'ورود کارتن مشتری',
          quantity: 800,
          gross: 850,
          total: 12000000,
        ),
        _invoice(
          issuedAt: noon,
          title: 'ورود کارتن مشتری',
          quantity: 200,
          gross: 220,
          total: 3000000,
        ),
        // نوع دیگر و روز دیگر شمرده نمی‌شوند.
        _invoice(
          issuedAt: noon,
          title: 'ورود کاغذ',
          quantity: 999,
          gross: 999,
          total: 999,
        ),
        _invoice(
          issuedAt: otherDay,
          title: 'ورود کارتن مشتری',
          quantity: 500,
          gross: 600,
          total: 5000000,
        ),
      ],
      missingEntries: [
        _missing(date: noon, net: 100, gross: 110),
        _missing(date: otherDay, net: 5000, gross: 6000),
      ],
      storeEntries: [
        _store(date: noon, net: 1250),
        _store(date: otherDay, net: 777),
      ],
    );

    expect(status.storeWeight, 1250);
    expect(status.customerGross, 1180); // 850 + 220 + 110
    expect(status.customerNet, 1100); // 800 + 200 + 100
    expect(status.deductionPercentRounded, 6.8); // (1180-1100)/1180*100
    expect(status.cargoAmount, 15000000);
    // (15,000,000 ریال ÷ ۱۰) ÷ 1100 کیلو
    expect(status.avgPriceToman, closeTo(1363.636, 0.001));
    expect(status.totalWeight, 2350); // 1250 + 1100
    expect(status.customerInvoiceCount, 2);
    expect(status.missingEntryCount, 1);
    expect(status.storeEntryCount, 1);
    expect(status.hasData, isTrue);
  });

  test('تطبیق عنوان: پسوند « - کیفیت» بله، ادامه‌ی بی‌جداکننده خیر', () {
    expect(isCustomerCartonTitle('ورود کارتن مشتری'), isTrue);
    expect(isCustomerCartonTitle('ورود کارتن مشتری - درجه ۱'), isTrue);
    expect(isCustomerCartonTitle('ورود کارتن مشتری جدید'), isFalse);
    expect(isCustomerCartonTitle('ورود کارتن فروشگاه'), isFalse);
    expect(isCustomerCartonTitle('ورود کاغذ'), isFalse);
  });

  test('ی و ک عربی در عنوان نرمال می‌شود', () {
    expect(isCustomerCartonTitle('ورود کارتن مشتر\u064A'), isTrue);
    expect(isCustomerCartonTitle('ورود \u0643ارتن مشتری'), isTrue);
  });

  test('روز بدون داده: همه صفر و بدون تقسیم بر صفر', () {
    final status = computeDailyCargoStatus(
      day: day,
      invoices: [
        _invoice(
          issuedAt: otherDay,
          title: 'ورود کارتن مشتری',
          quantity: 10,
          total: 10,
        ),
      ],
      storeEntries: const [],
    );
    expect(status.hasData, isFalse);
    expect(status.customerGross, 0);
    expect(status.customerNet, 0);
    expect(status.deductionPercent, 0);
    expect(status.avgPriceToman, 0);
    expect(status.totalWeight, 0);
  });

  test('فقط ردیف نبود مبلغ: وزن شمرده می‌شود و مبلغ صفر می‌ماند', () {
    final status = computeDailyCargoStatus(
      day: day,
      invoices: const [],
      storeEntries: const [],
      missingEntries: [_missing(date: noon, net: 90, gross: 100)],
    );
    expect(status.customerNet, 90);
    expect(status.customerGross, 100);
    expect(status.cargoAmount, 0);
    expect(status.avgPriceToman, 0);
    expect(status.deductionPercentRounded, 10);
  });

  test('فاکتور بدون وزن ناخالص: درصد کسر صفر است (نه منفی)', () {
    final status = computeDailyCargoStatus(
      day: day,
      invoices: [
        _invoice(
          issuedAt: noon,
          title: 'ورود کارتن مشتری',
          quantity: 300,
          total: 4500,
        ),
      ],
      storeEntries: const [],
    );
    expect(status.customerNet, 300);
    expect(status.customerGross, 0);
    expect(status.deductionPercent, 0);
    expect(status.avgPriceToman, 1.5); // (4500 ÷ 10) ÷ 300
  });
}
