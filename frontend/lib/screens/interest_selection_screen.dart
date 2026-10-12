import 'package:flutter/material.dart';
import '../services/user_service.dart';

class InterestSelectionScreen extends StatefulWidget {
  final List<String> initialSelected;
  final void Function()? onSaved;
  const InterestSelectionScreen({Key? key, this.initialSelected = const [], this.onSaved}) : super(key: key);

  @override
  State<InterestSelectionScreen> createState() => _InterestSelectionScreenState();
}

class _InterestSelectionScreenState extends State<InterestSelectionScreen> {
  List<dynamic> allPreferences = [];
  List<String> selected = [];
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    selected = List<String>.from(widget.initialSelected);
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() => isLoading = true);
    try {
      final prefs = await UserService.getAllPreferences();
      setState(() {
        allPreferences = prefs;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading categories: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select at least one category.')),
      );
      return;
    }
    setState(() => isSaving = true);
    try {
      // We send the names, the backend expects the IDs
      final selectedIds = allPreferences
          .where((p) => selected.contains(p['name']))
          .map((p) => p['_id'])
          .toList();
      await UserService.updateProfile({'preferences': selectedIds});
      setState(() => isSaving = false);
      if (widget.onSaved != null) widget.onSaved!();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Interests saved!')),
      );
    } catch (e) {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Choose Your Interests'),
        backgroundColor: Color(0xFF123B5C),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFF123B5C)))
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select the categories that interest you the most. You can modify them later.',
                    style: TextStyle(fontSize: 16),
                  ),
                  SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: allPreferences.map<Widget>((pref) {
                      final name = pref['name'];
                      final isSelected = selected.contains(name);
                      return FilterChip(
                        label: Text(name),
                        selected: isSelected,
                        selectedColor: Color(0xFF0F9D8A),
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              selected.add(name);
                            } else {
                              selected.remove(name);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF123B5C),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: isSaving
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
} 