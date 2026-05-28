class Restaurant {
  final String id;
  final String name;
  final String address;
  final String? phoneNumber;
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final String openTime;
  final String closeTime;
  final List<String> imageUrls;
  final List<MenuItem> menuItems;

  Restaurant({
    required this.id,
    required this.name,
    required this.address,
    this.phoneNumber,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.openTime,
    required this.closeTime,
    required this.imageUrls,
    required this.menuItems,
  });

  factory Restaurant.fromMap(Map<String, dynamic> map, String documentId) {
    return Restaurant(
      id: documentId,
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      phoneNumber: map['phoneNumber'],
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: map['reviewCount'] ?? 0,
      openTime: map['openTime'] ?? '',
      closeTime: map['closeTime'] ?? '',
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      menuItems: (map['menuItems'] as List<dynamic>? ?? [])
          .map((item) => MenuItem.fromMap(item))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'phoneNumber': phoneNumber,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'reviewCount': reviewCount,
      'openTime': openTime,
      'closeTime': closeTime,
      'imageUrls': imageUrls,
      'menuItems': menuItems.map((item) => item.toMap()).toList(),
    };
  }
}

class MenuItem {
  final String name;
  final double price;

  MenuItem({required this.name, required this.price});

  factory MenuItem.fromMap(Map<String, dynamic> map) {
    return MenuItem(
      name: map['name'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
    };
  }
}
