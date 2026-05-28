import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nhatrang/firebase_options.dart';
import 'package:nhatrang/cubits/auth_cubit.dart';
import 'package:nhatrang/cubits/restaurant_cubit.dart';
import 'package:nhatrang/cubits/saved_cubit.dart';
import 'package:nhatrang/services/firebase_auth_service.dart';
import 'package:nhatrang/services/firestore_service.dart';
import 'package:nhatrang/screens/main_screen.dart';
import 'package:nhatrang/utils/seed_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Tự động seed 20 quán ăn vào Firestore nếu chưa có
  await seedRestaurants();

  final authService = FirebaseAuthService();
  final firestoreService = FirestoreService();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (context) => AuthCubit(authService)),
        BlocProvider<RestaurantCubit>(
            create: (context) => RestaurantCubit(firestoreService)..loadRestaurants()),
        BlocProvider<SavedCubit>(create: (context) => SavedCubit(firestoreService, context.read<AuthCubit>())),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ẩm Thực Nha Trang',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B35),
          primary: const Color(0xFFFF6B35),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFF6B35),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Color(0xFFFF6B35),
          unselectedItemColor: Colors.grey,
        ),
      ),
      home: const MainScreen(),
    );
  }
}
