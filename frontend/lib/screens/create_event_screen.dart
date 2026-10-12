import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'map_picker_screen.dart';
import '../config.dart';
import '../services/auth_service.dart';
import 'dart:convert';
import '../services/activity_service.dart';
import '../widgets/catalyst_navigation.dart';
import 'dart:ui';
import 'trust_score_help_screen.dart';

class CreateEventScreen extends StatefulWidget {
  final Map<String, dynamic>? event;
  const CreateEventScreen({Key? key, this.event}) : super(key: key);
  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  bool _isSubmitting = false;

  XFile? _thumbnail;
  List<XFile> _images = [];
  Uint8List? _thumbnailBytes;
  List<Uint8List> _imageBytes = [];
  DateTime? _eventDate;
  TimeOfDay? _eventTime;
  String? _category;
  String _eventType = 'public';
  LatLng? _selectedLocation;

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      final e = widget.event!;
      _titleController.text = e['title'] ?? '';
      _descController.text = e['description'] ?? '';
      _priceController.text = e['price']?.toString() ?? '';
      _category = e['category'];
      _eventType = e['eventType'] ?? 'public';
      if (e['date'] != null) {
        final d = DateTime.tryParse(e['date']);
        if (d != null) {
          _eventDate = d;
          _eventTime = TimeOfDay(hour: d.hour, minute: d.minute);
        }
      }
      if (e['location'] != null && e['location']['coordinates'] != null) {
        _selectedLocation = LatLng(e['location']['coordinates'][1], e['location']['coordinates'][0]);
      }
      // For editing, we don't pre-fill local images
    }
  }

  Future<void> _pickThumbnail() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _thumbnail = picked;
      _thumbnailBytes = bytes;
    });
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isEmpty) return;

    final bytes = await Future.wait(picked.map((image) => image.readAsBytes()));
    if (!mounted) return;
    setState(() {
      _images = picked;
      _imageBytes = bytes;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _eventDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _eventTime = picked);
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MapPickerScreen()),
    );
    if (result != null && result is LatLng) {
      setState(() => _selectedLocation = result);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    print('DEBUG: _submit called');
    setState(() { _isSubmitting = true; });
    try {
      // Basic validation
      if (_titleController.text.trim().isEmpty || _descController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title et description sont obligatoires')));
        return;
      }
      if (_category == null || _category!.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une catégorie')));
        return;
      }
      if (_eventDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une date')));
        return;
      }
      final user = await AuthService.getUser();
      print('USER DEBUG: ' + user.toString());
      if (user == null || user['_id'] == null) {
        print('USER NULL OR NO _id');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('User not logged in.')));
        return;
      }
      final token = await AuthService.getToken();
      final creatorId = user['_id'].toString();
      final eventDateTime = DateTime(
        _eventDate!.year,
        _eventDate!.month,
        _eventDate!.day,
        _eventTime?.hour ?? 0,
        _eventTime?.minute ?? 0,
      );

      final isEdit = widget.event != null;
      var uri = isEdit
          ? Uri.parse('${AppConfig.eventsApiUrl}/${widget.event!['_id']}')
          : Uri.parse(AppConfig.eventsApiUrl);
      var request = http.MultipartRequest(isEdit ? 'PATCH' : 'POST', uri);
      if (token != null) {
        request.headers['Authorization'] = 'Bearer ' + token;
      }

      request.fields['title'] = _titleController.text;
      request.fields['description'] = _descController.text;
      request.fields['category'] = _category ?? '';
      request.fields['date'] = eventDateTime.toIso8601String();
      request.fields['eventType'] = _eventType;
      request.fields['price'] = _priceController.text;
      request.fields['creator'] = creatorId;
      if (_selectedLocation != null) {
        request.fields['latitude'] = _selectedLocation!.latitude.toString();
        request.fields['longitude'] = _selectedLocation!.longitude.toString();
      }

      print('FIELDS DEBUG: ' + request.fields.toString());

      if (_thumbnail != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'thumbnail',
          _thumbnailBytes!,
          filename: _thumbnail!.name,
        ));
      }
      for (var i = 0; i < _images.length; i++) {
        request.files.add(http.MultipartFile.fromBytes(
          'images',
          _imageBytes[i],
          filename: _images[i].name,
        ));
      }

      showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
      var response = await request.send();
      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }

      print('RESPONSE STATUS: ' + response.statusCode.toString());
      final responseBody = await response.stream.bytesToString();
      print('RESPONSE BODY: ' + responseBody);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Event updated!' : 'Event created!')));
          if (Navigator.canPop(context)) {
            Navigator.of(context).pop(data['activity']);
          }
        }
      } else {
        // Gestion des erreurs avec le nouveau système
        if (response.statusCode == 403) {
          final responseData = jsonDecode(responseBody);
          if (responseData['data']?['requiresApproval'] == true) {
            // Proposer une demande d'approbation
            final ok = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Score de confiance insuffisant'),
                content: Text(responseData['data']['message'] ?? 'Votre score est trop faible pour créer un événement directement. Voulez-vous envoyer une demande d\'approbation à un administrateur ?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
                  ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Envoyer la demande')),
                ],
              ),
            );
            if (ok == true) {
              try {
                // Créer le payload pour la demande d'approbation
                final eventPayload = {
                  'title': _titleController.text,
                  'description': _descController.text,
                  'category': _category ?? '',
                  'date': eventDateTime.toIso8601String(),
                  'eventType': _eventType,
                  'price': _priceController.text,
                  'creator': creatorId,
                  if (_selectedLocation != null) 'latitude': _selectedLocation!.latitude,
                  if (_selectedLocation != null) 'longitude': _selectedLocation!.longitude,
                };
                
                await ActivityService.createPublishRequest(eventPayload);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Demande d\'approbation envoyée avec succès !'), 
                    backgroundColor: Colors.orange
                  )
                );
                if (Navigator.canPop(context)) {
                  Navigator.pop(context, true);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de l\'envoi de la demande: ${e.toString()}'),
                      backgroundColor: Colors.red
                    )
                  );
                }
              }
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(responseData['data']?['message'] ?? 'Score de confiance insuffisant'),
                backgroundColor: Colors.red
              )
            );
          }
        } else if (response.statusCode == 400) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Champs obligatoires manquants')));
        } else if (response.statusCode == 401) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Non autorisé. Veuillez vous reconnecter.')));
        } else if (response.statusCode == 429) {
          final responseData = jsonDecode(responseBody);
          final showHelp = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Limite hebdomadaire atteinte'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(responseData['data']?['message'] ?? 'Limite d\'événements atteinte cette semaine'),
                  SizedBox(height: 16),
                  Text(
                    'Voulez-vous voir comment améliorer votre score de confiance ?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('Fermer'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text('Voir l\'aide'),
                ),
              ],
            ),
          );
          
          if (showHelp == true) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TrustScoreHelpScreen(),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: ${response.statusCode}')));
        }
      }
    } catch (e, stack) {
      print('EXCEPTION in _submit: ' + e.toString());
      print(stack);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Internal error: ' + e.toString())));
    } finally {
      if (mounted) {
        setState(() { _isSubmitting = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: Color(0xFF123B5C),
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Cancel',
        ),
        title: Text(
          widget.event != null ? 'Edit Event' : 'Create Event',
          style: const TextStyle(
            color: Color(0xFF123B5C),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [CatalystNavigation.menuButton()],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE6ECF2)),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF123B5C), Color(0xFF0F9D8A), Color(0xFF65DCC8)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Card(
              color: Colors.white,
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickThumbnail,
                      child: _thumbnail == null
                          ? Container(
                              height: 120,
                              color: Colors.grey[200],
                              child: Center(child: Text('Add a thumbnail')),
                            )
                          : Image.memory(_thumbnailBytes!, height: 120, fit: BoxFit.cover),
                    ),
                    SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _pickImages,
                      child: Text('Add images'),
                    ),
                    Wrap(
                      children: _imageBytes.map((bytes) => ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(bytes, width: 60, height: 60, fit: BoxFit.cover),
                      )).toList(),
                    ),
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                        filled: true,
                        fillColor: Color(0xFFF4F7FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.title, color: Color(0xFF0F9D8A)),
                      ),
                      style: TextStyle(color: Color(0xFF123B5C)),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                        filled: true,
                        fillColor: Color(0xFFF4F7FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.description, color: Color(0xFF0F9D8A)),
                      ),
                      style: TextStyle(color: Color(0xFF123B5C)),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Price (optional)',
                        labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                        filled: true,
                        fillColor: Color(0xFFF4F7FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.attach_money, color: Color(0xFF0F9D8A)),
                        hintText: '0 for free',
                      ),
                      style: TextStyle(color: Color(0xFF123B5C)),
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _category,
                      items: ['Sports', 'Music', 'Art', 'Culture', 'Business', 'Education', 'Other']
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v),
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: TextStyle(color: Color(0xFF0F9D8A)),
                        filled: true,
                        fillColor: Color(0xFFF4F7FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.category, color: Color(0xFF0F9D8A)),
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickDate,
                            icon: Icon(Icons.calendar_today),
                            label: Text(_eventDate == null
                                ? 'Select date'
                                : DateFormat('dd/MM/yyyy').format(_eventDate!)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF0F9D8A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickTime,
                            icon: Icon(Icons.access_time),
                            label: Text(_eventTime == null
                                ? 'Select time'
                                : _eventTime!.format(context)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF0F9D8A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFF4F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFF0F9D8A).withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Event Type',
                            style: TextStyle(
                              color: Color(0xFF0F9D8A),
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: RadioListTile<String>(
                                  title: Text('Public', style: TextStyle(color: Color(0xFF123B5C))),
                                  value: 'public',
                                  groupValue: _eventType,
                                  onChanged: (v) => setState(() => _eventType = v as String),
                                  activeColor: Color(0xFF0F9D8A),
                                ),
                              ),
                              Expanded(
                                child: RadioListTile<String>(
                                  title: Text('Private', style: TextStyle(color: Color(0xFF123B5C))),
                                  value: 'private',
                                  groupValue: _eventType,
                                  onChanged: (v) => setState(() => _eventType = v as String),
                                  activeColor: Color(0xFF0F9D8A),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: Color(0xFFF4F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFF0F9D8A).withOpacity(0.3)),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.location_on, color: Color(0xFF0F9D8A), size: 28),
                        title: Text(
                          _selectedLocation == null
                              ? 'Select location on map'
                              : 'Selected location',
                          style: TextStyle(
                            color: Color(0xFF123B5C),
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: _selectedLocation != null
                            ? Text(
                                '${_selectedLocation!.latitude.toStringAsFixed(5)}, ${_selectedLocation!.longitude.toStringAsFixed(5)}',
                                style: TextStyle(color: Color(0xFF123B5C).withOpacity(0.7)),
                              )
                            : Text(
                                'Click to choose your event location',
                                style: TextStyle(color: Color(0xFF123B5C).withOpacity(0.7)),
                              ),
                        trailing: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Color(0xFF0F9D8A).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.map, color: Color(0xFF0F9D8A)),
                        ),
                        onTap: _pickLocation,
                      ),
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: Text('Create Event'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF0F9D8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      ),
                    ),
                  ],
                ),
              ),
                  ),
                ),
              ),
          ),
        ),
      ),
    );
  }
} 