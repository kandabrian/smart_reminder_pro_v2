import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

// Ensure these imports point to your actual file locations
import '../../models/reminder.dart';
import '../../data/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/time_utils.dart';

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
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  late DateTime _dateTime;
  late int _priority;
  late RepeatType _repeatType;
  late int _repeatInterval;
  String? _category;

  // Location
  double? _latitude;
  double? _longitude;
  String? _locationName;
  bool _isGettingLocation = false;

  final List<String> _categories = [
    'Personal',
    'Work',
    'Shopping',
    'Health',
    'Finance',
    'Education',
    'Social',
    'Other'
  ];

  final List<IconData> _categoryIcons = [
    Icons.person_rounded,
    Icons.work_rounded,
    Icons.shopping_cart_rounded,
    Icons.favorite_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.school_rounded,
    Icons.people_rounded,
    Icons.category_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _initializeFromReminder();
  }

  void _initializeFromReminder() {
    final reminder = widget.reminder;

    _titleController.text = reminder?.title ?? '';
    _descriptionController.text = reminder?.description ?? '';
    _dateTime = reminder?.dateTime ?? DateTime.now().add(const Duration(hours: 1));
    _priority = reminder?.priority ?? 2;
    _repeatType = reminder != null ? RepeatType.values[reminder.repeatType] : RepeatType.none;
    _repeatInterval = reminder?.repeatInterval ?? 1;
    _category = reminder?.category;
    _latitude = reminder?.latitude;
    _longitude = reminder?.longitude;
    _locationName = reminder?.locationName;
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppConstants.borderRadiusLarge)),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _dateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dateTime.hour,
          _dateTime.minute,
        );
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppConstants.borderRadiusLarge)),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _dateTime = DateTime(
          _dateTime.year,
          _dateTime.month,
          _dateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final position = await LocationService.instance.getCurrentLocation();
      if (position != null && mounted) {
        final address = await LocationService.instance.getAddressFromLatLng(
          position.latitude,
          position.longitude,
        );

        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
          _locationName = address ?? 'Current Location';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to get current location'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  void _clearLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationName = null;
    });
  }

  void _saveReminder() {
    if (!_formKey.currentState!.validate()) return;

    final reminder = Reminder(
      id: widget.reminder?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      dateTime: _dateTime,
      priority: _priority,
      category: _category,
      repeatType: _repeatType.index,
      repeatInterval: _repeatInterval,
      latitude: _latitude,
      longitude: _longitude,
      locationName: _locationName,
    );

    widget.onSave(reminder);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.reminder != null;

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 500,
          maxHeight: 700,
        ),
        decoration: AppTheme.glassDecoration(
          borderRadius: AppConstants.borderRadiusLarge,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withOpacity(0.1),
                          Colors.transparent,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                          ),
                          child: Icon(
                            isEditing ? Icons.edit_rounded : Icons.add_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Edit Reminder' : 'New Reminder',
                                style: GoogleFonts.outfit(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                'Never forget what matters',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ],
                    ),
                  ),

                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title
                          Text(
                            'Title *',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: AppTheme.glassDecoration(
                              borderRadius: AppConstants.borderRadiusLarge,
                            ),
                            child: TextFormField(
                              controller: _titleController,
                              style: GoogleFonts.inter(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'What do you need to remember?',
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.all(20),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter a title';
                                }
                                if (value.trim().length > AppConstants.maxReminderTitleLength) {
                                  return 'Title is too long';
                                }
                                return null;
                              },
                              maxLength: AppConstants.maxReminderTitleLength,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Description
                          Text(
                            'Description',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: AppTheme.glassDecoration(
                              borderRadius: AppConstants.borderRadiusLarge,
                            ),
                            child: TextFormField(
                              controller: _descriptionController,
                              style: GoogleFonts.inter(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Add more details...',
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.all(20),
                              ),
                              maxLines: 3,
                              maxLength: AppConstants.maxReminderDescriptionLength,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Date & Time
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Date',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      decoration: AppTheme.glassDecoration(
                                        borderRadius: AppConstants.borderRadiusLarge,
                                      ),
                                      child: InkWell(
                                        onTap: _selectDate,
                                        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                                        child: Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today_rounded,
                                                color: Theme.of(context).colorScheme.primary,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  DateFormat('EEEE, MMMM dd, yyyy').format(_dateTime),
                                                  style: GoogleFonts.inter(
                                                    color: Theme.of(context).colorScheme.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Time',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      decoration: AppTheme.glassDecoration(
                                        borderRadius: AppConstants.borderRadiusLarge,
                                      ),
                                      child: InkWell(
                                        onTap: _selectTime,
                                        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                                        child: Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.access_time_rounded,
                                                color: Theme.of(context).colorScheme.primary,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  DateFormat('hh:mm a').format(_dateTime),
                                                  style: GoogleFonts.inter(
                                                    color: Theme.of(context).colorScheme.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Priority
                          Text(
                            'Priority',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildPriorityButton(1, 'Low', AppTheme.successColor),
                              const SizedBox(width: 12),
                              _buildPriorityButton(2, 'Medium', AppTheme.warningColor),
                              const SizedBox(width: 12),
                              _buildPriorityButton(3, 'High', AppTheme.errorColor),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Category
                          Text(
                            'Category',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(_categories.length, (index) {
                              final category = _categories[index];
                              final isSelected = _category == category;
                              return ChoiceChip(
                                label: Text(category),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    _category = selected ? category : null;
                                  });
                                },
                                avatar: Icon(_categoryIcons[index], size: 18),
                                selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                                backgroundColor: Theme.of(context).cardColor,
                                labelStyle: GoogleFonts.inter(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 24),

                          // Repeat Settings
                          Text(
                            'Repeat',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            decoration: AppTheme.glassDecoration(
                              borderRadius: AppConstants.borderRadiusLarge,
                            ),
                            child: DropdownButtonFormField<RepeatType>(
                              value: _repeatType,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 20),
                              ),
                              items: RepeatType.values.map((type) {
                                return DropdownMenuItem(
                                  value: type,
                                  child: Text(
                                    type.name.toUpperCase(),
                                    style: GoogleFonts.inter(
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _repeatType = value);
                                }
                              },
                            ),
                          ),

                          if (_repeatType != RepeatType.none) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Repeat every',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: _repeatInterval > 1
                                      ? () => setState(() => _repeatInterval--)
                                      : null,
                                  icon: Icon(
                                    Icons.remove_circle_outline,
                                    color: _repeatInterval > 1
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: AppTheme.glassDecoration(
                                    borderRadius: AppConstants.borderRadiusLarge,
                                  ),
                                  child: Text(
                                    '$_repeatInterval ${_repeatType.name}${_repeatInterval > 1 ? 's' : ''}',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setState(() => _repeatInterval++),
                                  icon: Icon(
                                    Icons.add_circle_outline,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 24),

                          // Location
                          Text(
                            'Location (Optional)',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (_locationName != null)
                            Container(
                              decoration: AppTheme.glassDecoration(
                                borderRadius: AppConstants.borderRadiusLarge,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      color: AppTheme.successColor,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selected Location',
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                            ),
                                          ),
                                          Text(
                                            _locationName!,
                                            style: GoogleFonts.inter(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context).colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _clearLocation,
                                      icon: const Icon(Icons.clear_rounded),
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          const SizedBox(height: 16),

                          ElevatedButton.icon(
                            onPressed: _isGettingLocation ? null : _getCurrentLocation,
                            icon: _isGettingLocation
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                                : const Icon(Icons.my_location_rounded),
                            label: Text(_isGettingLocation ? 'Getting Location...' : 'Use Current Location'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer Buttons
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _saveReminder,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 56),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                              ),
                            ),
                            child: Text(
                              isEditing ? 'Save Changes' : 'Create Reminder',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityButton(int level, String label, Color color) {
    final isSelected = _priority == level;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _priority = level),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
            border: Border.all(
              color: isSelected ? color : Theme.of(context).dividerColor,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          ),
          child: Column(
            children: [
              Icon(
                Icons.flag_rounded,
                color: isSelected ? color : Theme.of(context).disabledColor,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? color : Theme.of(context).disabledColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}