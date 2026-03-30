import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';
import '../services/api_service.dart';

class TaskEditScreen extends StatefulWidget {
  final Task? task;
  final List<Task> allTasks; // Used for "Blocked By" dropdown

  const TaskEditScreen({super.key, this.task, required this.allTasks});

  @override
  State<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends State<TaskEditScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  String _status = 'To-Do';
  int? _blockedBy;
  
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descriptionController = TextEditingController(text: widget.task?.description ?? '');
    
    if (widget.task != null) {
      _dueDate = widget.task!.dueDate;
      _status = widget.task!.status;
      _blockedBy = widget.task!.blockedBy;
    } else {
      _loadDraft();
    }
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _titleController.text = prefs.getString('draft_title') ?? '';
      _descriptionController.text = prefs.getString('draft_description') ?? '';
    });
  }

  Future<void> _saveDraft() async {
    if (widget.task == null && !_isSaving) { // Only save draft for new tasks when not actively saving to DB
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('draft_title', _titleController.text);
      await prefs.setString('draft_description', _descriptionController.text);
    }
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('draft_title');
    await prefs.remove('draft_description');
  }

  @override
  void dispose() {
    _saveDraft();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _saveTask() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSaving = true;
      });

      try {
        final newTask = Task(
          id: widget.task?.id,
          title: _titleController.text,
          description: _descriptionController.text,
          dueDate: _dueDate,
          status: _status,
          blockedBy: _blockedBy,
        );

        if (widget.task == null) {
          await _apiService.createTask(newTask);
          await _clearDraft(); // Clear draft on successful creation
        } else {
          await _apiService.updateTask(widget.task!.id!, newTask);
        }

        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving task: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter out the current task from the "Blocked By" dropdown options to prevent self-blocking
    final List<Task> availableBlockingTasks = widget.allTasks
        .where((t) => t.id != widget.task?.id && t.id != null)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'Create Task' : 'Edit Task'),
        leading: BackButton(
          onPressed: () {
            _saveDraft().then((_) => Navigator.pop(context));
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.isEmpty ? 'Please enter a title' : null,
                onChanged: (_) => _saveDraft(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                validator: (value) => value == null || value.isEmpty ? 'Please enter a description' : null,
                onChanged: (_) => _saveDraft(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text('Due Date: ${_dueDate.toIso8601String().split('T')[0]}'),
                  ),
                  TextButton(
                    onPressed: () => _selectDate(context),
                    child: const Text('Select Date'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Status'),
                value: _status,
                items: ['To-Do', 'In Progress', 'Done'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _status = newValue!;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                decoration: const InputDecoration(labelText: 'Blocked By (Optional)'),
                value: _blockedBy,
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  ...availableBlockingTasks.map((Task task) {
                    return DropdownMenuItem<int?>(
                      value: task.id,
                      child: Text(task.title),
                    );
                  }).toList(),
                ],
                onChanged: (newValue) {
                  setState(() {
                    _blockedBy = newValue;
                  });
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isSaving ? null : _saveTask,
                child: _isSaving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Saving...'),
                        ],
                      )
                    : const Text('Save Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
