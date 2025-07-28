import 'package:flutter/material.dart';
import '../models/user.dart';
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
    debugPrint('[UsersMapScreen] Utilisateurs récupérés (${users.length}):');
    for (final user in users) {
      debugPrint(' - ${user.name} (${user.email}), location: ${user.location}');
    }
    final filtered = users.where((user) {
      return user.location != null &&
          user.coordinates != null &&
          user.coordinates!.length == 2;
    }).toList();
    debugPrint('[UsersMapScreen] Utilisateurs avec coordonnées valides: ${filtered.length}');
    return filtered.map((user) {
      final coords = user.coordinates!;
      final lat = coords[1].toDouble();
      final lng = coords[0].toDouble();
      return Marker(
        width: 40.0,
        height: 40.0,
        point: LatLng(lat, lng),
        child: GestureDetector(
          onTap: () => _showUserDetailsBottomSheet(context, user),
          child: CircleAvatar(
            child: Text(user.name.isNotEmpty ? user.name[0] : 'U'),
          ),
        ),
      );
    }).toList();
  }

  void _showUserDetailsBottomSheet(BuildContext context, User user) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: Theme.of(context).textTheme.headlineSmall),
              SizedBox(height: 8),
              Text(user.email.isNotEmpty ? user.email : 'Pas d\'email'),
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
      // AppBar removed for UI consistency with admin screens.
      body: FutureBuilder<List<Marker>>(
        future: _markersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
          }
          if (snapshot.hasError) {
            debugPrint('[UsersMapScreen] Error loading users: ${snapshot.error}');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 40),
                  SizedBox(height: 12),
                  Text('Erreur: ${snapshot.error}', style: TextStyle(color: Colors.red)),
                  SizedBox(height: 8),
                  Text('Impossible de charger les utilisateurs. Vérifiez la connexion réseau ou l\'API.',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            debugPrint('[UsersMapScreen] No users with location found.');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off, color: Colors.grey, size: 40),
                  SizedBox(height: 12),
                  Text('Aucun utilisateur à afficher'),
                  SizedBox(height: 8),
                  Text('Aucune donnée de localisation trouvée pour les utilisateurs.', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final markers = snapshot.data!;
          debugPrint('[UsersMapScreen] Loaded markers: ${markers.length}');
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
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Quitter bouton en bas à gauche
            FloatingActionButton(
              heroTag: "quitMap",
              backgroundColor: Colors.redAccent,
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Icon(Icons.close),
              tooltip: 'Quitter la carte',
            ),
            // Zoom boutons en bas à droite
            Column(
              mainAxisSize: MainAxisSize.min,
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
          ],
        ),
      ),
    );
  }
} 