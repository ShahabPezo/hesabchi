import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../app_theme.dart';
import '../core/formatters.dart';
import '../data/daily_cargo_status.dart';
import '../data/models.dart';
import 'ui_components.dart';

/// بخش «وضعیت روزانه کارتن» در بالای تب آمار.
/// با تغییر روز/ماه/سال، اعداد بلافاصله از داده‌ی ذخیره‌شده دوباره حساب می‌شوند.
class DailyCargoSection extends StatelessWidget {
  const DailyCargoSection({
    super.key,
    required this.dataset,
    required this.day,
    required this.onDayChanged,
  });

  final BusinessDataset dataset;
  final Jalali day;
  final ValueChanged<Jalali> onDayChanged;

  static String _dateText(Jalali day) =>
      '${day.year.toString().padLeft(4, '0')}/'
      '${day.month.toString().padLeft(2, '0')}/'
      '${day.day.toString().padLeft(2, '0')}';

  /// فاکتورهای مشتری فقط تا بازه‌ی فایل HCH در دسترس‌اند.
  static bool _isOutOfScope(InvoiceScope scope, Jalali day) {
    if (scope.type != InvoiceScopeType.range) return false;
    final text = _dateText(day);
    final start = scope.startDate;
    final end = scope.endDate;
    return (start != null && text.compareTo(start) < 0) ||
        (end != null && text.compareTo(end) > 0);
  }

  void _change({int? year, int? month, int? dayOfMonth}) {
    final newYear = year ?? day.year;
    final newMonth = month ?? day.month;
    final maxDay = Jalali(newYear, newMonth, 1).monthLength;
    final wanted = dayOfMonth ?? day.day;
    onDayChanged(Jalali(newYear, newMonth, wanted > maxDay ? maxDay : wanted));
  }

  Widget _dropdown({
    required String label,
    required int value,
    required List<int> options,
    required String Function(int) text,
    required ValueChanged<int> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      key: ValueKey('daily_${label}_$value'),
      initialValue: value,
      isExpanded: true,
      isDense: true,
      iconSize: 20,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
      ),
      items: options
          .map(
            (item) => DropdownMenuItem(
              value: item,
              child: Text(
                text(item),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(growable: false),
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = computeDailyCargoStatus(
      day: day,
      invoices: dataset.invoices,
      storeEntries: dataset.storeStatus.cargoEntries,
      missingEntries: dataset.missingAmountEntries,
    );
    final currentYear = Jalali.now().year;
    final years = List<int>.generate(
      currentYear - 1379,
      (index) => 1380 + index,
    );
    final monthLength = Jalali(day.year, day.month, 1).monthLength;
    final mutedStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: AppColors.mutedText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'وضعیت روزانه کارتن'),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _dropdown(
                        label: 'روز',
                        value: day.day,
                        options: List<int>.generate(
                          monthLength,
                          (index) => index + 1,
                        ),
                        text: (value) => toPersianDigits(value.toString()),
                        onChanged: (value) => _change(dayOfMonth: value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: _dropdown(
                        label: 'ماه',
                        value: day.month,
                        options: List<int>.generate(12, (index) => index + 1),
                        text: (value) => persianMonthNames[value - 1],
                        onChanged: (value) => _change(month: value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: _dropdown(
                        label: 'سال',
                        value: day.year,
                        options: years,
                        text: (value) => toPersianDigits(value.toString()),
                        onChanged: (value) => _change(year: value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  toPersianDigits(_dateText(day)),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_isOutOfScope(dataset.scope, day)) ...[
                  const SizedBox(height: 8),
                  Text(
                    'این تاریخ خارج از بازه‌ی فاکتورهای فایل است؛ '
                    'فاکتورهای مشتریِ آن روز در فایل نیست.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.warning),
                  ),
                ],
                const Divider(height: 28),
                _DailyLine(
                  label: 'بار فروشگاهی',
                  value: formatWeight(status.storeWeight),
                  color: AppColors.primary,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'بار ناخالص مشتری',
                  value: formatWeight(status.customerGross),
                  color: AppColors.primary,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'بار خالص مشتری',
                  value: formatWeight(status.customerNet),
                  color: AppColors.primary,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'درصد کسر بار',
                  value: formatPercent(status.deductionPercentRounded),
                  color: AppColors.warning,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'مبلغ بار مشتری',
                  value: formatMoney(status.cargoAmount),
                  color: AppColors.success,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'فی بار مشتری',
                  value: formatDirectToman(status.avgPriceToman.round()),
                  color: AppColors.success,
                ),
                const SizedBox(height: 10),
                _DailyLine(
                  label: 'مجموع بار (فروشگاهی+مشتری)',
                  value: formatWeight(status.totalWeight),
                  color: AppColors.primary,
                  emphasized: true,
                ),
                const SizedBox(height: 12),
                Text(
                  'محاسبه از '
                  '${toPersianDigits(status.customerInvoiceCount.toString())} '
                  'فاکتور، '
                  '${toPersianDigits(status.missingEntryCount.toString())} '
                  'ردیف «نبود مبلغ» و '
                  '${toPersianDigits(status.storeEntryCount.toString())} '
                  'ورود فروشگاه',
                  style: mutedStyle,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyLine extends StatelessWidget {
  const _DailyLine({
    required this.label,
    required this.value,
    required this.color,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: emphasized ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
