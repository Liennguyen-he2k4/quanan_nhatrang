# 🍜 Ẩm Thực Nha Trang

Ứng dụng di động hỗ trợ tìm kiếm, khám phá và đánh giá các quán ăn tại thành phố Nha Trang — được xây dựng bằng **Flutter** và **Firebase**.

---

## 📋 Mục Lục

- [Giới thiệu dự án](#-giới-thiệu-dự-án)
- [Công nghệ sử dụng](#-công-nghệ-sử-dụng)
- [Kiến trúc dự án](#-kiến-trúc-dự-án)
- [Quản lý trạng thái với Cubit](#-quản-lý-trạng-thái-với-cubit-bloc)
- [Các chức năng chính](#-các-chức-năng-chính)
- [Cấu trúc thư mục](#-cấu-trúc-thư-mục)
- [Hướng dẫn cài đặt và chạy](#-hướng-dẫn-cài-đặt-và-chạy)
- [Cấu hình Firebase](#-cấu-hình-firebase)

---

## 📖 Giới Thiệu Dự Án

**Ẩm Thực Nha Trang** là một ứng dụng di động giúp du khách và người dân địa phương:

- Tìm kiếm quán ăn trên bản đồ theo vị trí thực tế
- Xem thông tin chi tiết, thực đơn, giá cả của từng quán
- Lọc quán ăn theo khoảng cách, đánh giá, giờ mở cửa
- Chỉ đường từ vị trí hiện tại đến quán ăn
- Đánh giá quán ăn kèm ảnh chụp
- Lưu quán ăn yêu thích để xem lại sau

Ứng dụng hướng tới trải nghiệm đơn giản, trực quan và hữu ích cho người dùng khi khám phá ẩm thực Nha Trang.

---

## 🛠 Công Nghệ Sử Dụng

| Công nghệ | Mục đích |
|---|---|
| **Flutter (Dart)** | Framework phát triển ứng dụng di động đa nền tảng (Android/iOS) |
| **Firebase Authentication** | Xác thực người dùng (đăng ký, đăng nhập bằng email/mật khẩu) |
| **Cloud Firestore** | Cơ sở dữ liệu NoSQL thời gian thực — lưu trữ quán ăn, người dùng, đánh giá |
| **flutter_bloc (Cubit)** | Quản lý trạng thái ứng dụng theo mô hình BLoC |
| **flutter_map + OpenStreetMap** | Hiển thị bản đồ tương tác với tile từ OpenStreetMap |
| **OSRM API** | Tính toán và hiển thị đường đi (routing) giữa 2 điểm |
| **Geolocator** | Xác định vị trí GPS thực tế của người dùng |
| **image_picker** | Chụp ảnh từ camera hoặc chọn ảnh từ thư viện |
| **cached_network_image** | Tải và cache ảnh từ mạng, tối ưu hiệu suất |
| **latlong2** | Xử lý tọa độ địa lý (latitude, longitude) |
| **uuid** | Tạo ID duy nhất cho đánh giá (review) |

---

## 🏗 Kiến Trúc Dự Án

Dự án được tổ chức theo kiến trúc **phân tầng (Layered Architecture)** rõ ràng:

```
┌─────────────────────────────────────────────┐
│               SCREENS (UI)                  │
│   Giao diện người dùng — hiển thị dữ liệu  │
│   và nhận tương tác từ người dùng           │
├─────────────────────────────────────────────┤
│              CUBITS (State)                 │
│   Quản lý trạng thái — xử lý logic nghiệp  │
│   vụ, điều phối giữa UI và Services        │
├─────────────────────────────────────────────┤
│             SERVICES (Data)                 │
│   Giao tiếp với Firebase, API bên ngoài    │
│   (Firestore, Auth, OSRM Routing)          │
├─────────────────────────────────────────────┤
│              MODELS (Domain)                │
│   Các lớp dữ liệu: Restaurant, Review,     │
│   UserModel, MenuItem                       │
└─────────────────────────────────────────────┘
```

**Luồng dữ liệu:**
1. **UI (Screen)** gọi method trên **Cubit** khi có tương tác (nhấn nút, kéo refresh,...)
2. **Cubit** gọi **Service** để lấy/gửi dữ liệu từ Firebase
3. **Service** trả về dữ liệu dưới dạng **Model**
4. **Cubit** phát ra **State** mới
5. **UI** tự động rebuild khi State thay đổi (thông qua `BlocBuilder`/`BlocConsumer`)

---

## 🔄 Quản Lý Trạng Thái Với Cubit (BLoC)

Dự án sử dụng **`flutter_bloc`** với pattern **Cubit** — một phiên bản đơn giản hóa của BLoC (Business Logic Component). Cubit quản lý state bằng cách **emit** các state mới khi có sự kiện xảy ra.

### Tại sao chọn Cubit?

- **Đơn giản hơn BLoC truyền thống**: không cần định nghĩa Event riêng, chỉ cần gọi method trực tiếp
- **Tách biệt UI và logic**: Screen không chứa business logic, chỉ hiển thị dữ liệu
- **Dễ test**: logic được tập trung trong Cubit, có thể test độc lập
- **Reactive**: UI tự động cập nhật khi state thay đổi

### Các Cubit trong dự án

#### 1. `AuthCubit` — Quản lý xác thực

```
AuthState
├── AuthInitial         → Chưa kiểm tra trạng thái
├── AuthLoading         → Đang xử lý (đăng nhập/đăng ký)
├── Authenticated       → Đã đăng nhập (chứa UserModel)
├── Unauthenticated     → Chưa đăng nhập
└── AuthError           → Lỗi xác thực
```

**Chức năng:**
- `signIn(email, password)` — Đăng nhập
- `signUp(email, password, displayName)` — Đăng ký tài khoản mới
- `signOut()` — Đăng xuất
- `updateSavedRestaurants(ids)` — Cập nhật danh sách quán đã lưu trong state

**Cách hoạt động:** Khi đăng nhập thành công, `AuthCubit` emit `Authenticated(user)` chứa thông tin người dùng. Tất cả các screen đều lắng nghe state này để hiển thị giao diện phù hợp (đã đăng nhập / chưa đăng nhập).

#### 2. `RestaurantCubit` — Quản lý danh sách quán ăn

```
RestaurantState
├── RestaurantInitial   → Chưa tải
├── RestaurantLoading   → Đang tải từ Firestore
├── RestaurantLoaded    → Đã tải (chứa List<Restaurant>)
└── RestaurantError     → Lỗi
```

**Chức năng:**
- `loadRestaurants()` — Tải toàn bộ quán ăn từ Firestore
- `filterRestaurants(query)` — Lọc theo tên quán hoặc tên món ăn

**Cách hoạt động:** Khi app khởi động, `RestaurantCubit` tải tất cả quán ăn. Khi người dùng nhập từ khóa tìm kiếm, cubit lọc trong danh sách đã tải (client-side filtering) — nhanh và không tốn request Firestore.

#### 3. `SavedCubit` — Quản lý quán ăn đã lưu

```
SavedState
├── SavedInitial        → Chưa tải
├── SavedLoading        → Đang tải
├── SavedLoaded         → Đã tải (chứa List<Restaurant>)
└── SavedError          → Lỗi
```

**Chức năng:**
- `loadSavedRestaurants(ids)` — Tải danh sách quán đã lưu theo ID
- `toggleSaved(uid, restaurantId, isSaved, currentIds)` — Lưu/bỏ lưu quán ăn

**Cách hoạt động:** `SavedCubit` phối hợp với `AuthCubit` — khi lưu/hủy lưu, nó:
1. Cập nhật Firestore (thêm/xóa `restaurantId` trong array `savedRestaurants` của user)
2. Đồng bộ state local trong `AuthCubit` (để các screen khác cũng cập nhật)
3. Tải lại danh sách quán đã lưu

#### 4. `ReviewCubit` — Quản lý đánh giá

```
ReviewState
├── ReviewInitial       → Chưa tải
├── ReviewLoading       → Đang tải
├── ReviewLoaded        → Đã tải (chứa List<Review>)
├── ReviewSubmitting    → Đang gửi đánh giá (chứa message tiến trình)
├── ReviewSubmitted     → Gửi thành công
└── ReviewError         → Lỗi
```

**Chức năng:**
- `loadReviews(restaurantId)` — Tải đánh giá của quán
- `submitReview(...)` — Gửi đánh giá mới (kèm ảnh base64)
- `deleteReview(reviewId, restaurantId)` — Xóa đánh giá

**Cách hoạt động:** Khi gửi đánh giá kèm ảnh:
1. Ảnh được nén xuống 512×512, quality 60%
2. Chuyển sang base64 string (`data:image/jpeg;base64,...`)
3. Lưu trực tiếp vào Firestore cùng nội dung review
4. Tự động tính lại rating trung bình của quán

#### 5. `ProfileCubit` — Quản lý hồ sơ cá nhân

```
ProfileState
├── ProfileInitial      → Mặc định
├── ProfileLoading      → Đang xử lý
├── ProfileSuccess      → Thành công (chứa message)
└── ProfileError        → Lỗi (chứa message)
```

**Chức năng:**
- `changePassword(current, new)` — Đổi mật khẩu
- `changePhoneNumber(uid, phone)` — Cập nhật số điện thoại

### Sơ đồ tương tác giữa các Cubit

```
                    ┌──────────────┐
                    │   AuthCubit  │ ← Trung tâm xác thực
                    └──────┬───────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
     ┌────────▼───┐  ┌─────▼─────┐  ┌──▼──────────┐
     │ SavedCubit │  │ReviewCubit│  │ProfileCubit │
     └────────────┘  └───────────┘  └─────────────┘
         │                │
         │ Đồng bộ        │ Lấy tên
         │ savedList      │ hiển thị
         └───────►AuthCubit◄──────┘
```

### Ví dụ cách sử dụng trong UI

```dart
// Trong Screen — lắng nghe state và rebuild
BlocBuilder<RestaurantCubit, RestaurantState>(
  builder: (context, state) {
    if (state is RestaurantLoading) {
      return CircularProgressIndicator();
    }
    if (state is RestaurantLoaded) {
      return ListView.builder(
        itemCount: state.restaurants.length,
        itemBuilder: (_, i) => RestaurantCard(state.restaurants[i]),
      );
    }
    return ErrorWidget();
  },
)

// Gọi action từ UI
context.read<SavedCubit>().toggleSaved(userId, restaurantId, true, currentIds);
```

---

## ⭐ Các Chức Năng Chính

### 1. 🗺️ Bản Đồ Tương Tác (`MapScreen`)

- Hiển thị tất cả quán ăn trên bản đồ OpenStreetMap với marker
- Mỗi marker hiện khoảng cách từ vị trí người dùng
- Nhấn marker → mở chi tiết quán ăn
- **Thanh tìm kiếm**: tìm theo tên quán hoặc tên món ăn
- **Bộ lọc nâng cao** (bottom sheet):
  - Khoảng cách tối đa (500m, 1km, 2km, 5km, 10km)
  - Đánh giá tối thiểu (3.0★, 3.5★, 4.0★, 4.5★)
  - Đang mở cửa (kiểm tra giờ hiện tại so với giờ mở/đóng cửa)
- Nút zoom in/out và nút quay về vị trí hiện tại

### 2. 📄 Chi Tiết Quán Ăn (`RestaurantDetailScreen`)

- Ảnh bìa quán ăn (header ảnh co giãn với `SliverAppBar`)
- Đánh giá trung bình (tính realtime từ các review)
- Thông tin: địa chỉ, giờ mở cửa, số điện thoại, khoảng cách
- **Thực đơn**: danh sách món ăn kèm giá
- **Nút lưu/bỏ lưu** quán ăn yêu thích (bookmark)
- **Chỉ đường**: ước tính thời gian bằng xe hơi (30km/h) và xe máy (20km/h)

### 3. 🧭 Chỉ Đường (`RouteScreen`)

- Vẽ tuyến đường từ vị trí người dùng đến quán ăn trên bản đồ
- Sử dụng **OSRM API** (Open Source Routing Machine) để tính route thực tế
- Chọn phương tiện: xe hơi hoặc xe máy
- Hiển thị: tổng khoảng cách, thời gian ước tính, giờ đến nơi
- **Chế độ dẫn đường** (navigation mode):
  - Hướng dẫn từng bước bằng tiếng Việt (rẽ trái, rẽ phải, đi thẳng,...)
  - Nhấn vào từng bước → zoom đến vị trí đó trên bản đồ
  - Nút kết thúc dẫn đường

### 4. ⭐ Viết Đánh Giá (Review)

- Chấm điểm 1-5 sao
- Viết nội dung đánh giá
- **Đính kèm ảnh** (tối đa 3 ảnh):
  - 📷 Chụp ảnh trực tiếp từ camera
  - 🖼️ Chọn nhiều ảnh từ thư viện
  - Xem trước thumbnail, nhấn ✕ để xóa ảnh
- Ảnh được nén (512×512, quality 60%) và lưu base64 vào Firestore
- Nhấn vào ảnh trong review → xem phóng to toàn màn hình
- Tự động cập nhật rating trung bình của quán

### 5. 🔖 Quán Ăn Đã Lưu (`SavedScreen`)

- Danh sách các quán đã bookmark
- Hiển thị: ảnh, tên, rating, địa chỉ, khoảng cách, giờ mở cửa
- Vuốt để refresh danh sách
- Nút bỏ lưu trực tiếp trên mỗi card
- Đồng bộ realtime với Firestore

### 6. 👤 Hồ Sơ Cá Nhân (`ProfileScreen`)

- Hiển thị avatar, tên, email, số điện thoại
- Đổi mật khẩu
- Cập nhật số điện thoại
- **Lịch sử đánh giá**: xem tất cả review đã viết, xóa review
- Đăng xuất

### 7. 🔐 Xác Thực (Auth)

- **Đăng nhập** bằng email/mật khẩu
- **Đăng ký** tài khoản mới (email, mật khẩu, tên hiển thị)
- Xử lý lỗi và thông báo rõ ràng
- Tự động seed 20 quán ăn mẫu vào Firestore khi khởi động lần đầu

---

## 📁 Cấu Trúc Thư Mục

```
lib/
├── main.dart                        # Entry point — khởi tạo Firebase, cung cấp Cubits
│
├── models/                          # Các lớp dữ liệu
│   ├── restaurant.dart              # Restaurant + MenuItem model
│   ├── review.dart                  # Review model
│   └── user_model.dart              # UserModel (thông tin người dùng)
│
├── cubits/                          # Quản lý trạng thái (Cubit/BLoC)
│   ├── auth_cubit.dart              # Xác thực (đăng nhập, đăng ký, đăng xuất)
│   ├── restaurant_cubit.dart        # Tải và lọc quán ăn
│   ├── saved_cubit.dart             # Lưu/bỏ lưu quán ăn yêu thích
│   ├── review_cubit.dart            # Đánh giá (gửi, tải, xóa, upload ảnh)
│   └── profile_cubit.dart           # Quản lý hồ sơ (đổi mật khẩu, SĐT)
│
├── services/                        # Tầng dữ liệu — giao tiếp với backend
│   ├── firebase_auth_service.dart   # Firebase Authentication
│   ├── firestore_service.dart       # Cloud Firestore CRUD
│   └── routing_service.dart         # OSRM API (tính đường đi)
│
├── screens/                         # Giao diện người dùng
│   ├── main_screen.dart             # Bottom Navigation (3 tab)
│   ├── map_screen.dart              # Bản đồ + tìm kiếm + bộ lọc
│   ├── restaurant_detail_screen.dart # Chi tiết quán ăn + đánh giá
│   ├── route_screen.dart            # Chỉ đường + dẫn đường
│   ├── saved_screen.dart            # Danh sách quán đã lưu
│   ├── profile_screen.dart          # Hồ sơ cá nhân + lịch sử đánh giá
│   └── auth/
│       ├── login_screen.dart        # Màn hình đăng nhập
│       └── register_screen.dart     # Màn hình đăng ký
│
├── utils/
│   └── seed_data.dart               # Dữ liệu mẫu 20 quán ăn Nha Trang
│
└── firebase_options.dart            # Cấu hình Firebase (tự sinh bởi FlutterFire CLI)
```

---

## 🚀 Hướng Dẫn Cài Đặt Và Chạy

### Yêu cầu hệ thống

- **Flutter SDK** phiên bản ≥ 3.11.3
- **Dart SDK** (đi kèm Flutter)
- **Android Studio** hoặc **VS Code** (với Flutter plugin)
- **Thiết bị Android** (thật hoặc máy ảo) — khuyến nghị thiết bị thật để test GPS và camera

### Bước 1: Clone dự án

```bash
git clone <repository-url>
cd nhatrang
```

### Bước 2: Cài đặt dependencies

```bash
flutter pub get
```

### Bước 3: Chạy ứng dụng

```bash
# Kiểm tra thiết bị đã kết nối
flutter devices

# Chạy trên thiết bị Android
flutter run

# Hoặc build APK
flutter build apk
```

### Bước 4: Xử lý sự cố thường gặp

```bash
# Nếu gặp lỗi dependency
flutter clean
flutter pub get

# Kiểm tra code có lỗi không
flutter analyze lib

# Nếu Gradle lỗi trên Windows
cd android
.\gradlew clean
cd ..
flutter run
```

---

## 🔥 Cấu Hình Firebase

Dự án sử dụng Firebase project: **`flutter-nhatrang-mapp`**

### Các dịch vụ Firebase đang dùng

| Dịch vụ | Mục đích |
|---|---|
| **Authentication** | Đăng nhập/đăng ký bằng Email/Password |
| **Cloud Firestore** | Lưu trữ quán ăn, user, review |

### Cấu trúc Firestore

```
firestore/
├── users/                   # Collection người dùng
│   └── {userId}/
│       ├── email: string
│       ├── displayName: string
│       ├── phoneNumber: string?
│       ├── photoUrl: string?
│       └── savedRestaurants: string[]    # Mảng ID quán đã lưu
│
├── restaurants/             # Collection quán ăn
│   └── {restaurantId}/
│       ├── name: string
│       ├── address: string
│       ├── phoneNumber: string?
│       ├── latitude: number
│       ├── longitude: number
│       ├── rating: number               # Rating trung bình (tự tính)
│       ├── reviewCount: number           # Số lượng review (tự tính)
│       ├── openTime: string             # VD: "07:00"
│       ├── closeTime: string            # VD: "22:00"
│       ├── imageUrls: string[]
│       └── menuItems: array
│           └── { name: string, price: number }
│
└── reviews/                 # Collection đánh giá
    └── {reviewId}/
        ├── userId: string
        ├── userName: string
        ├── restaurantId: string
        ├── restaurantName: string
        ├── content: string
        ├── rating: number (1-5)
        ├── imageUrls: string[]          # Base64 data URI hoặc URL
        └── createdAt: timestamp
```

### Firestore Security Rules (khuyến nghị)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Quán ăn — ai cũng đọc được
    match /restaurants/{restaurantId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    // Người dùng — chỉ đọc/sửa tài khoản của mình
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    // Đánh giá — ai cũng đọc, đăng nhập mới viết/xóa
    match /reviews/{reviewId} {
      allow read: if true;
      allow create: if request.auth != null;
      allow delete: if request.auth != null && request.auth.uid == resource.data.userId;
    }
  }
}
```

---

## 📝 Ghi Chú Kỹ Thuật

- **Ảnh đánh giá** được lưu dưới dạng **base64** trực tiếp trong Firestore (không dùng Firebase Storage) — đơn giản, không cần cấu hình thêm. Ảnh được nén xuống 512×512 pixels, quality 60%, giới hạn tối đa 3 ảnh/review.
- **Routing** sử dụng [OSRM](http://project-osrm.org/) — API miễn phí, không cần API key. Hướng dẫn đường đi được dịch sang tiếng Việt.
- **Bản đồ** dùng OpenStreetMap tiles qua `flutter_map` — miễn phí và không giới hạn.
- **Seed data**: Khi khởi động lần đầu, ứng dụng tự động tạo 20 quán ăn mẫu tại Nha Trang vào Firestore (file `utils/seed_data.dart`).

---

> **Đồ án Thực tập** — Ứng dụng Ẩm Thực Nha Trang  
> Xây dựng bằng Flutter + Firebase | Quản lý trạng thái bằng Cubit (BLoC Pattern)
#   q u a n a n _ n h a t r a n g  
 