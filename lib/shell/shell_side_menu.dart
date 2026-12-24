part of 'shell.dart';

const List<(List<int>, Color, String)> renderTypes = [
  ([5, 7], Color(0xFF66BB6A), 'Metadata'),
  ([1], Color(0xFFFBC02D), 'Lines'),
  ([2], Color(0xFFEF5350), 'Note'),
  ([4], Color(0xFFAB47BC), 'Touch'),
  ([3, 6], Color(0xFF26C6DA), 'Splash'),
  ([8, 9, 10], Color(0xFF8D6E63), 'Block areas'),
  ([0], Color(0xFF90A4AE), 'Free'),
];

class _ShellSideMenu extends StatelessWidget {
  final _PhigrosChartPlayerShellViewModel viewModel;
  final Function() quitCallback;

  const _ShellSideMenu(this.viewModel, this.quitCallback);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = viewModel.controller;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text("详细信息", style: theme.textTheme.headlineSmall),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ValueListenableBuilder(
                  valueListenable: controller.logScore,
                  builder: (_, score, _) =>
                      _infoRow("Score", score.toStringAsFixed(0), theme),
                ),
                ValueListenableBuilder(
                  valueListenable: controller.logCombo,
                  builder: (_, combo, _) => ValueListenableBuilder(
                    valueListenable: controller.logMaxCombo,
                    builder: (_, maxCombo, _) => _infoRow(
                      "Combo",
                      "${combo.toStringAsFixed(0)}/${maxCombo.toStringAsFixed(0)}",
                      theme,
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: controller.logAccurate,
                  builder: (_, accurate, _) => _infoRow(
                    "Accuracy",
                    "${(accurate * 100).toStringAsFixed(4)}%",
                    theme,
                  ),
                ),
                const Divider(),
                ValueListenableBuilder(
                  valueListenable: viewModel.abStart,
                  builder: (_, abStart, _) =>
                      _infoRow("A-B Start", _formatTime(abStart), theme),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.abEnd,
                  builder: (_, abEnd, _) =>
                      _infoRow("A-B End", _formatTime(abEnd), theme),
                ),
                const Divider(),
                ValueListenableBuilder(
                  valueListenable: viewModel.formatVersion,
                  builder: (_, formatVersion, _) =>
                      _infoRow("Chart format version", "$formatVersion", theme),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.offset,
                  builder: (_, offset, _) =>
                      _infoRow("Chart offset", "$offset", theme),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.lines,
                  builder: (_, line, _) => _infoRow("Line(s)", "$line", theme),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.blockAreas,
                  builder: (_, blockAreas, _) =>
                      _infoRow("Block area(s)", "$blockAreas", theme),
                ),
                const Divider(),
                _infoRow(
                  "phasetida_flutter version",
                  phasetidaFlutterVersion,
                  theme,
                ),
                _infoRow("phasetida-core version", phasetidaCoreVersion, theme),
                ValueListenableBuilder(
                  valueListenable: controller.logBufferUsage,
                  builder: (_, bufferUsage, _) => ValueListenableBuilder(
                    valueListenable: viewModel.bufferSize,
                    builder: (_, bufferSize, _) => _infoRow(
                      "Pre-render buffer usage",
                      "$bufferUsage/$bufferSize B",
                      theme,
                    ),
                  ),
                ),
                _RenderTypeUsageBar(
                  renderTypeBytes: controller.logRenderTypeByteCounts,
                ),
                const Divider(),
                ValueListenableBuilder(
                  valueListenable: viewModel.screenRatio,
                  builder: (_, ratio, _) => SegmentedButton<Ratio>(
                    segments: const [
                      ButtonSegment(value: Ratio.r169, label: Text("16:9")),
                      ButtonSegment(value: Ratio.r43, label: Text("4:3")),
                      ButtonSegment(value: Ratio.r1610, label: Text("16:10")),
                    ],
                    selected: {ratio},
                    onSelectionChanged: (v) {
                      final currentRatio = v.first;
                      viewModel.screenRatio.value = currentRatio;
                      final worldSize = currentRatio.getSize();
                      controller.setWorldSize(worldSize.$1, worldSize.$2);
                    },
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.blockAreas,
                  builder: (_, blockAreas, _) => blockAreas >= 1000
                      ? _infoRow("WARN: 噪域数量过多时，切换比例的操作十分昂贵", "", theme)
                      : SizedBox.shrink(),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.enableTouch,
                  builder: (_, enableTouch, _) => SwitchListTile(
                    title: const Text("锁屏可打"),
                    subtitle: Text(
                      enableTouch ? "自动播放模式将在锁定屏幕时关闭" : "自动播放模式始终打开",
                    ),
                    value: enableTouch,
                    onChanged: (v) {
                      phasetida.resetTouchState();
                      viewModel.enableTouch.value = v;
                      controller.setAutoPlay(
                        v ? !viewModel.isLocked.value : true,
                      );
                    },
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.ignoreBlockArea,
                  builder: (_, ignoreBlockArea, _) => SwitchListTile(
                    title: const Text("忽略噪域"),
                    subtitle: Text(
                      ignoreBlockArea ? "这不是外挂？" : "锁屏可打时，噪域将会阻断判定",
                    ),
                    value: ignoreBlockArea,
                    onChanged: (v) {
                      phasetida.resetTouchState();
                      viewModel.ignoreBlockArea.value = v;
                      controller.setIgnoreBlockArea(v);
                    },
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.hitSound,
                  builder: (_, hitSound, _) => SwitchListTile(
                    title: const Text("打击音效"),
                    value: hitSound,
                    onChanged: (v) {
                      viewModel.hitSound.value = v;
                      controller.setEnableSound(v);
                    },
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.highlight,
                  builder: (_, highlight, _) => SwitchListTile(
                    title: const Text("多押高亮"),
                    value: highlight,
                    onChanged: (v) {
                      viewModel.highlight.value = v;
                      controller.setHighlight(v);
                    },
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: viewModel.blockAreaDebug,
                  builder: (_, blockAreaDebug, _) => SwitchListTile(
                    title: const Text("噪域调试"),
                    subtitle: Text(blockAreaDebug ? "显示噪域中心点及其编号" : "不显示噪域位置"),
                    value: blockAreaDebug,
                    onChanged: (v) {
                      viewModel.blockAreaDebug.value = v;
                      controller.setBlockAreaDebug(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                quitCallback();
              },
              child: const SizedBox(
                width: double.infinity,
                child: Center(child: Text("退出铺面预览")),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _RenderTypeUsageBar extends StatelessWidget {
  final ValueNotifier<List<int>> renderTypeBytes;

  const _RenderTypeUsageBar({required this.renderTypeBytes});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<int>>(
      valueListenable: renderTypeBytes,
      builder: (context, counts, _) {
        final totalUsage = counts.fold<int>(0, (sum, count) => sum + count);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBar(context, counts, totalUsage, true),
            const SizedBox(height: 4),
            _buildBar(context, counts, totalUsage, false),
            const SizedBox(height: 8),
            _buildLegend(context, counts, totalUsage),
          ],
        );
      },
    );
  }

  Widget _buildBar(
    BuildContext context,
    List<int> counts,
    int totalUsage,
    bool showFree,
  ) {
    final borderRadius = BorderRadius.circular(4);
    if (totalUsage <= 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: Theme.of(context).dividerColor,
          borderRadius: borderRadius,
        ),
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final (i, type) in renderTypes.indexed)
              if (_countAt(counts, i) != 0 &&
                  (showFree || !type.$1.contains(0)))
                Expanded(
                  flex: _countAt(counts, i),
                  child: ColoredBox(
                    color: type.$2,
                    child: const SizedBox.expand(),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(BuildContext context, List<int> counts, int totalUsage) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.bodySmall?.copyWith(fontSize: 12);
    final valueStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 11,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180,
        mainAxisExtent: 40,
        crossAxisSpacing: 8,
        mainAxisSpacing: 6,
      ),
      itemCount: renderTypes.length,
      itemBuilder: (context, index) {
        final count = _countAt(counts, index);
        final percent = totalUsage > 0 ? count / totalUsage * 100 : 0.0;
        return _buildLegendItem(
          context,
          index,
          count,
          percent,
          nameStyle,
          valueStyle,
        );
      },
    );
  }

  int _countAt(List<int> counts, int index) {
    return index < counts.length ? counts[index] : 0;
  }

  Widget _buildLegendItem(
    BuildContext context,
    int type,
    int count,
    double percent,
    TextStyle? nameStyle,
    TextStyle? valueStyle,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor.withAlpha(24),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: renderTypes[type].$2,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              renderTypes[type].$3,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: nameStyle,
            ),
          ),
          const SizedBox(width: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$count B', maxLines: 1, style: valueStyle),
              Text(
                '${percent.toStringAsFixed(1)}%',
                maxLines: 1,
                style: valueStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
