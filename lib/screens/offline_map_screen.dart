import 'package:flutter/material.dart';

import '../models/offline_trail_map.dart';
import '../models/trail.dart';
import '../services/offline_map_service.dart';

class OfflineMapScreen extends StatefulWidget {
  final Trail trail;

  const OfflineMapScreen({super.key, required this.trail});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen> {
  final _mapService = OfflineMapService();

  OfflineTrailMap? _trailMap;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMap();
  }

  Future<void> _loadMap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final map = await _mapService.getMapForTrail(widget.trail.name);

      if (!mounted) return;

      setState(() {
        _trailMap = map;
      });

      debugPrint('Offline map loaded: ${map?.trailName ?? "Not available"}');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load the offline map.';
      });

      debugPrint('Offline map error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final trail = widget.trail;
    final map = _trailMap;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Trail Map')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _loadMap,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    trail.name,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (map == null)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(Icons.map_outlined, size: 55),
                            SizedBox(height: 12),
                            Text(
                              'No offline map available',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'This trail is not included '
                              'in the bundled map pack.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.wifi_off, color: Colors.green),
                        title: Text('Available offline'),
                        subtitle: Text('No internet connection required'),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Illustrative Trail Map',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: 320,
                        width: double.infinity,
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 3,
                          child: CustomPaint(
                            painter: TrailMapPainter(trailMap: map),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Pinch to zoom and drag to explore.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 16),

                    const Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        MapLegendItem(
                          color: Color(0xFF1B4332),
                          label: 'Trail route',
                        ),
                        MapLegendItem(color: Colors.green, label: 'Start'),
                        MapLegendItem(color: Colors.red, label: 'Finish'),
                        MapLegendItem(
                          color: Color(0xFF795548),
                          label: 'Point of interest',
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Text(map.description),

                    const SizedBox(height: 20),

                    const Text(
                      'Points of Interest',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    ...map.pointsOfInterest.map(
                      (point) => Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.place,
                            color: Color(0xFF795548),
                          ),
                          title: Text(point.name),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  const Text(
                    'Trail Information',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.route),
                          title: const Text('Distance'),
                          trailing: Text(
                            '${trail.distance.toStringAsFixed(1)} mi',
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.terrain),
                          title: const Text('Difficulty'),
                          trailing: Text(trail.difficulty),
                        ),
                        ListTile(
                          leading: const Icon(Icons.timer),
                          title: const Text('Estimated time'),
                          trailing: Text('${trail.estimatedMinutes} min'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.landscape),
                          title: const Text('Terrain'),
                          trailing: Text(trail.terrain),
                        ),
                        ListTile(
                          leading: const Icon(Icons.cloud),
                          title: const Text('Saved condition'),
                          trailing: Text(trail.condition),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Card(
                    color: Color(0xFFFFF3CD),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Demonstration map only. '
                        'Routes and landmarks are illustrative '
                        'and are not geographically verified. '
                        'Do not use this map for real-world '
                        'navigation.',
                        style: TextStyle(color: Color(0xFF795548)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class MapLegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const MapLegendItem({super.key, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class TrailMapPainter extends CustomPainter {
  final OfflineTrailMap trailMap;

  TrailMapPainter({required this.trailMap});

  Offset _scalePoint(Offset point, Size size) {
    const padding = 25.0;

    return Offset(
      padding + point.dx * (size.width - padding * 2),
      padding + point.dy * (size.height - padding * 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()..color = const Color(0xFFE3EBDD);

    canvas.drawRect(Offset.zero & size, backgroundPaint);

    // Decorative terrain contours.
    final contourPaint = Paint()
      ..color = const Color(0xFFA6B89A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int i = 1; i <= 6; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.55, size.height * 0.45),
          width: i * size.width * 0.15,
          height: i * size.height * 0.12,
        ),
        contourPaint,
      );
    }

    if (trailMap.route.isEmpty) return;

    final routePath = Path();

    final first = _scalePoint(trailMap.route.first, size);

    routePath.moveTo(first.dx, first.dy);

    for (final point in trailMap.route.skip(1)) {
      final scaled = _scalePoint(point, size);

      routePath.lineTo(scaled.dx, scaled.dy);
    }

    final outlinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(routePath, outlinePaint);

    final routePaint = Paint()
      ..color = const Color(0xFF1B4332)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(routePath, routePaint);

    // Draw points of interest.
    for (final point in trailMap.pointsOfInterest) {
      final position = _scalePoint(Offset(point.x, point.y), size);

      _drawMarker(canvas, position, const Color(0xFF795548), 5);
    }

    final last = _scalePoint(trailMap.route.last, size);

    final isLoop = (first - last).distance < 2;

    if (isLoop) {
      _drawMarker(canvas, first, Colors.red, 10);
      _drawMarker(canvas, first, Colors.green, 6);
    } else {
      _drawMarker(canvas, first, Colors.green, 8);
      _drawMarker(canvas, last, Colors.red, 8);
    }
  }

  void _drawMarker(Canvas canvas, Offset position, Color color, double radius) {
    canvas.drawCircle(position, radius + 2, Paint()..color = Colors.white);

    canvas.drawCircle(position, radius, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant TrailMapPainter oldDelegate) {
    return oldDelegate.trailMap != trailMap;
  }
}
