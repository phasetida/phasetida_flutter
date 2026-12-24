part of 'simulator.dart';

const int _kTap = 0;
const int _kTapHighlight = 1;
const int _kDrag = 2;
const int _kDragHighlight = 3;
const int _kFlick = 4;
const int _kFlickHighlight = 5;
const int _kHoldHead = 6;
const int _kHoldHeadHighlight = 7;
const int _kHoldBody = 8;
const int _kHoldBodyHighlight = 9;
const int _kHoldEnd = 10;

class PainterController {
  double? logTime;
  int? logCombo;
  int? logMaxCombo;
  double? logScore;
  double? logAccurate;
  int? logBufferUsage;
  List<int>? logRenderTypeByteCounts;

  double worldWidth = 1920.0;
  double worldHeight = 1080.0;

  double _startTime = 0;
  double _lastTime = 0;
  double _lastChangeSpeedTime = 0;
  double _speed = 1.0;
  double _lastSpeed = 1.0;

  double globalScale = 1.0;
  double _noteScale = 1.0;
  double clickScale = 1.0;
  double splashScale = 1.0;

  bool _paused = false;
  bool _auto = true;
  bool _ignoreBlockArea = false;
  bool _showHighlight = true;
  bool _blockAreaDebug = false;

  final double holdHeadHeight;
  final double holdHeadHighlightHeight;
  final double holdEndHeight;
  final double holdEndHighlightHeight;

  final SpriteAtlas noteAtlas;
  final SpriteAtlas clickAtlas;
  final SpriteAtlas splashAtlas;
  final double offset;

  void Function(int, int, int) soundTick;

  PainterController({
    required this.holdHeadHeight,
    required this.holdHeadHighlightHeight,
    required this.holdEndHeight,
    required this.holdEndHighlightHeight,
    required this.noteAtlas,
    required this.clickAtlas,
    required this.splashAtlas,
    required this.offset,
    required this.soundTick,
  });

  void setupTime() {
    _startTime = DateTime.timestamp().millisecondsSinceEpoch / 1000.0;
    _lastChangeSpeedTime = 0;
  }

  void setNoteScale(double noteScale) {
    _noteScale = noteScale;
    phasetida.loadImageOffset(
      holdHeadHeight: holdHeadHeight * _noteScale,
      holdHeadHighlightHeight: holdHeadHighlightHeight * _noteScale,
      holdEndHeight: holdEndHeight * _noteScale,
      holdEndHighlightHeight: holdEndHighlightHeight * _noteScale,
    );
  }

  void setSpeed(double speed) {
    final now = DateTime.timestamp().millisecondsSinceEpoch / 1000.0;
    _lastChangeSpeedTime += (now - _startTime) * _speed;
    _startTime = now;
    _speed = speed;
  }

  void setTime(double time) {
    final now = DateTime.timestamp().millisecondsSinceEpoch / 1000.0;
    _lastChangeSpeedTime = 0.0;
    _startTime = now - time / _speed;
    _lastTime = 0.0;
    phasetida.resetNoteState(beforeTimeInSecond: time);
    phasetida.resetTouchState();
  }

  void setPaused(bool paused) {
    if (!_paused && paused) {
      _lastSpeed = _speed;
      setSpeed(0.00000001);
    } else if (_paused && !paused) {
      setSpeed(_lastSpeed);
    }
    _paused = paused;
  }

  void setWorldSize(double worldWidth, double worldHeight) {
    this.worldWidth = worldWidth;
    this.worldHeight = worldHeight;
    phasetida.setWorldSize(width: worldWidth, height: worldHeight);
  }
}

class _Painter extends CustomPainter {
  final _Viewport viewport = _Viewport(1920.0, 1080.0);

  late final ui.Paint _linePainter;
  late final ui.Paint _backgroundPainter;
  late final ui.Paint _clickPaintEnabled;
  late final ui.Paint _clickPaintDisabled;
  late final ui.Paint _noteAtlasPaint;
  late final ui.Paint _clickAtlasPaint;
  late final ui.Paint _splashAtlasPaint;
  late final ui.Paint _blockAreaDisablePaint;
  late final ui.Paint _blockReadyPaint;
  late final ui.Paint _blockAreaActivePaint;
  late final ui.Paint _pointPaint;

  final int _whiteArgb = Color.fromARGB(255, 255, 255, 255).toARGB32();
  final int _perfectArgb = Color.fromARGB(255, 255, 254, 183).toARGB32();
  final int _goodArgb = Color.fromARGB(255, 168, 239, 246).toARGB32();
  final int _blockAreaStokeArgb = Color.fromARGB(188, 233, 172, 172).toARGB32();
  final int _lineArgb = Color.fromARGB(255, 255, 254, 183).toARGB32();

