import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/services/location_service.dart';
import '../../models/reminder.dart';
import '../../core/services/log_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class AddEditReminderDialog extends StatefulWidget {
  final Reminder? reminder;
  final Function(Reminder) onSave;

  const AddEditReminderDialog({
    super.key,
    this.reminder,
    required this.onSave,
  });

  @override
  State<AddEditReminderDialog> createState() => _AddEditReminderDialogState();
}

class _AddEditReminderDialogState extends State<AddEditReminderDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  DateTime? _selectedDateTime;
  int _priority = 1; // 1: Low, 2: Medium, 3: High
  String? _category;
  double? _latitude;
  double? _longitude;
  String? _locationName;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.reminder?.title ?? '');
    _descriptionController = TextEditingController(text: widget.reminder?.description ?? '');
    _selectedDateTime = widget.reminder?.dateTime;
    _priority = widget.reminder?.priority ?? 1;
    _category = widget.reminder?.category;
    _latitude = widget.reminder?.latitude;
    _longitude = widget.reminder?.longitude;
    _locationName = widget.reminder?.locationName;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _setLoading(bool loading) {
    if (mounted) {
      setState(() => _isLoading = loading);
    }
  }

  Future<void> _pickDateTime() async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
    );

    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime ?? now),
      );

      if (pickedTime != null && mounted) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _pickLocation() async {
    FocusScope.of(context).unfocus();
    _setLoading(true);

    try {
      final position = await LocationService.instance.getCurrentLocation();

      if (!mounted) return;

      if (position == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to get current location. Check permissions.')),
        );
        return;
      }

      final address = await LocationService.instance.getAddressFromLatLng(
        position.latitude,
        position.longitude,
      );

      if (mounted) {
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _locationName = address ?? 'Unknown Location';
        });
      }
    } catch (e, stackTrace) {
      LogService.error('Failed to pick location', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      _setLoading(false);
    }
  }

  void _showPriorityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Set Priority',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            _buildPriorityOption(3, 'High', 'Urgent and important', Icons.priority_high_rounded),
            _buildPriorityOption(2, 'Medium', 'Important but not urgent', Icons.remove_rounded),
            _buildPriorityOption(1, 'Low', 'Can wait', Icons.low_priority_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityOption(int priority, String label, String description, IconData icon) {
    final isSelected = _priority == priority;
    final color = Color(AppConstants.getPriorityColor(priority));

    return InkWell(
      onTap: () {
        setState(() => _priority = priority);
        Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? color : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: color, size: 24),
          ],
        ),
      ),
    );
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Select Category',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 300,
              child: ListView(
                children: [
                  ...AppConstants.defaultCategories.map((cat) => _buildCategoryOption(cat)),
                  _buildCategoryOption(null, label: 'None', icon: Icons.clear_rounded),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryOption(String? category, {String? label, IconData? icon}) {
    final displayLabel = label ?? category ?? 'None';
    final isSelected = _category == category;
    final categoryIcon = icon ?? _getCategoryIcon(category);

    return InkWell(
      onTap: () {
        setState(() => _category = category);
        Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(categoryIcon, color: AppTheme.primaryColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                displayLabel,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppTheme.primaryColor : null,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 20),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'Personal': return Icons.person_rounded;
      case 'Work': return Icons.work_rounded;
      case 'Shopping': return Icons.shopping_cart_rounded;
      case 'Health': return Icons.local_hospital_rounded;
      case 'Finance': return Icons.attach_money_rounded;
      case 'Education': return Icons.school_rounded;
      case 'Social': return Icons.people_rounded;
      case 'Other': return Icons.category_rounded;
      default: return Icons.label_rounded;
    }
  }

  void _saveReminder() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState!.validate()) {
      final reminder = widget.reminder != null
          ? widget.reminder!.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dateTime: _selectedDateTime ?? widget.reminder!.dateTime,
        priority: _priority,
        category: _category,
        latitude: _latitude,
        longitude: _longitude,
        locationName: _locationName,
      )
          : Reminder(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dateTime: _selectedDateTime ?? DateTime.now().add(const Duration(minutes: 1)),
        priority: _priority,
        category: _category,
        repeatType: 0,
        repeatInterval: 1,
        latitude: _latitude,
        longitude: _longitude,
        locationName: _locationName,
      );

      widget.onSave(reminder);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isEditing = widget.reminder != null;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 24,
        right: 24,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Progress Bar
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16.0),
                  child: LinearProgressIndicator(
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                  ),
                ),

              Text(
                isEditing ? 'Edit Reminder' : 'New Reminder',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),

              // Title Field
              TextFormField(
                controller: _titleController,
                maxLength: 50,
                textCapitalization: TextCapitalization.sentences,
                enabled: !_isLoading,
                style: GoogleFonts.inter(),
                decoration: InputDecoration(
                  labelText: 'Title',
                  hintText: 'What needs to be done?',
                  prefixIcon: const Icon(Icons.title_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => (value == null || value.isEmpty) ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 12),

              // Description Field
              TextFormField(
                controller: _descriptionController,
                maxLength: 250,
                maxLines: 3,
                enabled: !_isLoading,
                style: GoogleFonts.inter(),
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  alignLabelWithHint: true,
                  prefixIcon: const Icon(Icons.notes_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Date & Time
              _buildActionTile(
                icon: Icons.calendar_today_rounded,
                color: AppTheme.infoColor,
                label: _selectedDateTime == null
                    ? 'Set Date & Time'
                    : DateFormat('EEE, MMM d, y • hh:mm a').format(_selectedDateTime!),
                onTap: _isLoading ? () {} : _pickDateTime,
              ),
              const SizedBox(height: 12),

              // Priority
              _buildActionTile(
                icon: Icons.flag_rounded,
                color: Color(AppConstants.getPriorityColor(_priority)),
                label: '${AppConstants.getPriorityLabel(_priority)} Priority',
                onTap: _isLoading ? () {} : _showPriorityPicker,
              ),
              const SizedBox(height: 12),

              // Category
              _buildActionTile(
                icon: _getCategoryIcon(_category),
                color: AppTheme.primaryColor,
                label: _category ?? 'Select Category',
                trailing: _category != null
                    ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: _isLoading ? null : () => setState(() => _category = null),
                )
                    : null,
                onTap: _isLoading ? () {} : _showCategoryPicker,
              ),
              const SizedBox(height: 12),

              // Location
              _buildActionTile(
                icon: Icons.location_on_rounded,
                color: AppTheme.errorColor,
                label: _locationName ?? 'Add Location',
                trailing: _locationName != null
                    ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: _isLoading
                      ? null
                      : () => setState(() {
                    _locationName = null;
                    _latitude = null;
                    _longitude = null;
                  }),
                )
                    : null,
                onTap: _isLoading ? () {} : _pickLocation,
              ),

              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveReminder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        isEditing ? 'Update' : 'Create',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
              if (trailing != null)
                trailing
              else
                Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }
}