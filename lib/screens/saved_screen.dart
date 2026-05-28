import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geolocator/geolocator.dart';
import 'package:nhatrang/cubits/auth_cubit.dart';
import 'package:nhatrang/cubits/saved_cubit.dart';
import 'package:nhatrang/models/restaurant.dart';
import 'package:nhatrang/screens/auth/login_screen.dart';
import 'package:nhatrang/screens/restaurant_detail_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  double? _userLat;
  double? _userLng;

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _loadSaved();
  }

  void _loadSaved() {
    final authState = context.read<AuthCubit>().state;
    if (authState is Authenticated) {
      context.read<SavedCubit>().loadSavedRestaurants(authState.user.savedRestaurants);
    }
  }

  Future<void> _getUserLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (mounted) {
        setState(() {
          _userLat = position.latitude;
          _userLng = position.longitude;
        });
      }
    } catch (_) {
      // Mặc định trung tâm Nha Trang
      setState(() {
        _userLat = 12.238791;
        _userLng = 109.196749;
      });
    }
  }

  double _distanceTo(Restaurant r) {
    if (_userLat == null || _userLng == null) return 0;
    return Geolocator.distanceBetween(_userLat!, _userLng!, r.latitude, r.longitude) / 1000;
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).toStringAsFixed(0)} m';
    return '${km.toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quán ăn đã lưu'),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, authState) {
          if (authState is! Authenticated) {
            return _buildNotLoggedIn(context);
          }

          return BlocBuilder<SavedCubit, SavedState>(
            builder: (context, savedState) {
              if (savedState is SavedLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (savedState is SavedLoaded) {
                if (savedState.savedRestaurants.isEmpty) {
                  return _buildEmpty();
                }
                return RefreshIndicator(
                  onRefresh: () async => _loadSaved(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: savedState.savedRestaurants.length,
                    itemBuilder: (context, index) {
                      final restaurant = savedState.savedRestaurants[index];
                      return _restaurantCard(context, restaurant, authState);
                    },
                  ),
                );
              }

              if (savedState is SavedError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text(savedState.message),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadSaved,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                );
              }

              // SavedInitial — tải lần đầu
              _loadSaved();
              return const Center(child: CircularProgressIndicator());
            },
          );
        },
      ),
    );
  }

  Widget _restaurantCard(BuildContext context, Restaurant restaurant, Authenticated authState) {
    final dist = _distanceTo(restaurant);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RestaurantDetailScreen(
                restaurant: restaurant,
                userLat: _userLat,
                userLng: _userLng,
              ),
            ),
          );
        },
        child: Row(
          children: [
            // Ảnh
            SizedBox(
              width: 110,
              height: 110,
              child: restaurant.imageUrls.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: restaurant.imageUrls.first,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: Colors.orange[50],
                        child: const Icon(Icons.restaurant, color: Colors.orange, size: 40),
                      ),
                    )
                  : Container(
                      color: Colors.orange[50],
                      child: const Icon(Icons.restaurant, color: Colors.orange, size: 40),
                    ),
            ),

            // Thông tin
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          restaurant.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 13),
                        ),
                        Text(
                          ' (${restaurant.reviewCount})',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 13, color: Colors.red),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            restaurant.address,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (dist > 0) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _formatDistance(dist),
                              style: TextStyle(fontSize: 11, color: Colors.blue[700], fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${restaurant.openTime} - ${restaurant.closeTime}',
                            style: TextStyle(fontSize: 11, color: Colors.green[700]),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Nút bỏ lưu
            IconButton(
              icon: const Icon(Icons.bookmark_remove, color: Colors.orange),
              onPressed: () {
                final currentIds = (context.read<SavedCubit>().state is SavedLoaded)
                    ? (context.read<SavedCubit>().state as SavedLoaded)
                        .savedRestaurants
                        .map((r) => r.id)
                        .toList()
                    : <String>[];
                context.read<SavedCubit>().toggleSaved(
                      authState.user.id,
                      restaurant.id,
                      false,
                      currentIds,
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã bỏ lưu ${restaurant.name}'),
                    backgroundColor: Colors.grey,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bookmark_border, size: 64, color: Colors.orange[300]),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chưa lưu quán nào',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nhấn biểu tượng  trên quán ăn để lưu lại',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildNotLoggedIn(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.bookmark_border, size: 64, color: Colors.orange[300]),
            ),
            const SizedBox(height: 24),
            const Text(
              'Chưa đăng nhập',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Đăng nhập để xem danh sách quán ăn đã lưu',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B35),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text('Đăng nhập',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
