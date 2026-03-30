import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../utils/debouncer.dart';
import 'task_edit_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final ApiService _apiService = ApiService();
  final _debouncer = Debouncer(milliseconds: 300);
  
  List<Task> _allTasks = [];
  List<Task> _filteredTasks = [];
  
  String _searchQuery = '';
  String _statusFilter = 'All';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final tasks = await _apiService.fetchTasks();
      setState(() {
        _allTasks = tasks;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredTasks = _allTasks.where((task) {
        final matchesStatus = _statusFilter == 'All' || task.status == _statusFilter;
        final matchesSearch = task.title.toLowerCase().contains(_searchQuery.toLowerCase());
        return matchesStatus && matchesSearch;
      }).toList();
    });
  }

  void _onSearchChanged(String query) {
    _debouncer.run(() {
      setState(() {
        _searchQuery = query;
        _applyFilters();
      });
    });
  }

  bool _isTaskBlocked(Task task) {
    if (task.blockedBy == null) return false;
    final blockingTask = _allTasks.firstWhere(
      (t) => t.id == task.blockedBy, 
      orElse: () => Task(title: '', description: '', dueDate: DateTime.now(), status: 'Done'), // if not found, assume unblocked
    );
    return blockingTask.status != 'Done' && blockingTask.id != null;
  }

  Future<void> _navigateAndRefresh(BuildContext context, [Task? task]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskEditScreen(task: task, allTasks: _allTasks),
      ),
    );
    _loadTasks();
  }

  Widget _buildHighlightedText(String text, String highlight) {
    if (highlight.isEmpty) {
      return Text(text, style: const TextStyle(fontWeight: FontWeight.bold));
    }
    
    final lowercaseText = text.toLowerCase();
    final lowercaseHighlight = highlight.toLowerCase();
    final parts = <TextSpan>[];
    
    int startIndex = 0;
    while (true) {
      final index = lowercaseText.indexOf(lowercaseHighlight, startIndex);
      if (index == -1) {
        parts.add(TextSpan(text: text.substring(startIndex)));
        break;
      }
      
      parts.add(TextSpan(text: text.substring(startIndex, index)));
      parts.add(TextSpan(
        text: text.substring(index, index + highlight.length),
        style: const TextStyle(backgroundColor: Colors.yellow, color: Colors.black),
      ));
      
      startIndex = index + highlight.length;
    }
    
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
        children: parts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flodo Task Manager'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTasks,
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search Tasks',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _statusFilter,
                  items: ['All', 'To-Do', 'In Progress', 'Done'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    if (newValue != null) {
                      setState(() {
                        _statusFilter = newValue;
                        _applyFilters();
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_errorMessage != null)
            Expanded(child: Center(child: Text('Error: $_errorMessage')))
          else
            Expanded(
              child: ListView.builder(
                itemCount: _filteredTasks.length,
                itemBuilder: (context, index) {
                  final task = _filteredTasks[index];
                  final isBlocked = _isTaskBlocked(task);
                  
                  return Card(
                    color: isBlocked ? Colors.grey[300] : Colors.white,
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      title: _buildHighlightedText(task.title, _searchQuery),
                      subtitle: Text('${task.status} - Due: ${task.dueDate.toIso8601String().split('T')[0]}'),
                      trailing: isBlocked ? const Icon(Icons.block, color: Colors.red) : null,
                      onTap: isBlocked ? null : () => _navigateAndRefresh(context, task),
                      onLongPress: () async {
                        // Optional delete functionality from list view
                        if (!isBlocked && task.id != null) {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Task?'),
                              content: const Text('Are you sure you want to delete this task?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _apiService.deleteTask(task.id!);
                            _loadTasks();
                          }
                        }
                      },
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateAndRefresh(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