  final PainterController controller;

  _Painter({required this.controller}) {
    _linePainter = ui.Paint();
    _backgroundPainter = ui.Paint()
      ..style = PaintingStyle.fill
      ..color = Color.fromARGB(255, 0, 0, 0);
    _clickPaintEnabled = ui.Paint()
      ..color = Color.fromARGB(128, 255, 255, 255)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    _clickPaintDisabled = ui.Paint()
      ..color = Color.fromARGB(128, 217, 69, 69)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    _noteAtlasPaint = ui.Paint()..shader = controller.noteAtlas.shader;
    _clickAtlasPaint = ui.Paint()..shader = controller.clickAtlas.shader;
    _splashAtlasPaint = ui.Paint()..shader = controller.splashAtlas.shader;
    _blockAreaActivePaint = ui.Paint()..color = Color.fromARGB(150, 255, 0, 0);
    _blockAreaDisablePaint = ui.Paint()
      ..color = Color.fromARGB(100, 213, 99, 99);
    _blockReadyPaint = ui.Paint()..color = Color.fromARGB(128, 213, 99, 99);
    _pointPaint = ui.Paint();
  }

  @override
  void paint(Canvas canvas, Size size) {
    viewport.worldWidth = controller.worldWidth;
    viewport.worldHeight = controller.worldHeight;
    viewport.update(size.width, size.height);
    final now = DateTime.timestamp().millisecondsSinceEpoch / 1000.0;
    final time =
        (controller._lastChangeSpeedTime +
            (now - controller._startTime) * controller._speed) -
        controller.offset;
    final deltaTime = max(time - controller._lastTime, 0.0);
    final buffer = phasetida.tickLines(
      timeInSecond: time,
      deltaTimeInSecond: deltaTime,
      auto: controller._auto,
      ignoreBlockArea: controller._ignoreBlockArea,
    );
    controller._lastTime = time;

    final (pw, ph) = viewport.project(
      controller.worldWidth,
      controller.worldHeight,
    );
    canvas.drawRect(Rect.fromLTWH(0, 0, pw, ph), _backgroundPainter);
    canvas.clipRect(Rect.fromLTWH(0, 0, pw, ph));

    _linePainter.strokeWidth = viewport.projectSize(10.0);
    final noteScale = viewport.projectSize(
      controller.globalScale * controller._noteScale,
    );
    final clickScale = viewport.projectSize(
      controller.clickScale * controller.globalScale,
    );
    final splashScale = viewport.projectSize(
      controller.splashScale * controller.globalScale,
    );

    final data = ByteData.sublistView(buffer.inner);
    var offset = 0;
    final renderTypeByteCounts = List<int>.filled(renderTypes.length, 0);
    final noteBatch = _SpriteBatch();
    final clickBatch = _SpriteBatch();
    final splashBatch = _SpriteBatch();
    final blockAreaBatch = _VertexesBatch();
    final lines = <_Line>[];
    final blockAreaStokeLines = <_Line>[];
    final touches = <(Offset, bool)>[];
    final blockAreaPoints = <_BlockAreaIndexPoint>[];
    while (true) {
      final renderType = data.getUint8(offset);
      offset += 1;
      if (renderType == 0) {
        break;
      }
      final recordStartOffset = offset - 1;
      switch (renderType) {
        case 1: // Line
          final x1 = data.getFloat32(offset, Endian.little);
          final y1 = data.getFloat32(offset + 4, Endian.little);
          final x2 = data.getFloat32(offset + 8, Endian.little);
          final y2 = data.getFloat32(offset + 12, Endian.little);
          final alpha = data.getFloat32(offset + 16, Endian.little);
          offset += 20;
          final (px1, py1) = viewport.project(x1, y1);
          final (px2, py2) = viewport.project(x2, y2);
          lines.add(
            _Line(
              px1,
              py1,
              px2,
              py2,
              (_lineArgb & 0x00ffffff) |
                  (((alpha * 255.0).toInt().clamp(0, 255) & 0xff) << 24),
              viewport.projectSize(10.0),
            ),
          );
        case 2: // Note
          final noteType = data.getUint8(offset);
          final x = data.getFloat32(offset + 1, Endian.little);
          final y = data.getFloat32(offset + 5, Endian.little);
          final rotate = data.getFloat32(offset + 9, Endian.little);
          final height = data.getFloat32(offset + 13, Endian.little);
          final highlight = data.getUint8(offset + 17);
          offset += 18;
          final isHighlight = highlight != 0 && controller._showHighlight;
          final rect = _noteRect(noteType, isHighlight);
          final (px, py) = viewport.project(x, y);
          final verticalScale = noteType != 6
              ? noteScale
              : viewport.projectSize(height) / rect.height;
          noteBatch.addQuad(
            rect,
            px,
            py,
            rotate / 360.0 * pi * 2.0,
            noteScale,
            verticalScale,
            _whiteArgb,
          );
        case 3: // Clicks
          final x = data.getFloat32(offset, Endian.little);
          final y = data.getFloat32(offset + 4, Endian.little);
          final frame = data.getUint8(offset + 8);
          final tintType = data.getUint8(offset + 9);
          offset += 10;
          final (px, py) = viewport.project(x, y);
          clickBatch.addQuad(
            controller.clickAtlas.rects[frame],
            px,
            py,
            0,
            clickScale,
            clickScale,
            tintType == 0 ? _perfectArgb : _goodArgb,
          );
        case 4: // Touches
          final x = data.getFloat32(offset, Endian.little);
          final y = data.getFloat32(offset + 4, Endian.little);
          final disabled = data.getUint8(offset + 8);
          offset += 9;
          final (px, py) = viewport.project(x, y);
          touches.add((Offset(px, py), disabled != 0));
        case 5: // Combo
          final combo = data.getUint32(offset, Endian.little);
          final maxCombo = data.getUint32(offset + 4, Endian.little);
          final score = data.getFloat32(offset + 8, Endian.little);
          final accurate = data.getFloat32(offset + 12, Endian.little);
          offset += 16;
          controller.logCombo = combo;
          controller.logMaxCombo = maxCombo;
          controller.logScore = score;
          controller.logAccurate = accurate;
        case 6: // Splash
          final x = data.getFloat32(offset, Endian.little);
          final y = data.getFloat32(offset + 4, Endian.little);
          final frame = data.getUint8(offset + 8);
          final tintType = data.getUint8(offset + 9);
          offset += 10;
          final (px, py) = viewport.project(x, y);
          splashBatch.addQuad(
            controller.splashAtlas.rects[frame],
            px,
            py,
            0,
            splashScale,
            splashScale,
            tintType == 0 ? _perfectArgb : _goodArgb,
          );
        case 7: // Sounds
          final tapSound = data.getUint8(offset);
          final dragSound = data.getUint8(offset + 1);
          final flickSound = data.getUint8(offset + 2);
          offset += 3;
          controller.soundTick(tapSound, dragSound, flickSound);
        case 8: // Block area vertexes
          final timeState = data.getInt8(offset);
          final vertexLen = data.getUint32(offset + 1, Endian.little);
          final vertexIndexLen = data.getUint32(offset + 5, Endian.little);
          final readyProgress = data.getFloat32(offset + 9, Endian.little);
          offset += 13;
          final alignFillOffset = (4 - offset % 4) % 4;
          offset += alignFillOffset;
          final vertexes = Float32List.view(
            data.buffer,
            offset,
            (vertexLen / 4).toInt(),
          );
          offset += vertexLen;
          final vertexIndex = Uint16List.view(
            data.buffer,
            offset,
            (vertexIndexLen / 2).toInt(),
          );
          offset += vertexIndexLen;
          final paint = switch (timeState) {
            1 => _blockAreaDisablePaint,
            2 =>
              _blockReadyPaint
                ..color = Color.fromARGB(
                  ((_blockAreaDisablePaint.color.a * 255.0 +
                          100.0 * readyProgress)
                      .toInt()),
                  ((_blockAreaDisablePaint.color.r * 255.0 +
                              150.0 * readyProgress)
                          .toInt())
                      .clamp(0, 255),
                  ((_blockAreaDisablePaint.color.g * 255.0 +
                              100.0 * readyProgress)
                          .toInt())
                      .clamp(0, 255),
                  ((_blockAreaDisablePaint.color.b * 255.0 +
                              100.0 * readyProgress)
                          .toInt())
                      .clamp(0, 255),
                ),
            _ /*3*/ => _blockAreaActivePaint,
          };
          blockAreaBatch.addVertexes(
            viewport.projectVertexes(vertexes),
            vertexIndex,
            paint.color.toARGB32(),
            paint,
          );
        case 9: // Block area strokes
          final stokeWidth = data.getFloat32(offset, Endian.little);
          final positionLen = data.getUint32(offset + 4, Endian.little);
          offset += 8;
          final alignFillOffset = (4 - offset % 4) % 4;
          offset += alignFillOffset;
          final vertexes = Float32List.view(
            data.buffer,
            offset,
            (positionLen / 4).toInt(),
          );
          for (final (i, _) in vertexes.indexed.skip(2)) {
            if (i.isOdd) {
              continue;
            }
            blockAreaStokeLines.add(
              _Line(
                viewport.projectSize(vertexes[i - 2]),
                viewport.projectSize(vertexes[i - 1]),
                viewport.projectSize(vertexes[i]),
                viewport.projectSize(vertexes[i + 1]),
                _blockAreaStokeArgb,
                viewport.projectSize(stokeWidth * 1.0),
              ),
            );
          }
          offset += positionLen;
        case 10: // Block area debug
          final blockAreaIndex = data.getUint32(offset, Endian.little);
          final blockAreaX = data.getFloat32(offset + 4, Endian.little);
          final blockAreaY = data.getFloat32(offset + 8, Endian.little);
          offset += 12;
          if (controller._blockAreaDebug) {
            final (x, y) = viewport.project(blockAreaX, blockAreaY);
            blockAreaPoints.add(_BlockAreaIndexPoint(x, y, blockAreaIndex));
          }
        default:
          throw Exception(
            "phasetida: unknown rendType: $renderType at $offset",
          );
      }
      renderTypeByteCounts[renderTypes.indexWhere(
            (it) => it.$1.contains(renderType),
          )] +=
          offset - recordStartOffset;
      controller.logBufferUsage = offset;
      controller.logTime = time;
    }
    renderTypeByteCounts[renderTypes.indexWhere((it) => it.$1.contains(0))] =
        phasetida.getBufferSize().toInt() - offset;
    controller.logRenderTypeByteCounts = renderTypeByteCounts;
    controller.logBufferUsage = offset;
    controller.logTime = time;
    _drawLines(canvas, lines);
    _drawSpriteBatch(canvas, noteBatch, _noteAtlasPaint);
    _drawSpriteBatch(canvas, clickBatch, _clickAtlasPaint);
    _drawSpriteBatch(canvas, splashBatch, _splashAtlasPaint);
    _drawVertexBatch(canvas, blockAreaBatch);
    _drawLines(canvas, blockAreaStokeLines);
    _drawPoints(canvas, blockAreaPoints);
    for (final (touch, disabled) in touches) {
      canvas.drawCircle(
        touch,
        75,
        disabled ? _clickPaintDisabled : _clickPaintEnabled,
      );
    }
  }

