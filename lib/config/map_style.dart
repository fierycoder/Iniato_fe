import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Warm, light, desaturated Google Maps style matching Concept C.
const String iniatoGoogleMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#f6f3eb"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#5c685e"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#f6f3eb"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#ddefd6"}]},
  {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#4c7b48"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},
  {"featureType":"road.arterial","elementType":"labels.text.fill","stylers":[{"color":"#68756b"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#fefcf7"}]},
  {"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#e1e8df"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#d8eae6"}]}
]
''';

/// Decodes an encoded Google Directions polyline string into [LatLng] points.
List<LatLng> decodeGooglePolyline(String encoded) {
  final points = <LatLng>[];
  int index = 0;
  int lat = 0;
  int lng = 0;

  while (index < encoded.length) {
    int shift = 0;
    int result = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lat += dlat;

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lng += dlng;

    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}
