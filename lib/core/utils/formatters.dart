import 'package:flutter/widgets.dart';

import '../services/app_scope.dart';
import '../services/lang_controller.dart';

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsUr = ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];
const _daysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _daysUr = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];

// Dates use English in bilingual mode to keep rows short.
bool _urdu(BuildContext context) => LangScope.modeOf(context) == 'ur';

String fmtDateShort(BuildContext context, DateTime d) => _urdu(context)
    ? '${_daysUr[d.weekday - 1]}، ${d.day} ${_monthsUr[d.month - 1]} ${d.year}'
    : '${_daysEn[d.weekday - 1]}, ${d.day} ${_monthsEn[d.month - 1]} ${d.year}';

String fmtMonth(BuildContext context, DateTime d) => monthText(LangScope.modeOf(context), d);

/// [fmtMonth] for text shown outside the widget tree.
String monthText(String lang, DateTime d) => '${(lang == 'ur' ? _monthsUr : _monthsEn)[d.month - 1]} ${d.year}';

String fmtDateTime(BuildContext context, DateTime d) {
  final urdu = _urdu(context);
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final time = '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
  final now = DateTime.now();
  final sameDay = d.year == now.year && d.month == now.month && d.day == now.day;
  if (urdu) return '${sameDay ? 'آج' : '${d.day} ${_monthsUr[d.month - 1]}'}، ${ltr(time)}';
  return '${sameDay ? 'Today' : '${d.day} ${_monthsEn[d.month - 1]}'}, $time';
}

/// Formats an amount in the shop currency. [sign] is an optional leading
/// '+' or '-', kept next to the amount in right-to-left layouts.
String fmtPkr(BuildContext context, double v, {String sign = ''}) => amountText(LangScope.modeOf(context), ProfileScope.currencyOf(context), v, sign: sign);

/// [fmtPkr] for text shown outside the widget tree.
String amountText(String lang, String currency, double v, {String sign = ''}) {
  final s = v.round().abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  final text = '${sign.isEmpty ? '' : '$sign '}$currency ${v < 0 ? '-' : ''}$buf';
  return lang == 'ur' ? ltr(text) : text;
}

/// Up to three decimals, so 1.25 kg is not shown as 1.3 kg.
String fmtQty(double q) => q.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
