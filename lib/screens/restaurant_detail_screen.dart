import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geolocator/geolocator.dart';
import '../models/restaurant.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/saved_cubit.dart';
import '../cubits/review_cubit.dart';
import '../models/review.dart';
import '../services/firestore_service.dart';
import '../services/firebase_auth_service.dart';
import 'auth/login_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'route_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final Restaurant restaurant;
  final double? userLat;
  final double? userLng;

  const RestaurantDetailScreen({
    super.key,
    required this.restaurant,
    this.userLat,
    this.userLng,
  });

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  double? _distanceKm;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  void _calculateDistance() {
    if (widget.userLat != null && widget.userLng != null) {
      final distanceMeters = Geolocator.distanceBetween(
        widget.userLat!,
        widget.userLng!,
        widget.restaurant.latitude,
        widget.restaurant.longitude,
      );
      setState(() => _distanceKm = distanceMeters / 1000);
    }
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).toStringAsFixed(0)} m';
    return '${km.toStringAsFixed(1)} km';
  }

  String _formatTime(double km, double speedKmH) {
    final hours = km / speedKmH;
    final minutes = (hours * 60).round();
    if (minutes < 60) return '$minutes phút';
    return '${(minutes / 60).floor()}h${minutes % 60}ph';
  }

  void _navigateToRoute() {
    if (widget.userLat == null || widget.userLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xác định được vị trí của bạn')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouteScreen(
          restaurant: widget.restaurant,
          userLat: widget.userLat!,
          userLng: widget.userLng!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authCubit = context.read<AuthCubit>();

    return BlocProvider(
      create: (_) => ReviewCubit(FirestoreService(), FirebaseAuthService(), authCubit)
        ..loadReviews(widget.restaurant.id),
      child: Builder(builder: (ctx) {
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Header ảnh
              SliverAppBar(
                expandedHeight: 250,
                pinned: true,
                backgroundColor: const Color(0xFFFF6B35),
                foregroundColor: Colors.white,
                actions: [
                  // Nút lưu quán ăn
                  BlocBuilder<AuthCubit, AuthState>(
                    builder: (context, authState) {
                      if (authState is! Authenticated) {
                        return IconButton(
                          icon: const Icon(Icons.bookmark_border, color: Colors.white),
                          onPressed: () {
                            Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const LoginScreen()));
                          },
                        );
                      }
                      return BlocBuilder<SavedCubit, SavedState>(
                        builder: (context, savedState) {
                          bool isSaved = false;
                          if (savedState is SavedLoaded) {
                            isSaved = savedState.savedRestaurants
                                .any((r) => r.id == widget.restaurant.id);
                          }
                          return IconButton(
                            icon: Icon(
                              isSaved ? Icons.bookmark : Icons.bookmark_border,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              final currentAuth = context.read<AuthCubit>().state;
                              if (currentAuth is! Authenticated) return;
                              final user = currentAuth.user;
                              final currentIds = savedState is SavedLoaded
                                  ? savedState.savedRestaurants.map((r) => r.id).toList()
                                  : <String>[];
                              context.read<SavedCubit>().toggleSaved(
                                    user.id,
                                    widget.restaurant.id,
                                    !isSaved,
                                    currentIds,
                                  );
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(
                                    isSaved ? 'Đã bỏ lưu quán' : 'Đã lưu quán ăn!'),
                                backgroundColor: isSaved ? Colors.grey : Colors.green,
                              ));
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    widget.restaurant.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black87)],
                    ),
                  ),
                  background: widget.restaurant.imageUrls.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: widget.restaurant.imageUrls.first,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => _placeholder(),
                        )
                      : _placeholder(),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Rating — tính trung bình từ reviews thực tế
                      BlocBuilder<ReviewCubit, ReviewState>(
                        builder: (context, reviewState) {
                          double avgRating = widget.restaurant.rating;
                          int reviewCount = widget.restaurant.reviewCount;
                          
                          if (reviewState is ReviewLoaded && reviewState.reviews.isNotEmpty) {
                            final reviews = reviewState.reviews;
                            reviewCount = reviews.length;
                            avgRating = reviews.fold(0.0, (sum, r) => sum + r.rating) / reviewCount;
                          }
                          
                          return Row(
                            children: [
                              ...List.generate(
                                  5,
                                  (i) => Icon(
                                        i < avgRating.floor()
                                            ? Icons.star
                                            : (i < avgRating
                                                ? Icons.star_half
                                                : Icons.star_border),
                                        color: Colors.amber,
                                        size: 20,
                                      )),
                              const SizedBox(width: 8),
                              Text(
                                '${avgRating.toStringAsFixed(1)} ($reviewCount đánh giá)',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Thông tin
                      _infoRow(Icons.location_on, widget.restaurant.address, Colors.red),
                      const SizedBox(height: 6),
                      _infoRow(
                          Icons.access_time,
                          'Mở cửa: ${widget.restaurant.openTime} - ${widget.restaurant.closeTime}',
                          Colors.green),
                      if (widget.restaurant.phoneNumber?.isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        _infoRow(Icons.phone, widget.restaurant.phoneNumber!, Colors.blue),
                      ],
                      if (_distanceKm != null) ...[
                        const SizedBox(height: 6),
                        _infoRow(
                          Icons.near_me,
                          'Cách bạn ${_formatDistance(_distanceKm!)}',
                          Colors.purple,
                        ),
                      ],

                      const SizedBox(height: 20),
                      const Divider(),

                      // Thực đơn
                      const Text('Thực đơn',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...widget.restaurant.menuItems.map((item) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading:
                                  const Icon(Icons.restaurant_menu, color: Colors.orange),
                              title: Text(item.name),
                              trailing: Text(
                                '${_formatPrice(item.price)} đ',
                                style: const TextStyle(
                                    color: Colors.orange, fontWeight: FontWeight.bold),
                              ),
                            ),
                          )),

                      const SizedBox(height: 16),
                      const Divider(),

                      // Chỉ đường — nhấn mở full-screen RouteScreen
                      const Text('Chỉ đường',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4285F4),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12)),
                              onPressed: _navigateToRoute,
                              icon: const Icon(Icons.directions_car),
                              label: Column(
                                children: [
                                  const Text('Xe hơi (30km/h)'),
                                  if (_distanceKm != null)
                                    Text(_formatTime(_distanceKm!, 30),
                                        style: const TextStyle(fontSize: 11)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12)),
                              onPressed: _navigateToRoute,
                              icon: const Icon(Icons.two_wheeler),
                              label: Column(
                                children: [
                                  const Text('Xe máy (20km/h)'),
                                  if (_distanceKm != null)
                                    Text(_formatTime(_distanceKm!, 20),
                                        style: const TextStyle(fontSize: 11)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Divider(),

                      // Đánh giá
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Đánh giá',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          BlocBuilder<AuthCubit, AuthState>(
                            builder: (context, authState) {
                              return ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF6B35),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  if (authState is! Authenticated) {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => const LoginScreen()));
                                    return;
                                  }
                                  _showReviewDialog(ctx);
                                },
                                icon: const Icon(Icons.rate_review, size: 18),
                                label: const Text('Viết đánh giá'),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Danh sách reviews
                      BlocBuilder<ReviewCubit, ReviewState>(
                        builder: (context, state) {
                          if (state is ReviewLoading) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (state is ReviewLoaded) {
                            if (state.reviews.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: Text(
                                      'Chưa có đánh giá nào. Hãy là người đầu tiên!',
                                      style: TextStyle(color: Colors.grey)),
                                ),
                              );
                            }
                            return Column(
                              children:
                                  state.reviews.map((r) => _reviewCard(r)).toList(),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _reviewCard(Review review) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.orange[100],
                  child: Text(
                    review.userName.isNotEmpty
                        ? review.userName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                        color: Colors.orange[700], fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(review.userName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Row(
                        children: List.generate(
                            5,
                            (i) => Icon(
                                  i < review.rating ? Icons.star : Icons.star_border,
                                  color: Colors.amber,
                                  size: 14,
                                )),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatDate(review.createdAt),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            if (review.content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.content),
            ],
            if (review.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.imageUrls.length,
                  itemBuilder: (_, i) {
                    final imageUrl = review.imageUrls[i];
                    final isBase64 = imageUrl.startsWith('data:');
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => _showFullImage(context, imageUrl),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: isBase64
                              ? Image.memory(
                                  base64Decode(imageUrl.split(',').last),
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                )
                              : CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    final isBase64 = imageUrl.startsWith('data:');
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: isBase64
                    ? Image.memory(
                        base64Decode(imageUrl.split(',').last),
                        fit: BoxFit.contain,
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.contain,
                      ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReviewDialog(BuildContext ctx) {
    double selectedRating = 5;
    final contentCtrl = TextEditingController();
    final reviewCubit = ctx.read<ReviewCubit>();
    List<File> selectedImages = [];

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        return BlocProvider.value(
          value: reviewCubit,
          child: StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              Future<void> pickImage(ImageSource source) async {
                try {
                  final picker = ImagePicker();
                  if (source == ImageSource.gallery) {
                    // Chọn nhiều ảnh từ thư viện
                    final pickedFiles = await picker.pickMultiImage(
                      maxWidth: 512,
                      maxHeight: 512,
                      imageQuality: 60,
                    );
                    if (pickedFiles.isNotEmpty) {
                      setSheetState(() {
                        for (var f in pickedFiles) {
                          if (selectedImages.length < 3) {
                            selectedImages.add(File(f.path));
                          }
                        }
                      });
                    }
                  } else {
                    // Chụp ảnh từ camera
                    final pickedFile = await picker.pickImage(
                      source: ImageSource.camera,
                      maxWidth: 512,
                      maxHeight: 512,
                      imageQuality: 60,
                    );
                    if (pickedFile != null && selectedImages.length < 3) {
                      setSheetState(() {
                        selectedImages.add(File(pickedFile.path));
                      });
                    }
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text('Lỗi chọn ảnh: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }

              return Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Viết đánh giá',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      const Text('Chấm điểm:'),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (i) {
                          return GestureDetector(
                            onTap: () =>
                                setSheetState(() => selectedRating = (i + 1).toDouble()),
                            child: Icon(
                              i < selectedRating ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                              size: 40,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: contentCtrl,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'Chia sẻ trải nghiệm của bạn...',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFFF6B35), width: 2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Phần chọn ảnh
                      Row(
                        children: [
                          const Icon(Icons.photo_library, size: 18, color: Color(0xFFFF6B35)),
                          const SizedBox(width: 6),
                          Text(
                            'Ảnh đính kèm (${selectedImages.length}/3)',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Thumbnails + nút thêm ảnh
                      SizedBox(
                        height: 90,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            // Các ảnh đã chọn
                            ...selectedImages.asMap().entries.map((entry) {
                              final index = entry.key;
                              final file = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.file(
                                        file,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () {
                                          setSheetState(() {
                                            selectedImages.removeAt(index);
                                          });
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.6),
                                            shape: BoxShape.circle,
                                          ),
                                          padding: const EdgeInsets.all(3),
                                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),

                            // Nút chụp ảnh
                            if (selectedImages.length < 3)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => pickImage(ImageSource.camera),
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: Colors.orange[50],
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.orange[200]!, width: 1.5),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.camera_alt, color: Colors.orange[400], size: 28),
                                        const SizedBox(height: 4),
                                        Text('Chụp ảnh',
                                            style: TextStyle(fontSize: 10, color: Colors.orange[600])),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                            // Nút chọn từ thư viện
                            if (selectedImages.length < 3)
                              GestureDetector(
                                onTap: () => pickImage(ImageSource.gallery),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.blue[50],
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.blue[200]!, width: 1.5),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.photo_library, color: Colors.blue[400], size: 28),
                                      const SizedBox(height: 4),
                                      Text('Thư viện',
                                          style: TextStyle(fontSize: 10, color: Colors.blue[600])),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                      BlocConsumer<ReviewCubit, ReviewState>(
                        listener: (context, state) {
                          if (state is ReviewSubmitted || state is ReviewLoaded) {
                            if (state is ReviewSubmitted) {
                              Navigator.pop(sheetCtx);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text('Đánh giá của bạn đã được gửi!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                        builder: (context, state) {
                          final isSubmitting = state is ReviewSubmitting;
                          final submittingMsg = isSubmitting
                              ? state.message
                              : '';
                          return SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF6B35),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () {
                                      context.read<ReviewCubit>().submitReview(
                                            restaurantId: widget.restaurant.id,
                                            restaurantName: widget.restaurant.name,
                                            content: contentCtrl.text.trim(),
                                            rating: selectedRating,
                                            imageFiles: selectedImages,
                                          );
                                    },
                              child: isSubmitting
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                                color: Colors.white, strokeWidth: 2)),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Text(submittingMsg,
                                              style: const TextStyle(fontSize: 13),
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                      ],
                                    )
                                  : const Text('Gửi đánh giá',
                                      style: TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _placeholder() {
    return Container(
      color: Colors.orange[50],
      child: const Center(child: Icon(Icons.restaurant, size: 80, color: Colors.orange)),
    );
  }

  Widget _infoRow(IconData icon, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  String _formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
