# Task Scheduler - Task Management System

A comprehensive, user-friendly task scheduler application built with shell scripting for Operating System lab course project. This tool helps you schedule, manage, and get reminders for your daily tasks.

**Two versions available:**
- **CLI Version** (`task_scheduler.sh`) - Terminal-based interface
- **GUI Version** (`task_scheduler_gui.sh`) - Graphical user interface using zenity

## Features

### Core Features
- ✅ **Add Tasks**: Create tasks with description, date, time, priority, category, and recurrence
- 📋 **View Tasks**: Multiple viewing options (all tasks, by date, by category, by priority)
- 🔍 **Search Tasks**: Quick search functionality to find tasks
- ✏️ **Edit Tasks**: Modify existing task details
- 🗑️ **Delete Tasks**: Remove tasks you no longer need
- ✅ **Mark Complete**: Track task completion
- 📊 **Statistics**: View comprehensive task statistics
- 🔔 **Reminders**: Get notified before tasks are due
- 🔄 **Recurring Tasks**: Set up daily, weekly, or monthly recurring tasks
- 💾 **Export/Import**: Backup and restore your tasks

### Advanced Features
- **Priority System**: High, Medium, Low priority levels
- **Category Management**: Organize tasks by categories
- **Reminder Daemon**: Background process for automatic reminders
- **Multiple Notification Methods**: Terminal bell or desktop notifications (notify-send)
- **Task Statistics**: View completion rates, priority breakdown, and category distribution
- **Logging**: Complete activity logging for debugging and tracking

## Installation

### CLI Version

1. Make sure the script is executable:
```bash
chmod +x task_scheduler.sh
```

2. Run the application:
```bash
./task_scheduler.sh
```

### GUI Version

1. Install zenity (if not already installed):
```bash
# Ubuntu/Debian
sudo apt-get install zenity

# Fedora/RHEL
sudo yum install zenity

# Arch Linux
sudo pacman -S zenity
```

2. Make sure the script is executable:
```bash
chmod +x task_scheduler_gui.sh
```

3. Run the application:
```bash
./task_scheduler_gui.sh
```

**Note:** Both versions share the same data directory (`~/.task_scheduler/`), so you can use either version and your tasks will be available in both!

## Usage Guide

### Starting the Application

Simply run:
```bash
./task_scheduler.sh
```

The application will create a data directory at `~/.task_scheduler/` on first run to store your tasks and configuration.

### Main Menu Options

1. **Add New Task**: Create a new task with all details
2. **View All Tasks**: See all pending tasks
3. **View Tasks by Date**: Filter tasks for a specific date
4. **View Tasks by Category**: View tasks grouped by category
5. **View Tasks by Priority**: Filter by priority level (High/Medium/Low)
6. **Search Tasks**: Search tasks by description or category
7. **Edit Task**: Modify existing task details
8. **Delete Task**: Remove a task permanently
9. **Mark Task as Complete**: Mark tasks as done
10. **View Completed Tasks**: See your completed tasks
11. **View Statistics**: Get insights about your tasks
12. **Manage Reminders**: Configure reminder settings
13. **Export Tasks**: Backup your tasks to a file
14. **Import Tasks**: Restore tasks from a backup
15. **Settings**: Configure application settings
16. **Start Reminder Daemon**: Start background reminder service
17. **Stop Reminder Daemon**: Stop the reminder service
0. **Exit**: Quit the application

### Adding a Task

When adding a task, you'll be prompted for:
- **Description**: What the task is about (required)
- **Date**: When the task is due (format: YYYY-MM-DD, defaults to today)
- **Time**: What time the task is due (format: HH:MM, optional)
- **Priority**: 1 (High), 2 (Medium), or 3 (Low)
- **Category**: Organize tasks (e.g., Work, Personal, Study)
- **Recurring**: Set as daily, weekly, monthly, or none
- **Reminder**: Enable/disable reminder notification

### Reminder System

The reminder system notifies you before tasks are due:
- Default reminder time: 15 minutes before task time
- Configurable reminder time in settings
- Two notification methods:
  - **Terminal**: Uses terminal bell (works everywhere)
  - **Notify**: Uses `notify-send` (requires desktop environment)

### Reminder Daemon

The reminder daemon runs in the background to check for due reminders:
- Start it using option 16 from the main menu
- It automatically checks every minute for due reminders
- Reminders are sent when the reminder time is reached
- Stop it using option 17 when not needed

### Recurring Tasks

When you mark a recurring task as complete, a new task is automatically created:
- **Daily**: Next day at the same time
- **Weekly**: Same day next week
- **Monthly**: Same day next month

### Export/Import

- **Export**: Creates a backup file of all your tasks
- **Import**: Restores tasks from a backup file (merges with existing tasks)

## File Structure

The application stores data in `~/.task_scheduler/`:
- `tasks.txt`: All tasks data
- `reminders.txt`: Reminder schedule
- `config.txt`: Application configuration
- `daemon.pid`: Reminder daemon process ID
- `scheduler.log`: Activity log file

## Task Data Format

Tasks are stored in a pipe-delimited format:
```
ID|Description|Date|Time|Priority|Category|Recurring|Status|Created|Reminder
```

Example:
```
1|Complete OS assignment|2024-01-15|14:30|1|Study|none|pending|2024-01-10 10:00:00|yes
```

## Examples

### Example 1: Adding a Study Task
```
Description: Complete Operating System assignment
Date: 2024-01-20
Time: 18:00
Priority: 1 (High)
Category: Study
Recurring: none
Reminder: yes
```

### Example 2: Adding a Recurring Task
```
Description: Team meeting
Date: 2024-01-15
Time: 10:00
Priority: 2 (Medium)
Category: Work
Recurring: weekly
Reminder: yes
```

## Tips for Best Use

1. **Use Categories**: Organize tasks by categories (Work, Personal, Study, etc.)
2. **Set Priorities**: Mark important tasks as High priority
3. **Enable Reminders**: Always enable reminders for time-sensitive tasks
4. **Start Daemon**: Keep the reminder daemon running for automatic notifications
5. **Regular Backups**: Export your tasks regularly to avoid data loss
6. **Use Recurring Tasks**: For regular activities, use recurring tasks to save time

## Troubleshooting

### Reminder Notifications Not Working
- Make sure the reminder daemon is running (option 16)
- Check notification method in settings
- For desktop notifications, ensure `notify-send` is installed

### Daemon Not Starting
- Check if another instance is already running
- Verify you have write permissions in `~/.task_scheduler/`
- Check the log file for errors

### Tasks Not Showing
- Verify the task status (completed tasks are hidden in default views)
- Check date format (must be YYYY-MM-DD)
- Use "View Completed Tasks" to see completed items

## Technical Details

- **Language**: Bash Shell Script
- **Compatibility**: Linux/Unix systems with bash
- **Dependencies**: 
  - `bash` (version 4.0+)
  - `date` command
  - `notify-send` (optional, for desktop notifications)
- **Data Storage**: Text-based file storage
- **Process Management**: Background daemon for reminders

## Project Information

This is a project for Operating System lab course demonstrating:
- Shell scripting proficiency
- Process management (daemon)
- File I/O operations
- User interface design in terminal
- System integration (notifications)

## License

Educational project for Operating System lab course.

## Author

Operating System Lab Project

---

**Enjoy managing your tasks efficiently!** 🎯

