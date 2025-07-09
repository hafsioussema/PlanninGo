import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'map_picker_screen.dart';
import '../config.dart';
import '../services/auth_service.dart';
import 'dart:convert';
import 'dart:ui';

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
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();

  File? _thumbnail;
  List<File> _images = [];
  DateTime? _eventDate;
  TimeOfDay? _eventTime;
  String? _category;
  String _eventType = 'public';
  List<String> _repeatDays = [];
  LatLng? _selectedLocation;
  bool _showAddress = false;

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      final e = widget.event!;
      _titleController.text = e['title'] ?? '';
      _descController.text = e['description'] ?? '';
      _cityController.text = e['city'] ?? '';
      _addressController.text = e['address'] ?? '';
      _priceController.text = e['price']?.toString() ?? '';
      _category = e['category'];
      _eventType = e['eventType'] ?? 'public';
      _showAddress = e['showAddress'] ?? false;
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
      if (e['repeat'] != null && e['repeat']['days'] != null) {
        _repeatDays = List<String>.from(e['repeat']['days']);
      }
      // Pour l'édition, on ne pré-remplit pas les images locales
    }
  }

  Future<void> _pickThumbnail() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _thumbnail = File(picked.path));
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked != null) setState(() => _images = picked.map((e) => File(e.path)).toList());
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
    print('DEBUG: _submit called');
    try {
      final user = await AuthService.getUser();
      print('USER DEBUG: ' + user.toString());
      if (user == null || user['_id'] == null) {
        print('USER NULL OR NO _id');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Utilisateur non connecté.')));
        return;
      }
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

      request.fields['title'] = _titleController.text;
      request.fields['description'] = _descController.text;
      request.fields['category'] = _category ?? '';
      request.fields['date'] = eventDateTime.toIso8601String();
      request.fields['eventType'] = _eventType;
      request.fields['city'] = _cityController.text;
      request.fields['address'] = _addressController.text;
      request.fields['showAddress'] = _showAddress.toString();
      request.fields['price'] = _priceController.text;
      request.fields['repeat'] = '{"enabled":${_repeatDays.isNotEmpty},"days":${_repeatDays.toString()}}';
      request.fields['creator'] = creatorId;
      if (_selectedLocation != null) {
        request.fields['latitude'] = _selectedLocation!.latitude.toString();
        request.fields['longitude'] = _selectedLocation!.longitude.toString();
      }

      print('FIELDS DEBUG: ' + request.fields.toString());

      if (_thumbnail != null) {
        request.files.add(await http.MultipartFile.fromPath('thumbnail', _thumbnail!.path));
      }
      for (var img in _images) {
        request.files.add(await http.MultipartFile.fromPath('images', img.path));
      }

      showDialog(context: context, barrierDismissible: false, builder: (_) => Center(child: CircularProgressIndicator()));
      var response = await request.send();
      Navigator.of(context).pop();

      print('RESPONSE STATUS: ' + response.statusCode.toString());
      final responseBody = await response.stream.bytesToString();
      print('RESPONSE BODY: ' + responseBody);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Événement modifié !' : 'Événement créé !')));
        Navigator.of(context).pop(data['activity']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur lors de la soumission')));
      }
    } catch (e, stack) {
      print('EXCEPTION in _submit: ' + e.toString());
      print(stack);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur interne: ' + e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xFF6C63FF)),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Annuler',
        ),
        title: Text(
          widget.event != null ? 'Modifier un événement' : 'Créer un événement',
          style: TextStyle(color: Color(0xFF6C63FF)),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E2B5F), Color(0xFF6C63FF), Color(0xFFB993FF)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: Card(
              color: Colors.white.withOpacity(0.18),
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
                              child: Center(child: Text('Ajouter une miniature')),
                            )
                          : Image.file(_thumbnail!, height: 120),
                    ),
                    SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _pickImages,
                      child: Text('Ajouter des images'),
                    ),
                    Wrap(
                      children: _images.map((img) => Image.file(img, width: 60, height: 60)).toList(),
                    ),
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Titre',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.title, color: Color(0xFF6C63FF)),
                      ),
                      style: TextStyle(color: Colors.deepPurple),
                    ),
                    TextFormField(
                      controller: _descController,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.description, color: Color(0xFF6C63FF)),
                      ),
                      style: TextStyle(color: Colors.deepPurple),
                    ),
                    TextFormField(
                      controller: _cityController,
                      decoration: InputDecoration(
                        labelText: 'Ville',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.location_on, color: Color(0xFF6C63FF)),
                      ),
                      style: TextStyle(color: Colors.deepPurple),
                    ),
                    TextFormField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        labelText: 'Adresse',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.location_on, color: Color(0xFF6C63FF)),
                      ),
                      style: TextStyle(color: Colors.deepPurple),
                    ),
                    SwitchListTile(
                      title: Text('Afficher l\'adresse'),
                      value: _showAddress,
                      onChanged: (val) => setState(() => _showAddress = val),
                    ),
                    TextFormField(
                      controller: _priceController,
                      decoration: InputDecoration(
                        labelText: 'Prix',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.attach_money, color: Color(0xFF6C63FF)),
                      ),
                      style: TextStyle(color: Colors.deepPurple),
                    ),
                    DropdownButtonFormField<String>(
                      value: _category,
                      items: ['Sport', 'Musique', 'Art', 'Autre']
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v),
                      decoration: InputDecoration(
                        labelText: 'Catégorie',
                        labelStyle: TextStyle(color: Color(0xFF6C63FF)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        prefixIcon: Icon(Icons.category, color: Color(0xFF6C63FF)),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _pickDate,
                            child: Text(_eventDate == null
                                ? 'Choisir la date'
                                : DateFormat('dd/MM/yyyy').format(_eventDate!)),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _pickTime,
                            child: Text(_eventTime == null
                                ? 'Choisir l\'heure'
                                : _eventTime!.format(context)),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text('Type:'),
                        Radio(
                          value: 'public',
                          groupValue: _eventType,
                          onChanged: (v) => setState(() => _eventType = v as String),
                        ),
                        Text('Public'),
                        Radio(
                          value: 'private',
                          groupValue: _eventType,
                          onChanged: (v) => setState(() => _eventType = v as String),
                        ),
                        Text('Privé'),
                      ],
                    ),
                    Wrap(
                      children: ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((day) {
                        final selected = _repeatDays.contains(day);
                        return ChoiceChip(
                          label: Text(day),
                          selected: selected,
                          onSelected: (val) {
                            setState(() {
                              if (selected) {
                                _repeatDays.remove(day);
                              } else {
                                _repeatDays.add(day);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 10),
                    ListTile(
                      title: Text(_selectedLocation == null
                          ? 'Sélectionner la localisation sur la carte'
                          : 'Localisation: ${_selectedLocation!.latitude.toStringAsFixed(5)}, ${_selectedLocation!.longitude.toStringAsFixed(5)}'),
                      trailing: Icon(Icons.map),
                      onTap: _pickLocation,
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _submit,
                      child: Text('Créer l\'événement'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF6C63FF),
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
    );
  }
} 