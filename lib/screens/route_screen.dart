import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/restaurant.dart';
import '../services/routing_service.dart';

class RouteScreen extends StatefulWidget {
  final Restaurant restaurant;
  final double userLat;
  final double userLng;

  const RouteScreen({
    super.key,
    required this.restaurant,
    required this.userLat,
    required this.userLng,
  });

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  final RoutingService _routingService = RoutingService();
  final MapController _mapController = MapController();

  List<LatLng>? _routePoints;
  List<RouteStep>? _steps;
  double? _routeDistanceKm;
  bool _loading = true;
  bool _navigating = false; // Đang dẫn đường
  String _selectedMode = 'motorbike';

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    setState(() => _loading = true);

    final result = await _routingService.getRoute(
      start: LatLng(widget.userLat, widget.userLng),
      end: LatLng(widget.restaurant.latitude, widget.restaurant.longitude),
    );

    if (result != null && mounted) {
      setState(() {
        _routePoints = result['points'] as List<LatLng>;
        _routeDistanceKm = (result['distance'] as double) / 1000;
        _steps = result['steps'] as List<RouteStep>;
        _loading = false;
      });
    } else if (mounted) {
      setState(() => _loading = false);
    }
  }

  int _getTimeMinutes(double km, String mode) {
    final speed = mode == 'car' ? 30.0 : 20.0;
    return (km / speed * 60).round();
  }

  String _formatTime(int minutes) {
    if (minutes < 60) return '$minutes phút';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m > 0 ? '$h giờ $m phút' : '$h giờ';
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).toStringAsFixed(0)} m';
    return '${km.toStringAsFixed(1)} km';
  }

  TimeOfDay _arrivalTime(int minutes) {
    final now = DateTime.now().add(Duration(minutes: minutes));
    return TimeOfDay(hour: now.hour, minute: now.minute);
  }

  IconData _getManeuverIcon(String maneuver) {
    if (maneuver.contains('left')) return Icons.turn_left;
    if (maneuver.contains('right')) return Icons.turn_right;
    if (maneuver.contains('straight')) return Icons.straight;
    if (maneuver.contains('uturn')) return Icons.u_turn_left;
    if (maneuver.contains('roundabout') || maneuver.contains('rotary')) {
      return Icons.roundabout_left;
    }
    if (maneuver.contains('depart')) return Icons.trip_origin;
    if (maneuver.contains('arrive')) return Icons.flag;
    return Icons.arrow_upward;
  }

  @override
  Widget build(BuildContext context) {
    final Color routeColor = const Color(0xFF4285F4);

    return Scaffold(
      body: Stack(
        children: [
          // Bản đồ toàn màn hình
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(
                (widget.userLat + widget.restaurant.latitude) / 2,
                (widget.userLng + widget.restaurant.longitude) / 2,
              ),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.nhatrang',
              ),

              // Đường đi
              if (_routePoints != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints!,
                      color: Colors.white,
                      strokeWidth: 8,
                    ),
                    Polyline(
                      points: _routePoints!,
                      color: routeColor,
                      strokeWidth: 5,
                    ),
                  ],
                ),

              // Markers
              MarkerLayer(
                markers: [
                  // Vị trí người dùng
                  Marker(
                    point: LatLng(widget.userLat, widget.userLng),
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: routeColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.3),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Vị trí quán ăn
                  Marker(
                    point: LatLng(widget.restaurant.latitude, widget.restaurant.longitude),
                    width: 40,
                    height: 50,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_on, color: Colors.red, size: 40),
                      ],
                    ),
                  ),
                  // Label thời gian
                  if (_routePoints != null && _routeDistanceKm != null)
                    Marker(
                      point: _routePoints![_routePoints!.length ~/ 2],
                      width: 90,
                      height: 32,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: routeColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
                        ),
                        child: Text(
                          _formatTime(_getTimeMinutes(_routeDistanceKm!, _selectedMode)),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Loading
          if (_loading)
            Container(
              color: Colors.white.withValues(alpha: 0.7),
              child: const Center(child: CircularProgressIndicator()),
            ),

          // Header
          if (!_navigating)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(8, MediaQuery.of(context).padding.top + 4, 8, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10, height: 10,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4285F4),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text('Vị trí của bạn',
                                    style: TextStyle(fontSize: 14),
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Column(
                              children: List.generate(3, (_) => Container(
                                width: 2, height: 4,
                                margin: const EdgeInsets.symmetric(vertical: 1),
                                color: Colors.grey[400],
                              )),
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 10, height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(widget.restaurant.address,
                                    style: const TextStyle(fontSize: 14),
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),

          // Navigation mode header
          if (_navigating && _steps != null && _steps!.isNotEmpty)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 16),
                decoration: const BoxDecoration(
                  color: Color(0xFF1A73E8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getManeuverIcon(_steps!.first.maneuver),
                      color: Colors.white,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _steps!.first.distanceFormatted,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _steps!.first.instruction,
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() => _navigating = false),
                    ),
                  ],
                ),
              ),
            ),

          // Nút zoom
          Positioned(
            right: 16,
            bottom: _navigating ? 16 : 260,
            child: Column(
              children: [
                _zoomButton(Icons.add, () {
                  _mapController.move(
                      _mapController.camera.center, _mapController.camera.zoom + 1);
                }),
                const SizedBox(height: 8),
                _zoomButton(Icons.remove, () {
                  _mapController.move(
                      _mapController.camera.center, _mapController.camera.zoom - 1);
                }),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'center_route',
                  backgroundColor: Colors.white,
                  onPressed: () {
                    _mapController.move(
                      LatLng(
                        (widget.userLat + widget.restaurant.latitude) / 2,
                        (widget.userLng + widget.restaurant.longitude) / 2,
                      ),
                      13.5,
                    );
                  },
                  child: const Icon(Icons.center_focus_strong, color: Color(0xFF4285F4)),
                ),
              ],
            ),
          ),

          // Bottom panel — overview mode
          if (!_navigating)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(top: 10),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.restaurant.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          _vehicleTab(icon: Icons.directions_car, label: 'Xe hơi', mode: 'car'),
                          const SizedBox(width: 10),
                          _vehicleTab(icon: Icons.two_wheeler, label: 'Xe máy', mode: 'motorbike'),
                        ],
                      ),
                    ),
                    if (_routeDistanceKm != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: _buildRouteInfo(),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4285F4),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () {
                            setState(() => _navigating = true);
                            // Zoom vào vị trí người dùng
                            _mapController.move(LatLng(widget.userLat, widget.userLng), 16);
                          },
                          icon: const Icon(Icons.navigation),
                          label: const Text('Bắt đầu',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(context).padding.bottom),
                  ],
                ),
              ),
            ),

          // Navigation steps panel
          if (_navigating && _steps != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle bar
                    Container(
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(top: 10),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Tổng quan
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: [
                          if (_routeDistanceKm != null) ...[
                            Text(
                              _formatTime(_getTimeMinutes(_routeDistanceKm!, _selectedMode)),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A73E8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _formatDistance(_routeDistanceKm!),
                              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                            ),
                          ],
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => setState(() => _navigating = false),
                            icon: const Icon(Icons.map, size: 18),
                            label: const Text('Tổng quan'),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 1),

                    // Danh sách chỉ dẫn
                    Flexible(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        shrinkWrap: true,
                        itemCount: _steps!.length,
                        separatorBuilder: (_, index) => const Divider(height: 1, indent: 56),
                        itemBuilder: (context, index) {
                          final step = _steps![index];
                          final isFirst = index == 0;
                          final isLast = index == _steps!.length - 1;

                          return ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isFirst
                                    ? const Color(0xFF4285F4)
                                    : isLast
                                        ? Colors.red
                                        : Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                _getManeuverIcon(step.maneuver),
                                color: (isFirst || isLast) ? Colors.white : Colors.grey[700],
                                size: 22,
                              ),
                            ),
                            title: Text(
                              step.instruction,
                              style: TextStyle(
                                fontWeight: (isFirst || isLast)
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: step.distance > 0
                                ? Text(
                                    step.distanceFormatted,
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  )
                                : null,
                            dense: true,
                            onTap: () {
                              // Zoom đến bước này
                              _mapController.move(step.location, 17);
                            },
                          );
                        },
                      ),
                    ),

                    // Nút kết thúc
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 8),
                      child: SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                          ),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: const Text('Kết thúc dẫn đường'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRouteInfo() {
    final minutes = _getTimeMinutes(_routeDistanceKm!, _selectedMode);
    final arrival = _arrivalTime(minutes);
    final arrivalStr =
        '${arrival.hour.toString().padLeft(2, '0')}:${arrival.minute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatTime(minutes),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A73E8),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Đến nơi lúc $arrivalStr · Tuyến đường nhanh nhất',
          style: TextStyle(fontSize: 13, color: Colors.grey[700]),
        ),
        const SizedBox(height: 2),
        Text(
          _formatDistance(_routeDistanceKm!),
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _vehicleTab({required IconData icon, required String label, required String mode}) {
    final isSelected = _selectedMode == mode;
    final minutes = _routeDistanceKm != null ? _getTimeMinutes(_routeDistanceKm!, mode) : 0;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedMode = mode),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFE8F0FE) : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFF4285F4) : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20,
                  color: isSelected ? const Color(0xFF4285F4) : Colors.grey[600]),
              const SizedBox(width: 6),
              Text(
                _routeDistanceKm != null ? _formatTime(minutes) : label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? const Color(0xFF4285F4) : Colors.grey[700],
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _zoomButton(IconData icon, VoidCallback onPressed) {
    return FloatingActionButton.small(
      heroTag: icon.toString(),
      backgroundColor: Colors.white,
      onPressed: onPressed,
      child: Icon(icon, color: Colors.grey[700]),
    );
  }
}
