import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/utils/currency_formatter.dart';

class RupiahText extends StatelessWidget {
  const RupiahText(
    this.amount, {
    super.key,
    this.showPlusSign = false,
    this.size = 16,
    this.color,
  });

  final int amount;
  final bool showPlusSign;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        CurrencyFormatter.formatRupiah(amount, showPlusSign: showPlusSign),
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
