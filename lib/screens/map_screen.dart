import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:nhatrang/cubits/restaurant_cubit.dart';
import 'package:nhatrang/models/restaurant.dart';
import 'package:nhatrang/screens/restaurant_detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LatLng _nhaTrangCenter = const LatLng(12.238791, 109.196749);
  final MapController _mapController = MapController();
  LatLng? _userLocation;

  // Filter values
  double? _filterMaxDistance;
  double? _filterMinRating;
  bool _filterOpenNow = false;

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _userLocation = _nhaTrangCenter);
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        setState(() => _userLocation = _nhaTrangCenter);
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      setState(() {
        _userLocation = LatLng(position.latitude, position.longitude);
      });
    } catch (e) {
      setState(() => _userLocation = _nhaTrangCenter);
    }
  }

  double _distanceTo(Restaurant r) {
    if (_userLocation == null) return 0;
    return Geolocator.distanceBetween(
          _userLocation!.latitude,
          _userLocation!.longitude,
          r.latitude,
          r.longitude,
        ) /
        1000; // km
  }

  bool _isOpenNow(Restaurant r) {
    final now = TimeOfDay.now();
    try {
      final openParts = r.openTime.split(':');
      final closeParts = r.closeTime.split(':');
      final openMin = int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
      final closeMin = int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
      final currentMin = now.hour * 60 + now.minute;
      return currentMin >= openMin && currentMin <= closeMin;
    } catch (_) {
      return true;
    }
  }

  List<Restaurant> _applyFilters(List<Restaurant> all) {
    return all.where((r) {
      if (_filterMaxDistance != null && _distanceTo(r) > _filterMaxDistance!) return false;
      if (_filterMinRating != null && r.rating < _filterMinRating!) return false;
      if (_filterOpenNow && !_isOpenNow(r)) return false;
      return true;
    }).toList();
  }

  void _showFilterSheet(BuildContext context, List<Restaurant> allRestaurants) {
    double? tempMaxDist = _filterMaxDistance;
    double? tempMinRating = _filterMinRating;
    bool tempOpenNow = _filterOpenNow;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bộ lọc nâng cao',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempMaxDist = null;
                            tempMinRating = null;
                            tempOpenNow = false;
                          });
                        },
                        child: const Text('Đặt lại', style: TextStyle(color: Colors.grey)),
                      ),
                    ],
                  ),
                  const Divider(),

                  // Khoảng cách
                  const Text('Khoảng cách tối đa:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Wrap(
                    spacing: 8,
                    children: [0.5, 1.0, 2.0, 5.0, 10.0].map((d) {
                      final selected = tempMaxDist == d;
                      return ChoiceChip(
                        label: Text(d < 1 ? '${(d * 1000).toInt()}m' : '${d.toInt()}km'),
                        selected: selected,
                        selectedColor: const Color(0xFFFF6B35),
                        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
                        onSelected: (_) =>
                            setSheetState(() => tempMaxDist = selected ? null : d),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // Đánh giá
                  const Text('Đánh giá tối thiểu:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Wrap(
                    spacing: 8,
                    children: [3.0, 3.5, 4.0, 4.5].map((r) {
                      final selected = tempMinRating == r;
                      return ChoiceChip(
                        label: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('$r'),
                          const Icon(Icons.star, size: 14, color: Colors.amber),
                        ]),
                        selected: selected,
                        selectedColor: const Color(0xFFFF6B35),
                        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
                        onSelected: (_) =>
                            setSheetState(() => tempMinRating = selected ? null : r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // Đang mở cửa
                  SwitchListTile(
                    title: const Text('Đang mở cửa',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    value: tempOpenNow,
                    activeThumbColor: const Color(0xFFFF6B35),
                    activeTrackColor: const Color(0xFFFF6B35).withValues(alpha: 0.5),
                    onChanged: (v) => setSheetState(() => tempOpenNow = v),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B35),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _filterMaxDistance = tempMaxDist;
                          _filterMinRating = tempMinRating;
                          _filterOpenNow = tempOpenNow;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Áp dụng',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bản đồ Nha Trang')),
      body: BlocBuilder<RestaurantCubit, RestaurantState>(
        builder: (context, state) {
          final List<Restaurant> allRestaurants =
              state is RestaurantLoaded ? state.restaurants : [];
          final List<Restaurant> filtered = _applyFilters(allRestaurants);

          final List<Marker> markers = filtered.map<Marker>((restaurant) {
            final dist = _distanceTo(restaurant);
            return Marker(
              point: LatLng(restaurant.latitude, restaurant.longitude),
              width: 70,
              height: 70,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RestaurantDetailScreen(
                        restaurant: restaurant,
                        userLat: _userLocation?.latitude,
                        userLng: _userLocation?.longitude,
                      ),
                    ),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 3)
                        ],
                      ),
                      child: Text(
                        dist > 0 ? '${dist.toStringAsFixed(1)}km' : '',
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Icon(Icons.location_on, color: Colors.red, size: 32),
                  ],
                ),
              ),
            );
          }).toList();

          // Marker vị trí người dùng
          if (_userLocation != null) {
            markers.add(
              Marker(
                point: _userLocation!,
                width: 40,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.blue.withValues(alpha: 0.4), blurRadius: 8)
                    ],
                  ),
                  child: const Icon(Icons.my_location, color: Colors.white, size: 18),
                ),
              ),
            );
          }

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _userLocation ?? _nhaTrangCenter,
                  initialZoom: 13.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.nhatrang',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),

              if (state is RestaurantLoading)
                const Center(child: CircularProgressIndicator()),

              // Thanh tìm kiếm + lọc
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Tìm quán ăn, món ăn...',
                      prefixIcon: const Icon(Icons.search, color: Color(0xFFFF6B35)),
                      suffixIcon: Stack(
                        alignment: Alignment.center,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.tune,
                              color: (_filterMaxDistance != null ||
                                      _filterMinRating != null ||
                                      _filterOpenNow)
                                  ? const Color(0xFFFF6B35)
                                  : Colors.grey,
                            ),
                            onPressed: () => _showFilterSheet(context, allRestaurants),
                          ),
                          if (_filterMaxDistance != null ||
                              _filterMinRating != null ||
                              _filterOpenNow)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                    color: Color(0xFFFF6B35), shape: BoxShape.circle),
                              ),
                            ),
                        ],
                      ),
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    onChanged: (value) {
                      context.read<RestaurantCubit>().filterRestaurants(value);
                    },
                  ),
                ),
              ),

              // Nút zoom in/out + vị trí hiện tại
              Positioned(
                bottom: 20,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'zoom_in',
                      backgroundColor: Colors.white,
                      onPressed: () {
                        final zoom = _mapController.camera.zoom + 1;
                        _mapController.move(_mapController.camera.center, zoom);
                      },
                      child: const Icon(Icons.add, color: Color(0xFFFF6B35)),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'zoom_out',
                      backgroundColor: Colors.white,
                      onPressed: () {
                        final zoom = _mapController.camera.zoom - 1;
                        _mapController.move(_mapController.camera.center, zoom);
                      },
                      child: const Icon(Icons.remove, color: Color(0xFFFF6B35)),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'my_location',
                      backgroundColor: Colors.white,
                      onPressed: () {
                        if (_userLocation != null) {
                          _mapController.move(_userLocation!, 15);
                        }
                      },
                      child: const Icon(Icons.my_location, color: Color(0xFFFF6B35)),
                    ),
                  ],
                ),
              ),

              // Chip kết quả lọc
              if (state is RestaurantLoaded && filtered.length != allRestaurants.length)
                Positioned(
                  top: 72,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Tìm thấy ${filtered.length} quán',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
