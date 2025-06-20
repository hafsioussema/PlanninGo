import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/user_service.dart';

class UsersMapScreen extends StatefulWidget {
  @override
  _UsersMapScreenState createState() => _UsersMapScreenState();
}

class _UsersMapScreenState extends State<UsersMapScreen> {
  final MapController _mapController = MapController();
  late Future<List<dynamic>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = UserService.getUsers();
  }

  List<Marker> _buildMarkers(List<dynamic> users) {
    return users.where((user) {
      // Filter out users without a valid location
      return user['location'] != null &&
             user['location']['coordinates'] != null &&
             user['location']['coordinates'].length == 2;
    }).map((user) {
      final coords = user['location']['coordinates'];
      final lat = coords[1].toDouble();
      final lng = coords[0].toDouble();
      return Marker(
        width: 80.0,
        height: 80.0,
        point: LatLng(lat, lng),
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Utilisateur: ${user['name']}')),
            );
          },
          child: Icon(Icons.location_on, color: Colors.blue, size: 40.0),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Carte des utilisateurs'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Aucun utilisateur à afficher'));
          }

          final markers = _buildMarkers(snapshot.data!);

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(36.8065, 10.1815), // Tunis
              initialZoom: 6.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.frontend',
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "zoomIn",
            onPressed: () {
              _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
            },
            child: Icon(Icons.add),
          ),
          SizedBox(height: 8),
          FloatingActionButton(
            heroTag: "zoomOut",
            onPressed: () {
              _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
            },
            child: Icon(Icons.remove),
          ),
        ],
      ),
    );
  }
} 