  Rect _noteRect(int noteType, bool highlight) {
    final rects = controller.noteAtlas.rects;
    return switch (noteType) {
      1 => highlight ? rects[_kTapHighlight] : rects[_kTap],
      2 => highlight ? rects[_kDragHighlight] : rects[_kDrag],
      4 => highlight ? rects[_kFlickHighlight] : rects[_kFlick],
      5 => highlight ? rects[_kHoldHeadHighlight] : rects[_kHoldHead],
      6 => highlight ? rects[_kHoldBodyHighlight] : rects[_kHoldBody],
      7 => rects[_kHoldEnd],
      _ => throw Exception("phasetida: unknown noteType: $noteType"),
    };
  }

  void _drawPoints(Canvas canvas, List<_BlockAreaIndexPoint> points) {
    for (final point in points) {
      _pointPaint.color = Color.fromARGB(
        255,
        (point.index & 0xFF0000) >> 16,
        (point.index & 0x00FF00) >> 8,
        point.index & 0x0000FF,
      );
      canvas.drawCircle(Offset(point.x, point.y), 8, _pointPaint);
    }
  }

  void _drawLines(Canvas canvas, List<_Line> lines) {
    for (final line in lines) {
      _linePainter
        ..color = Color(line.color)
        ..strokeWidth = line.stokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawLine(
        Offset(line.x1, line.y1),
        Offset(line.x2, line.y2),
        _linePainter,
      );
    }
  }

