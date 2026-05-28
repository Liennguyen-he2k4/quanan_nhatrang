import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteStep {
  final String instruction;
  final double distance; // mét
  final double duration; // giây
  final String maneuver; // turn type: left, right, straight, etc.
  final LatLng location;

  RouteStep({
    required this.instruction,
    required this.distance,
    required this.duration,
    required this.maneuver,
    required this.location,
  });

  String get distanceFormatted {
    if (distance < 1000) return '${distance.toStringAsFixed(0)} m';
    return '${(distance / 1000).toStringAsFixed(1)} km';
  }
}

class RoutingService {
  static const String baseUrl = 'http://router.project-osrm.org/route/v1';

  Future<Map<String, dynamic>?> getRoute({
    required LatLng start,
    required LatLng end,
  }) async {
    final url = Uri.parse(
        '$baseUrl/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson&steps=true');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;
          
          List<LatLng> points = geometry.map((coord) {
            return LatLng(coord[1].toDouble(), coord[0].toDouble());
          }).toList();

          double distance = route['distance'].toDouble();
          double duration = route['duration'].toDouble();

          // Parse steps
          List<RouteStep> steps = [];
          final legs = route['legs'] as List;
          for (var leg in legs) {
            final legSteps = leg['steps'] as List;
            for (var step in legSteps) {
              final maneuverData = step['maneuver'];
              final type = maneuverData['type'] ?? '';
              final modifier = maneuverData['modifier'] ?? '';
              final name = step['name'] ?? '';
              
              final instruction = _buildInstruction(type, modifier, name);
              if (instruction.isEmpty) continue;

              steps.add(RouteStep(
                instruction: instruction,
                distance: (step['distance'] ?? 0).toDouble(),
                duration: (step['duration'] ?? 0).toDouble(),
                maneuver: '$type${modifier.isNotEmpty ? "-$modifier" : ""}',
                location: LatLng(
                  maneuverData['location'][1].toDouble(),
                  maneuverData['location'][0].toDouble(),
                ),
              ));
            }
          }

          return {
            'points': points,
            'distance': distance,
            'duration': duration,
            'steps': steps,
          };
        }
      }
    } catch (e) {
      debugPrint("Lỗi lấy đường đi: $e");
    }
    return null;
  }

  String _buildInstruction(String type, String modifier, String name) {
    final roadName = name.isNotEmpty ? ' vào $name' : '';
    
    switch (type) {
      case 'depart':
        return 'Xuất phát$roadName';
      case 'arrive':
        return 'Đã đến nơi$roadName';
      case 'turn':
        return '${_modifierToVietnamese(modifier)}$roadName';
      case 'new name':
        return 'Tiếp tục$roadName';
      case 'merge':
        return 'Nhập vào$roadName';
      case 'fork':
        return '${modifier == 'left' ? 'Rẽ trái' : 'Rẽ phải'} tại ngã rẽ$roadName';
      case 'end of road':
        return '${_modifierToVietnamese(modifier)} cuối đường$roadName';
      case 'roundabout':
        return 'Đi vào vòng xuyến$roadName';
      case 'rotary':
        return 'Đi vào vòng xuyến$roadName';
      case 'continue':
        return 'Tiếp tục$roadName';
      default:
        if (type.isNotEmpty) return 'Tiếp tục$roadName';
        return '';
    }
  }

  String _modifierToVietnamese(String modifier) {
    switch (modifier) {
      case 'left':
        return 'Rẽ trái';
      case 'right':
        return 'Rẽ phải';
      case 'slight left':
        return 'Rẽ nhẹ trái';
      case 'slight right':
        return 'Rẽ nhẹ phải';
      case 'sharp left':
        return 'Rẽ gấp trái';
      case 'sharp right':
        return 'Rẽ gấp phải';
      case 'straight':
        return 'Đi thẳng';
      case 'uturn':
        return 'Quay đầu';
      default:
        return 'Tiếp tục';
    }
  }
}
