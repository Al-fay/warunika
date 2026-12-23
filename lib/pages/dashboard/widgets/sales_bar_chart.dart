import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/product.dart';

class SalesBarChart extends StatelessWidget {
  const SalesBarChart({super.key, required this.points});

  final List<BarPoint> points;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;
    final max = points.fold<int>(0, (m, p) => p.value > m ? p.value : m);
    final gap = points.length > 12 ? 1.0 : 4.0;

    return SizedBox(
      height: _height + 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Tooltip(
                message: '${p.tooltip}\n${rupiah(p.value)}',
                triggerMode: TooltipTriggerMode.tap,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gap),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: p.value == 0
                            ? 2
                            : (_height * p.value / max)
                                  .clamp(3.0, _height)
                                  .toDouble(),
                        decoration: BoxDecoration(
                          color: p.value == 0 ? colors.muted : colors.primary,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 20,
                        child: OverflowBox(
                          maxWidth: 56,
                          child: Center(
                            child: Text(
                              p.axis,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 10,
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
