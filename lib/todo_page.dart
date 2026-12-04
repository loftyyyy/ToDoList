import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'task.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _titleController = TextEditingController();
  final _inputFocus = FocusNode();
  final _tasks = FirebaseFirestore.instance.collection('tasks');
  Stream<QuerySnapshot<Map<String, dynamic>>>? _taskStream;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _listen() {
    // Ascending createdAt keeps tasks in creation order.
    _taskStream = _tasks.orderBy('createdAt').snapshots();
  }

  Future<void> _addTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showMessage('Enter a task before adding it.');
      _inputFocus.requestFocus();
      return;
    }

    // Clear immediately; Firestore local snapshots paint the row before server ack.
    _titleController.clear();
    _inputFocus.requestFocus();
    try {
      await _tasks.add({
        'title': title,
        'completed': false,
        'createdAt': Timestamp.now(),
      });
    } catch (_) {
      if (!mounted) return;
      // Restore typed text only when the user has not started another task.
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = title;
      }
      _showMessage('Could not add task. Check your connection and try again.');
    }
  }

  Future<void> _toggleTask(Task task) async {
    // Row tap gives a quick completion shortcut; the edit dialog exposes the field too.
    try {
      await _tasks.doc(task.id).update({'completed': !task.completed});
    } catch (_) {
      if (mounted) _showMessage('Could not update task.');
    }
  }

  Future<void> _editTask(Task task) async {
    final result = await showDialog<({String title, bool completed})>(
      context: context,
      builder: (_) => _EditTaskDialog(task: task),
    );
    if (result == null || !mounted) return;

    // Title and completion change together, so one update keeps the document consistent.
    try {
      await _tasks.doc(task.id).update({
        'title': result.title,
        'completed': result.completed,
      });
    } catch (_) {
      if (mounted) _showMessage('Could not save changes.');
    }
  }

  Future<void> _deleteTask(Task task) async {
    // Deletion is permanent, so require explicit confirmation first.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _tasks.doc(task.id).delete();
    } catch (_) {
      if (mounted) _showMessage('Could not delete task.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Labexam2_Jornadal',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            letterSpacing: -0.2,
          ),
        ),
        titleSpacing: 20,
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 50,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: TextField(
                              controller: _titleController,
                              focusNode: _inputFocus,
                              textInputAction: TextInputAction.done,
                              textAlignVertical: TextAlignVertical.center,
                              onSubmitted: (_) => _addTask(),
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.ink,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Add a new task...',
                                hintStyle: TextStyle(
                                  fontSize: 15,
                                  color: AppColors.hint,
                                ),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Tooltip(
                          message: 'Add task',
                          child: Material(
                            color: AppColors.teal,
                            borderRadius: BorderRadius.circular(10),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _addTask,
                              child: const SizedBox(
                                width: 50,
                                child: Icon(Icons.add, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(child: _buildTaskList()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskList() {
    // One builder covers loading, stream errors, empty results, and the task list.
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _taskStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _MessageState(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load tasks',
            subtitle: 'Check your connection and try again.',
            action: TextButton(
              onPressed: () => setState(_listen),
              child: const Text('Retry'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.teal,
            ),
          );
        }

        final tasks = snapshot.data!.docs
            .map((doc) => Task.fromMap(doc.id, doc.data()))
            .toList();
        if (tasks.isEmpty) {
          return const _MessageState(
            icon: Icons.task_alt_outlined,
            title: 'No tasks yet',
            subtitle: 'Add your first task above.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: tasks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final task = tasks[index];
            return _TaskTile(
              task: task,
              onToggle: () => _toggleTask(task),
              onEdit: () => _editTask(task),
              onDelete: () => _deleteTask(task),
            );
          },
        );
      },
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    color: task.completed ? AppColors.hint : AppColors.ink,
                    decoration: task.completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Edit task',
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.edit,
                ),
              ),
              IconButton(
                tooltip: 'Delete task',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: AppColors.hint),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.hint),
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}

class _EditTaskDialog extends StatefulWidget {
  const _EditTaskDialog({required this.task});

  final Task task;

  @override
  State<_EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<_EditTaskDialog> {
  late final TextEditingController _controller;
  late bool _completed;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.task.title)
      ..selection = TextSelection.collapsed(offset: widget.task.title.length);
    _completed = widget.task.completed;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final title = _controller.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Task cannot be empty.');
      return;
    }
    Navigator.of(context).pop((title: title, completed: _completed));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit task'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              hintText: 'Task name',
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _completed,
            onChanged: (value) => setState(() => _completed = value),
            title: Text(_completed ? 'Completed' : 'Not completed'),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
