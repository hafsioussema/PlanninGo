import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import '../services/user_service.dart';

class UsersMapScreen extends StatefulWidget {
  @override
  _UsersMapScreenState createState() => _UsersMapScreenState();
}

class _UsersMapScreenState extends State<UsersMapScreen> {
  final MapController _mapController = MapController();
  late Future<List<Marker>> _markersFuture;

  @override
  void initState() {
    super.initState();
    _markersFuture = _loadUsersAndBuildMarkers();
  }

  Future<List<Marker>> _loadUsersAndBuildMarkers() async {
    final users = await UserService.getUsers();
    return users.where((user) {
      return user['location'] != null &&
          user['location']['coordinates'] != null &&
          user['location']['coordinates'].length == 2;
    }).map((user) {
      final coords = user['location']['coordinates'];
      final lat = coords[1].toDouble();
      final lng = coords[0].toDouble();
      return Marker(
        width: 40.0,
        height: 40.0,
        point: LatLng(lat, lng),
        child: GestureDetector(
          onTap: () => _showUserDetailsBottomSheet(context, user),
          child: CircleAvatar(
            child: Text(user['name']?[0] ?? 'U'),
          ),
        ),
      );
    }).toList();
  }

  void _showUserDetailsBottomSheet(BuildContext context, dynamic user) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user['name'] ?? 'Utilisateur', style: Theme.of(context).textTheme.headlineSmall),
              SizedBox(height: 8),
              Text(user['email'] ?? 'Pas d\'email'),
            ],
          ),
        );
      },
    );
  }
  
  void _fitBounds(List<Marker> markers) {
    if (markers.isEmpty) return;
    var bounds = LatLngBounds.fromPoints(markers.map((m) => m.point).toList());
    _mapController.fitCamera(CameraFit.bounds(
      bounds: bounds,
      padding: EdgeInsets.all(80.0),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Carte des utilisateurs'),
      ),
      body: FutureBuilder<List<Marker>>(
        future: _markersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Aucun utilisateur à afficher'));
          }

          final markers = snapshot.data!;
          
          // Fit bounds after the first frame is built
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _fitBounds(markers);
          });

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(36.8065, 10.1815),
              initialZoom: 6.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.frontend',
              ),
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 45,
                  size: Size(40, 40),
                  markers: markers,
                  builder: (context, markers) {
                    return Container(
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20), color: Colors.blue),
                      child: Center(
                        child: Text(
                          markers.length.toString(),
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    );
                  },
                ),
              ),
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