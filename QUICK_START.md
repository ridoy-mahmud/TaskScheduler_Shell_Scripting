# Quick Start Guide - Task Scheduler

## First Time Setup

1. **Make the script executable** (if not already):
```bash
chmod +x task_scheduler.sh
```

2. **Run the application**:
```bash
./task_scheduler.sh
```

The application will automatically create the data directory at `~/.task_scheduler/` on first run.

## Quick Example Workflow

### 1. Add Your First Task
- Select option `1` from the main menu
- Enter task details:
  - Description: "Complete OS assignment"
  - Date: 2024-01-20 (or press Enter for today)
  - Time: 18:00
  - Priority: 1 (High)
  - Category: Study
  - Recurring: none
  - Reminder: y (yes)

### 2. View Your Tasks
- Select option `2` to see all pending tasks
- Select option `3` to view tasks for a specific date
- Select option `4` to view tasks by category

### 3. Set Up Reminders
- Select option `16` to start the reminder daemon
- The daemon will run in the background and notify you when reminders are due
- Select option `12` to manage reminder settings

### 4. Complete a Task
- Select option `9` to mark a task as complete
- View completed tasks with option `10`

## Common Tasks

### Daily Workflow
1. Start the reminder daemon (option 16) when you start your day
2. Add new tasks as they come up (option 1)
3. Check tasks for today (option 3)
4. Mark tasks complete as you finish them (option 9)

### Weekly Planning
1. Add all tasks for the week (option 1)
2. Use categories to organize (Work, Personal, Study, etc.)
3. Set priorities appropriately
4. Enable reminders for important tasks

### Task Management
- **Search**: Use option 6 to quickly find tasks
- **Edit**: Use option 7 to update task details
- **Statistics**: Use option 11 to see your productivity stats
- **Backup**: Use option 13 to export your tasks regularly

## Tips

- **Use categories**: Organize tasks by Work, Personal, Study, etc.
- **Set priorities**: Mark urgent tasks as High (1)
- **Enable reminders**: Always enable reminders for time-sensitive tasks
- **Start daemon**: Keep the reminder daemon running for automatic notifications
- **Regular backups**: Export tasks weekly to avoid data loss

## Notification Methods

### Terminal Method (Default)
- Works on all systems
- Uses terminal bell sound
- Notifications also saved to `~/.task_scheduler/notifications.txt`

### Desktop Notifications
- Requires `notify-send` (usually pre-installed on Linux desktops)
- Shows pop-up notifications
- Change in Settings (option 15) or Manage Reminders (option 12)

## Troubleshooting

**Reminders not working?**
- Make sure daemon is running (option 16)
- Check notification method in settings
- View notification history (option 12, then option 2)

**Can't see tasks?**
- Completed tasks are hidden in default views
- Use option 10 to see completed tasks
- Check date format (must be YYYY-MM-DD)

**Daemon won't start?**
- Check if already running
- Verify permissions in `~/.task_scheduler/`
- Check log file for errors

## File Locations

All data is stored in: `~/.task_scheduler/`
- `tasks.txt` - Your tasks
- `reminders.txt` - Reminder schedule
- `config.txt` - Settings
- `notifications.txt` - Notification history
- `scheduler.log` - Activity log

---

**Ready to get organized!** 🚀

