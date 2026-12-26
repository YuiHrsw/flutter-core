part of '../main.dart';

class _ExpressiveLayoutPage extends StatelessWidget {
  const _ExpressiveLayoutPage({
    required this.selectedShape,
    required this.motionKind,
    required this.onSelectShape,
    required this.onMotionChanged,
    required this.onAction,
  });

  final Signal<MaterialShapeType> selectedShape;
  final Signal<MotionSchemeKind> motionKind;
  final ValueChanged<MaterialShapeType> onSelectShape;
  final ValueChanged<MotionSchemeKind> onMotionChanged;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final MaterialShapeType current = selectedShape.value;
    final int currentIdx = MaterialShapeType.values.indexOf(current);

    Widget tile(int index) {
      final MaterialShapeType type = MaterialShapeType.values[index];
      final bool isSelected = type == current;
      return Semantics(
        role: SemanticsRole.shape,
        label: type.name,
        selected: isSelected,
        child: InteractiveRegion(
          focusLabel: type.name,
          onTap: () => onSelectShape(type),
          builder: (BuildContext context, InteractiveRegionState st) {
            final Color bg = isSelected
                ? scheme.primaryContainer
                : st.hovered
                ? scheme.surfaceContainerHighest
                : Color.transparent;
            return Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              borderRadius: BorderRadius.circular(14),
              color: bg,
              borderColor: isSelected
                  ? scheme.primary
                  : Color.transparent,
              borderWidth: isSelected ? 1.5 : 0,
              child: MaterialShape.preset(
                type,
                size: 42,
                color: isSelected
                    ? scheme.onPrimaryContainer
                    : scheme.primary,
              ),
            );
          },
        ),
      );
    }

    Widget shapeRow(int start) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int col = 0; col < 7; col += 1) ...<Widget>[
            if (col > 0) const SizedBox(width: 8),
            tile(start + col),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Left: 35 official M3E shapes in compact interactive 7x5 matrix
        Expanded(
          flex: 13,
          child: Card(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            color: scheme.surfaceContainerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      _t('35 种 Material 3 Expressive 图形', '35 Material 3 Expressive shapes'),
                      style: theme.textTheme.titleMediumEmphasized.copyWith(
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    const _Badge(label: 'ROUNDEDPOLYGON'),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _t('点击任意图形即可在右侧以弹簧物理平滑形变预览。', 'Click any shape to spring-morph the live preview.'),
                  style: theme.textTheme.bodySmall.copyWith(fontSize: 11.2),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      shapeRow(0),
                      const SizedBox(height: 8),
                      shapeRow(7),
                      const SizedBox(height: 8),
                      shapeRow(14),
                      const SizedBox(height: 8),
                      shapeRow(21),
                      const SizedBox(height: 8),
                      shapeRow(28),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  'Exact cubic Bézier curves · analytic anti-aliased coverage rasterization',
                  style: theme.textTheme.labelSmall.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.3,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),
        // Right: Live ShapeMorph & Spring Physics Studio
        Expanded(
          flex: 8,
          child: Card(
            radius: 24,
            padding: const EdgeInsets.all(18),
            color: scheme.primaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      _t('图形形变工作室', 'Shape morph studio'),
                      style: theme.textTheme.titleMediumEmphasized.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '#${currentIdx + 1} / 35',
                      style: theme.textTheme.labelSmallEmphasized.copyWith(
                        color: scheme.onPrimaryContainer.withAlpha(0.75),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    alignment: Alignment.center,
                    borderRadius: BorderRadius.circular(22),
                    color: scheme.surface.withAlpha(0.55),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AnimatedMaterialShape(
                          shape: current,
                          size: 108,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.name,
                          style: theme.textTheme.titleMediumEmphasized.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          '${MaterialShapes.of(current).cubics.length} cubic Bézier segments',
                          style: theme.textTheme.bodySmall.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 10.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    FilledButton(
                      _t('上一个', 'Previous'),
                      size: ButtonSize.xs,
                      onPressed: () {
                        final int prev = (currentIdx + 34) % 35;
                        onSelectShape(MaterialShapeType.values[prev]);
                      },
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      _t('下一个图形', 'Next shape'),
                      size: ButtonSize.xs,
                      onPressed: () {
                        final int next = (currentIdx + 1) % 35;
                        onSelectShape(MaterialShapeType.values[next]);
                      },
                    ),
                    const Spacer(),
                    LoadingIndicator(size: 34),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Text(
                      _t('动效方案', 'Motion'),
                      style: theme.textTheme.labelMediumEmphasized.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const Spacer(),
                    ConnectedButtonGroup(
                      segments: <String>[
                        _t('表现力', 'Expressive'),
                        _t('标准', 'Standard'),
                      ],
                      selectedIndex:
                          motionKind.value == MotionSchemeKind.expressive
                          ? 0
                          : 1,
                      segmentWidth: 92,
                      height: 28,
                      onChanged: (int i) => onMotionChanged(
                        i == 0
                            ? MotionSchemeKind.expressive
                            : MotionSchemeKind.standard,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _CodeSnippetCard(
                  title: 'Shape code',
                  code: '''AnimatedMaterialShape(
  shape: MaterialShapeType.${current.name},
  size: 108,
  color: scheme.primary,
)''',
                  docLabel: 'Spec',
                  docUrl: 'https://m3.material.io/styles/shape/overview',
                  onAction: onAction,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
