import 'package:flutter_test/flutter_test.dart';
import 'package:namayeshyar/data/models.dart';

Map<String, dynamic> _customer({Object? hasMissingAmount}) => {
  'id': 'C-1',
  'name': 'رضا',
  'balance': 123000,
  'updatedAt': '2026-10-20T10:00:00',
  if (hasMissingAmount != null) 'hasMissingAmount': hasMissingAmount,
};

void main() {
  group('hasMissingAmount مشتری', () {
    test('true در فایل جدید خوانده می‌شود', () {
      expect(
        Customer.fromJson(_customer(hasMissingAmount: true)).hasMissingAmount,
        isTrue,
      );
    });

    test('false در فایل جدید', () {
      expect(
        Customer.fromJson(_customer(hasMissingAmount: false)).hasMissingAmount,
        isFalse,
      );
    });

    test('نبود کلید (HCH قدیمی) false فرض می‌شود', () {
      expect(Customer.fromJson(_customer()).hasMissingAmount, isFalse);
    });
  });

  group('ردیف نبود مبلغ', () {
    test('همه‌ی فیلدها خوانده می‌شود', () {
      final entry = MissingAmountEntry.fromJson({
        'id': 12,
        'customerId': 'C-1',
        'customerName': 'رضا',
        'date': '2026-11-11T00:00:00',
        'title': 'ورود کارتن مشتری - درجه ۱',
        'grossWeightKg': 920.5,
        'netWeightKg': 850,
      });
      expect(entry.id, '12');
      expect(entry.customerName, 'رضا');
      expect(entry.date, DateTime(2026, 11, 11));
      expect(entry.title, 'ورود کارتن مشتری - درجه ۱');
      expect(entry.grossWeightKg, 920.5);
      expect(entry.netWeightKg, 850);
    });

    test('وزن‌های خالی صفر فرض می‌شوند و خطا نمی‌دهند', () {
      final entry = MissingAmountEntry.fromJson({
        'date': '2026-11-11T00:00:00',
        'title': 'ورود کارتن مشتری',
      });
      expect(entry.grossWeightKg, 0);
      expect(entry.netWeightKg, 0);
    });
  });
}