  void _drawVertexBatch(Canvas canvas, _VertexesBatch batch) {
    if (batch.isEmpty) {
      return;
    }
    for (final vertAndPaint in batch.toVertices().indexed) {
      canvas.drawVertices(
        vertAndPaint.$2,
        BlendMode.modulate,
        batch.paints[vertAndPaint.$1],
      );
    }
  }

  void _drawSpriteBatch(Canvas canvas, _SpriteBatch batch, ui.Paint paint) {
    if (batch.isEmpty) {
      return;
    }
    canvas.drawVertices(batch.toVertices(), BlendMode.modulate, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _BlockAreaIndexPoint {
  final double x;
  final double y;
  final int index;

  const _BlockAreaIndexPoint(this.x, this.y, this.index);
}

class _Line {
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final int color;
  final double stokeWidth;

  const _Line(this.x1, this.y1, this.x2, this.y2, this.color, this.stokeWidth);
}

class _VertexesBatch {
  final List<List<double>> positions = <List<double>>[];
  final List<List<int>> colors = <List<int>>[];
  final List<List<int>> indices = <List<int>>[];
  final List<ui.Paint> paints = <ui.Paint>[];
  int index = 0;

  bool get isEmpty => index == 0;

  void addVertexes(
    Float32List vertexes,
    Uint16List index,
    int color,
    ui.Paint paint,
  ) {
    positions.add(vertexes);
    indices.add(index);
    colors.add(
      Iterable.generate((vertexes.length / 2).toInt(), (_) => color).toList(),
    );
    paints.add(paint);
    this.index += 1;
  }

  List<ui.Vertices> toVertices() {
    return Iterable.generate(
      index,
      (i) => ui.Vertices.raw(
        ui.VertexMode.triangles,
        Float32List.fromList(positions[i]),
        colors: Int32List.fromList(colors[i]),
        indices: Uint16List.fromList(indices[i]),
      ),
    ).toList();
  }
}

class _SpriteBatch {
  final List<double> positions = <double>[];
  final List<double> texCoords = <double>[];
  final List<int> colors = <int>[];
  final List<int> indices = <int>[];

  bool get isEmpty => positions.isEmpty;

  void addQuad(
    Rect rect,
    double cx,
    double cy,
    double rotation,
    double scaleX,
    double scaleY,
    int color,
  ) {
    final cosR = cos(rotation);
    final sinR = sin(rotation);
    final scaledHalfWidth = scaleX * rect.width / 2.0;
    final scaledHalfHeight = scaleY * rect.height / 2.0;
    final base = positions.length ~/ 2;

    _addVertex(
      cx - cosR * scaledHalfWidth + sinR * scaledHalfHeight,
      cy - sinR * scaledHalfWidth - cosR * scaledHalfHeight,
      rect.left,
      rect.top,
      color,
    );
    _addVertex(
      cx + cosR * scaledHalfWidth + sinR * scaledHalfHeight,
      cy + sinR * scaledHalfWidth - cosR * scaledHalfHeight,
      rect.right,
      rect.top,
      color,
    );
    _addVertex(
      cx + cosR * scaledHalfWidth - sinR * scaledHalfHeight,
      cy + sinR * scaledHalfWidth + cosR * scaledHalfHeight,
      rect.right,
      rect.bottom,
      color,
    );
    _addVertex(
      cx - cosR * scaledHalfWidth - sinR * scaledHalfHeight,
      cy - sinR * scaledHalfWidth + cosR * scaledHalfHeight,
      rect.left,
      rect.bottom,
      color,
    );

    indices
      ..add(base)
      ..add(base + 1)
      ..add(base + 2)
      ..add(base)
      ..add(base + 2)
      ..add(base + 3);
  }

  void _addVertex(double x, double y, double u, double v, int color) {
    positions
      ..add(x)
      ..add(y);
    texCoords
      ..add(u)
      ..add(v);
    colors.add(color);
  }

  ui.Vertices toVertices() {
    return ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.fromList(positions),
      colors: Int32List.fromList(colors),
      textureCoordinates: texCoords.isEmpty
          ? null
          : Float32List.fromList(texCoords),
      indices: Uint16List.fromList(indices),
    );
  }
}

class _Viewport {
  double worldWidth;
  double worldHeight;
  double scale = 0.0;

  _Viewport(this.worldWidth, this.worldHeight);

  void update(double innerWidth, double innerHeight) {
    scale = min(innerWidth / worldWidth, innerHeight / worldHeight);
  }

  (double, double) project(double worldX, double worldY) =>
      (worldX * scale, worldY * scale);

  (double, double) unProject(double absoluteX, double absoluteY) =>
      (absoluteX / scale, absoluteY / scale);

  double projectSize(double worldSize) => worldSize * scale;

  double unProjectSize(double absoluteSize) => absoluteSize / scale;

  Float32List projectVertexes(Float32List vertexes) =>
      Float32List.fromList(vertexes.map((it) => it * scale).toList());
}
