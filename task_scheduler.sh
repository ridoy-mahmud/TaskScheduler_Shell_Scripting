#!/bin/bash

# ============================================================================
# Task Scheduler - A comprehensive terminal-based task management system
# ============================================================================
# Author: Operating System Lab Project
# Description: Advanced task scheduler with reminders and notifications
# ============================================================================

# Color codes for better UI
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Configuration
TASKS_DIR="$HOME/.task_scheduler"
TASKS_FILE="$TASKS_DIR/tasks.txt"
REMINDERS_FILE="$TASKS_DIR/reminders.txt"
CONFIG_FILE="$TASKS_DIR/config.txt"
DAEMON_PID_FILE="$TASKS_DIR/daemon.pid"
LOG_FILE="$TASKS_DIR/scheduler.log"

# Initialize directories and files
init_scheduler() {
    mkdir -p "$TASKS_DIR"
    touch "$TASKS_FILE" "$REMINDERS_FILE" "$CONFIG_FILE" "$TASKS_DIR/notifications.txt"
    
    # Set default notification method if not set
    if ! grep -q "NOTIFICATION_METHOD" "$CONFIG_FILE" 2>/dev/null; then
        echo "NOTIFICATION_METHOD=terminal" >> "$CONFIG_FILE"
    fi
    
    # Set default reminder time (minutes before task)
    if ! grep -q "REMINDER_TIME" "$CONFIG_FILE" 2>/dev/null; then
        echo "REMINDER_TIME=15" >> "$CONFIG_FILE"
    fi
}

# Load configuration
load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        source "$CONFIG_FILE"
    fi
}

# Logging function
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Display CPU and RAM utilization
show_resource_usage() {
    local script_pid=$$
    
    # Get CPU usage for this script process
    local cpu_usage="0.0"
    if command -v ps >/dev/null 2>&1; then
        cpu_usage=$(ps -p $script_pid -o %cpu --no-headers 2>/dev/null | tr -d ' ' | head -1)
        [ -z "$cpu_usage" ] && cpu_usage="0.0"
    fi
    
    # Get RAM usage for this script process
    local ram_usage="0.0"
    local ram_unit="KB"
    if command -v ps >/dev/null 2>&1; then
        local ram_kb=$(ps -p $script_pid -o rss --no-headers 2>/dev/null | tr -d ' ' | head -1)
        if [ -n "$ram_kb" ] && [ "$ram_kb" != "0" ] && [ "$ram_kb" != "" ]; then
            # Check if ram_kb is numeric
            if [[ "$ram_kb" =~ ^[0-9]+$ ]]; then
                if [ $ram_kb -gt 1024 ]; then
                    ram_usage=$(awk "BEGIN {printf \"%.2f\", $ram_kb/1024}")
                    ram_unit="MB"
                else
                    ram_usage="$ram_kb"
                    ram_unit="KB"
                fi
            fi
        fi
    fi
    
    # Get system-wide CPU usage
    local system_cpu="0.0"
    if command -v top >/dev/null 2>&1; then
        system_cpu=$(top -bn1 | grep -i "cpu(s)" | head -1 | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}' 2>/dev/null)
        [ -z "$system_cpu" ] && system_cpu="0.0"
    elif command -v vmstat >/dev/null 2>&1; then
        system_cpu=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}' 2>/dev/null)
        [ -z "$system_cpu" ] && system_cpu="0.0"
    fi
    
    # Get system-wide RAM usage
    local total_ram=0
    local used_ram=0
    local ram_percent=0.0
    if command -v free >/dev/null 2>&1; then
        local ram_info=$(free -m | grep "^Mem:")
        if [ -n "$ram_info" ]; then
            total_ram=$(echo "$ram_info" | awk '{print $2}')
            used_ram=$(echo "$ram_info" | awk '{print $3}')
            [ -z "$total_ram" ] && total_ram=0
            [ -z "$used_ram" ] && used_ram=0
            if [ "$total_ram" -gt 0 ] 2>/dev/null; then
                ram_percent=$(awk "BEGIN {printf \"%.1f\", ($used_ram/$total_ram)*100}" 2>/dev/null)
                [ -z "$ram_percent" ] && ram_percent="0.0"
            fi
        fi
    fi
    
    # Display at bottom of screen
    echo ""
    echo -e "${BLUE}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}System Resource Utilization:${NC}"
    echo -e "  ${WHITE}Process CPU Usage:${NC} ${GREEN}${cpu_usage}%${NC}"
    echo -e "  ${WHITE}Process RAM Usage:${NC} ${GREEN}${ram_usage} ${ram_unit}${NC}"
    echo -e "  ${WHITE}System CPU Usage:${NC} ${YELLOW}${system_cpu}%${NC}"
    if [ "$total_ram" -gt 0 ] 2>/dev/null; then
        echo -e "  ${WHITE}System RAM Usage:${NC} ${YELLOW}${used_ram}MB / ${total_ram}MB (${ram_percent}%)${NC}"
    else
        echo -e "  ${WHITE}System RAM Usage:${NC} ${YELLOW}N/A${NC}"
    fi
    echo -e "${BLUE}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
}

# Print header with centered content
print_header() {
    clear
    echo -e "${CYAN}${BOLD}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║           📋 TASK SCHEDULER - Task Management System        ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Print menu with centered content in a box
print_menu() {
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                              MAIN MENU                                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}1.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Add New Task"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}2.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View All Tasks"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}3.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View Tasks by Date"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}4.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View Tasks by Category"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}5.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View Tasks by Priority"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}6.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Search Tasks"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}7.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Edit Task"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}8.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Delete Task"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}9.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Mark Task as Complete"
    printf "${CYAN}${BOLD}│${NC}   ${GREEN}10.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View Completed Tasks"
    printf "${CYAN}${BOLD}│${NC}   ${GREEN}11.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "View Statistics"
    printf "${CYAN}${BOLD}│${NC}   ${GREEN}12.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Manage Reminders"
    printf "${CYAN}${BOLD}│${NC}   ${GREEN}13.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Settings"
    printf "${CYAN}${BOLD}│${NC}   ${GREEN}14.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Show CPU & RAM Utilization"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${RED}0.${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "Exit"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    echo -ne "${YELLOW}${BOLD}Enter your choice: ${NC}"
}

# Validate date format (YYYY-MM-DD)
validate_date() {
    local date=$1
    if [[ $date =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        date -d "$date" >/dev/null 2>&1
        return $?
    fi
    return 1
}

# Validate time format (HH:MM)
validate_time() {
    local time=$1
    if [[ $time =~ ^[0-9]{2}:[0-9]{2}$ ]]; then
        local hour=${time%%:*}
        local minute=${time##*:}
        if [ $hour -lt 24 ] && [ $minute -lt 60 ]; then
            return 0
        fi
    fi
    return 1
}

# Get next task ID
get_next_id() {
    if [ ! -s "$TASKS_FILE" ]; then
        echo "1"
    else
        local max_id=$(awk -F'|' '{print $1}' "$TASKS_FILE" | sort -n | tail -1)
        echo $((max_id + 1))
    fi
}

# Add new task
add_task() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                            ADD NEW TASK                                  ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    local id=$(get_next_id)
    
    echo -ne "${YELLOW}Task Description: ${NC}"
    read description
    if [ -z "$description" ]; then
        echo -e "${RED}Error: Description cannot be empty!${NC}"
        sleep 2
        return
    fi
    
    echo -ne "${YELLOW}Date (YYYY-MM-DD) [Today: $(date +%Y-%m-%d)]: ${NC}"
    read task_date
    if [ -z "$task_date" ]; then
        task_date=$(date +%Y-%m-%d)
    fi
    
    if ! validate_date "$task_date"; then
        echo -e "${RED}Error: Invalid date format!${NC}"
        sleep 2
        return
    fi
    
    echo -ne "${YELLOW}Time (HH:MM) [Optional]: ${NC}"
    read task_time
    if [ -n "$task_time" ] && ! validate_time "$task_time"; then
        echo -e "${RED}Error: Invalid time format!${NC}"
        sleep 2
        return
    fi
    
    echo -ne "${YELLOW}Priority (1-High, 2-Medium, 3-Low) [2]: ${NC}"
    read priority
    if [ -z "$priority" ]; then
        priority="2"
    fi
    
    echo -ne "${YELLOW}Category [General]: ${NC}"
    read category
    if [ -z "$category" ]; then
        category="General"
    fi
    
    echo -ne "${YELLOW}Recurring? (daily/weekly/monthly/none) [none]: ${NC}"
    read recurring
    if [ -z "$recurring" ]; then
        recurring="none"
    fi
    
    echo -ne "${YELLOW}Set Reminder? (y/n) [y]: ${NC}"
    read set_reminder
    if [ -z "$set_reminder" ]; then
        set_reminder="y"
    fi
    
    local status="pending"
    local created=$(date +%Y-%m-%d\ %H:%M:%S)
    local reminder_status="yes"
    if [ "$set_reminder" != "y" ] && [ "$set_reminder" != "Y" ]; then
        reminder_status="no"
    fi
    
    # Save task
    echo "$id|$description|$task_date|$task_time|$priority|$category|$recurring|$status|$created|$reminder_status" >> "$TASKS_FILE"
    
    # Create reminder if requested
    if [ "$reminder_status" = "yes" ] && [ -n "$task_time" ]; then
        create_reminder "$id" "$task_date" "$task_time" "$description"
    fi
    
    log_message "Task added: ID=$id, Description=$description"
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}    ${GREEN}${BOLD}✓ Task added successfully!${NC}${CYAN}${BOLD}                                                      │${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    sleep 2
}

# Create reminder entry
create_reminder() {
    local id=$1
    local date=$2
    local time=$3
    local desc=$4
    
    # Calculate reminder time (default 15 minutes before)
    load_config
    local reminder_minutes=${REMINDER_TIME:-15}
    
    # Convert date and time to epoch for comparison
    local task_datetime="$date $time"
    local reminder_epoch=$(date -d "$task_datetime - $reminder_minutes minutes" +%s 2>/dev/null)
    
    if [ -n "$reminder_epoch" ]; then
        echo "$id|$reminder_epoch|$date|$time|$desc" >> "$REMINDERS_FILE"
    fi
}

# Format priority display
format_priority() {
    case $1 in
        1) echo -e "${RED}High${NC}" ;;
        2) echo -e "${YELLOW}Medium${NC}" ;;
        3) echo -e "${GREEN}Low${NC}" ;;
        *) echo "$1" ;;
    esac
}

# Format status display
format_status() {
    case $1 in
        pending) echo -e "${YELLOW}Pending${NC}" ;;
        completed) echo -e "${GREEN}Completed${NC}" ;;
        *) echo "$1" ;;
    esac
}

# View all tasks
view_all_tasks() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                              ALL TASKS                                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    if [ ! -s "$TASKS_FILE" ]; then
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found.${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s %-12s ${CYAN}${BOLD}│${NC}\n" "ID" "Description" "Date" "Time" "Priority"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if [ "$status" != "completed" ]; then
            local desc_short="${desc:0:33}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s " "$id" "$desc_short" "$date" "$time_display"
            format_priority "$priority" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# View tasks by date
view_tasks_by_date() {
    print_header
    echo -e "${CYAN}${BOLD}┌────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                  VIEW TASKS BY DATE                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    echo -ne "${YELLOW}Enter date (YYYY-MM-DD) [Today: $(date +%Y-%m-%d)]: ${NC}"
    read filter_date
    if [ -z "$filter_date" ]; then
        filter_date=$(date +%Y-%m-%d)
    fi
    
    if ! validate_date "$filter_date"; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Error: Invalid date format!${NC}${CYAN}${BOLD}                                                    │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo ""
    echo -e "${CYAN}${BOLD}┌────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}              Tasks for $filter_date                      ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├────────────────────────────────────────────────────────────┤${NC}"
    
    local found=0
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if [ "$date" = "$filter_date" ] && [ "$status" != "completed" ]; then
            found=1
            local desc_short="${desc:0:26}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC} %-5s %-28s %-6s " "$id" "$desc_short" "$time_display"
            format_priority "$priority" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    if [ $found -eq 0 ]; then
        echo -e "${CYAN}${BOLD}│${NC}  ${YELLOW}No tasks found for this date.${NC}${CYAN}${BOLD}                            │${NC}"
    fi
    
    echo -e "${CYAN}${BOLD}└────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# View tasks by category
view_tasks_by_category() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                      VIEW TASKS BY CATEGORY                           ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    # Get all unique categories
    local categories=$(awk -F'|' '{print $6}' "$TASKS_FILE" 2>/dev/null | sort -u)
    
    if [ -z "$categories" ]; then
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No categories found.${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo -e "${YELLOW}Available categories:${NC}"
    echo "$categories" | nl
    echo ""
    echo -ne "${YELLOW}Enter category name: ${NC}"
    read filter_category
    
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    printf "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}              Tasks in category: %-40s ${NC}${CYAN}${BOLD}│${NC}\n" "'$filter_category'"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    
    local found=0
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if [ "$category" = "$filter_category" ] && [ "$status" != "completed" ]; then
            found=1
            local desc_short="${desc:0:33}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s " "$id" "$desc_short" "$date" "$time_display"
            format_priority "$priority" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    if [ $found -eq 0 ]; then
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found in this category.${NC}${CYAN}${BOLD}                                              │${NC}"
    fi
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# View tasks by priority
view_tasks_by_priority() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                      VIEW TASKS BY PRIORITY                           ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    echo -e "${YELLOW}Select priority:${NC}"
    echo "1. High"
    echo "2. Medium"
    echo "3. Low"
    echo ""
    echo -ne "${YELLOW}Enter choice (1-3): ${NC}"
    read priority_choice
    
    case $priority_choice in
        1) filter_priority="1" ;;
        2) filter_priority="2" ;;
        3) filter_priority="3" ;;
        *)
            echo ""
            echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
            echo -e "${CYAN}${BOLD}│${NC}    ${RED}Invalid choice!${NC}${CYAN}${BOLD}                                                         │${NC}"
            echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
            sleep 2
            return
            ;;
    esac
    
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    printf "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}          Tasks with priority: %-45s ${NC}${CYAN}${BOLD}│${NC}\n" "$(format_priority $filter_priority)"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    
    local found=0
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if [ "$priority" = "$filter_priority" ] && [ "$status" != "completed" ]; then
            found=1
            local desc_short="${desc:0:33}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s " "$id" "$desc_short" "$date" "$time_display"
            format_status "$status" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    if [ $found -eq 0 ]; then
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found with this priority.${NC}${CYAN}${BOLD}                                            │${NC}"
    fi
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# Search tasks
search_tasks() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                           SEARCH TASKS                                  ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    echo -ne "${YELLOW}Enter search term: ${NC}"
    read search_term
    
    if [ -z "$search_term" ]; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Error: Search term cannot be empty!${NC}${CYAN}${BOLD}                                                │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    printf "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}              Search results for: %-40s ${NC}${CYAN}${BOLD}│${NC}\n" "'$search_term'"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    
    local found=0
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if echo "$desc $category" | grep -qi "$search_term"; then
            found=1
            local desc_short="${desc:0:33}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s " "$id" "$desc_short" "$date" "$time_display"
            format_priority "$priority" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    if [ $found -eq 0 ]; then
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found matching '$search_term'.${NC}${CYAN}${BOLD}                                          │${NC}"
    fi
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# Edit task
edit_task() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                             EDIT TASK                                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    view_all_tasks
    echo ""
    echo -ne "${YELLOW}Enter task ID to edit: ${NC}"
    read task_id
    
    # Find task
    local task_line=$(grep "^$task_id|" "$TASKS_FILE")
    if [ -z "$task_line" ]; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Task not found!${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    IFS='|' read -r id desc date time priority category recurring status created reminder <<< "$task_line"
    
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                        CURRENT TASK DETAILS                             ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Description:${NC} %-58s ${CYAN}${BOLD}│${NC}\n" "$desc"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Date:${NC} %-66s ${CYAN}${BOLD}│${NC}\n" "$date"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Time:${NC} %-66s ${CYAN}${BOLD}│${NC}\n" "${time:-N/A}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Priority:${NC} %-63s ${CYAN}${BOLD}│${NC}\n" "$priority"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Category:${NC} %-62s ${CYAN}${BOLD}│${NC}\n" "$category"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Recurring:${NC} %-62s ${CYAN}${BOLD}│${NC}\n" "$recurring"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    echo -e "${YELLOW}Enter new values (press Enter to keep current):${NC}"
    
    echo -ne "Description [$desc]: "
    read new_desc
    [ -z "$new_desc" ] && new_desc="$desc"
    
    echo -ne "Date (YYYY-MM-DD) [$date]: "
    read new_date
    [ -z "$new_date" ] && new_date="$date"
    if ! validate_date "$new_date"; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Error: Invalid date format!${NC}${CYAN}${BOLD}                                                    │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo -ne "Time (HH:MM) [$time]: "
    read new_time
    [ -z "$new_time" ] && new_time="$time"
    if [ -n "$new_time" ] && ! validate_time "$new_time"; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Error: Invalid time format!${NC}${CYAN}${BOLD}                                                     │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo -ne "Priority (1-3) [$priority]: "
    read new_priority
    [ -z "$new_priority" ] && new_priority="$priority"
    
    echo -ne "Category [$category]: "
    read new_category
    [ -z "$new_category" ] && new_category="$category"
    
    echo -ne "Recurring (daily/weekly/monthly/none) [$recurring]: "
    read new_recurring
    [ -z "$new_recurring" ] && new_recurring="$recurring"
    
    # Update task
    local temp_file=$(mktemp)
    while IFS='|' read -r line_id line_desc line_date line_time line_priority line_category line_recurring line_status line_created line_reminder; do
        if [ "$line_id" = "$task_id" ]; then
            echo "$id|$new_desc|$new_date|$new_time|$new_priority|$new_category|$new_recurring|$status|$created|$reminder" >> "$temp_file"
        else
            echo "$line_id|$line_desc|$line_date|$line_time|$line_priority|$line_category|$line_recurring|$line_status|$line_created|$line_reminder" >> "$temp_file"
        fi
    done < "$TASKS_FILE"
    
    mv "$temp_file" "$TASKS_FILE"
    
    # Update reminder if time changed
    if [ "$new_time" != "$time" ] && [ -n "$new_time" ]; then
        # Remove old reminder
        grep -v "^$task_id|" "$REMINDERS_FILE" > "${REMINDERS_FILE}.tmp" 2>/dev/null
        mv "${REMINDERS_FILE}.tmp" "$REMINDERS_FILE"
        # Create new reminder
        if [ "$reminder" = "yes" ]; then
            create_reminder "$task_id" "$new_date" "$new_time" "$new_desc"
        fi
    fi
    
    log_message "Task edited: ID=$task_id"
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}    ${GREEN}${BOLD}✓ Task updated successfully!${NC}${CYAN}${BOLD}                                                    │${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    sleep 2
}

# Delete task
delete_task() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                            DELETE TASK                                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    view_all_tasks
    echo ""
    echo -ne "${YELLOW}Enter task ID to delete: ${NC}"
    read task_id
    
    # Find task
    local task_line=$(grep "^$task_id|" "$TASKS_FILE")
    if [ -z "$task_line" ]; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Task not found!${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    IFS='|' read -r id desc date time priority category recurring status created reminder <<< "$task_line"
    
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                        TASK TO DELETE                                  ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}ID:${NC} %-66s ${CYAN}${BOLD}│${NC}\n" "$id"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Description:${NC} %-58s ${CYAN}${BOLD}│${NC}\n" "$desc"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Date:${NC} %-66s ${CYAN}${BOLD}│${NC}\n" "$date"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    echo -ne "${RED}Are you sure? (y/n): ${NC}"
    read confirm
    
    if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
        # Remove task
        grep -v "^$task_id|" "$TASKS_FILE" > "${TASKS_FILE}.tmp"
        mv "${TASKS_FILE}.tmp" "$TASKS_FILE"
        
        # Remove reminder
        grep -v "^$task_id|" "$REMINDERS_FILE" > "${REMINDERS_FILE}.tmp" 2>/dev/null
        mv "${REMINDERS_FILE}.tmp" "$REMINDERS_FILE"
        
        log_message "Task deleted: ID=$task_id"
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${GREEN}${BOLD}✓ Task deleted successfully!${NC}${CYAN}${BOLD}                                                    │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    else
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}Deletion cancelled.${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    fi
    sleep 2
}

# Mark task as complete
mark_complete() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                      MARK TASK AS COMPLETE                             ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    view_all_tasks
    echo ""
    echo -ne "${YELLOW}Enter task ID to mark as complete: ${NC}"
    read task_id
    
    # Find task
    local task_line=$(grep "^$task_id|" "$TASKS_FILE")
    if [ -z "$task_line" ]; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${RED}Task not found!${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    IFS='|' read -r id desc date time priority category recurring status created reminder <<< "$task_line"
    
    if [ "$status" = "completed" ]; then
        echo ""
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}Task is already completed!${NC}${CYAN}${BOLD}                                                 │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    # Update status
    local temp_file=$(mktemp)
    while IFS='|' read -r line_id line_desc line_date line_time line_priority line_category line_recurring line_status line_created line_reminder; do
        if [ "$line_id" = "$task_id" ]; then
            echo "$id|$desc|$date|$time|$priority|$category|$recurring|completed|$created|$reminder" >> "$temp_file"
        else
            echo "$line_id|$line_desc|$line_date|$line_time|$line_priority|$line_category|$line_recurring|$line_status|$line_created|$line_reminder" >> "$temp_file"
        fi
    done < "$TASKS_FILE"
    
    mv "$temp_file" "$TASKS_FILE"
    
    # Remove reminder
    grep -v "^$task_id|" "$REMINDERS_FILE" > "${REMINDERS_FILE}.tmp" 2>/dev/null
    mv "${REMINDERS_FILE}.tmp" "$REMINDERS_FILE"
    
    log_message "Task completed: ID=$task_id"
    echo ""
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}    ${GREEN}${BOLD}✓ Task marked as complete!${NC}${CYAN}${BOLD}                                                      │${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    
    # Handle recurring tasks
    if [ "$recurring" != "none" ]; then
        handle_recurring_task "$id" "$recurring" "$date"
    fi
    
    sleep 2
}

# Handle recurring tasks
handle_recurring_task() {
    local old_id=$1
    local recurring=$2
    local old_date=$3
    
    local new_date
    case $recurring in
        daily)
            new_date=$(date -d "$old_date +1 day" +%Y-%m-%d)
            ;;
        weekly)
            new_date=$(date -d "$old_date +7 days" +%Y-%m-%d)
            ;;
        monthly)
            new_date=$(date -d "$old_date +1 month" +%Y-%m-%d)
            ;;
        *)
            return
            ;;
    esac
    
    # Get task details
    local task_line=$(grep "^$old_id|" "$TASKS_FILE")
    IFS='|' read -r id desc date time priority category recurring status created reminder <<< "$task_line"
    
    # Create new task
    local new_id=$(get_next_id)
    echo "$new_id|$desc|$new_date|$time|$priority|$category|$recurring|pending|$(date +%Y-%m-%d\ %H:%M:%S)|$reminder" >> "$TASKS_FILE"
    
    # Create reminder for new task
    if [ "$reminder" = "yes" ] && [ -n "$time" ]; then
        create_reminder "$new_id" "$new_date" "$time" "$desc"
    fi
    
    log_message "Recurring task created: ID=$new_id (from $old_id)"
}

# View completed tasks
view_completed_tasks() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                       VIEW COMPLETED TASKS                              ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    if [ ! -s "$TASKS_FILE" ]; then
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found.${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        sleep 2
        return
    fi
    
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s %-12s ${CYAN}${BOLD}│${NC}\n" "ID" "Description" "Date" "Time" "Priority"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    
    local found=0
    while IFS='|' read -r id desc date time priority category recurring status created reminder; do
        if [ "$status" = "completed" ]; then
            found=1
            local desc_short="${desc:0:33}"
            local time_display="${time:-N/A}"
            printf "${CYAN}${BOLD}│${NC}    %-6s %-35s %-12s %-8s " "$id" "$desc_short" "$date" "$time_display"
            format_priority "$priority" | tr -d '\n'
            printf "${CYAN}${BOLD}│${NC}\n"
        fi
    done < "$TASKS_FILE"
    
    if [ $found -eq 0 ]; then
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No completed tasks found.${NC}${CYAN}${BOLD}                                                  │${NC}"
    fi
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# View statistics
view_statistics() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                            STATISTICS                                    ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    if [ ! -s "$TASKS_FILE" ]; then
        echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "${CYAN}${BOLD}│${NC}    ${YELLOW}No tasks found.${NC}${CYAN}${BOLD}                                                         │${NC}"
        echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
        echo ""
        read -p "Press Enter to continue..."
        return
    fi
    
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    
    local total=$(wc -l < "$TASKS_FILE" 2>/dev/null | tr -d ' ')
    [ -z "$total" ] && total=0
    local completed=$(grep -c "|completed|" "$TASKS_FILE" 2>/dev/null || echo "0")
    [ -z "$completed" ] && completed=0
    local pending=$((total - completed))
    
    local high_priority=$(awk -F'|' '$5=="1" && $8!="completed" {count++} END {print count+0}' "$TASKS_FILE")
    local medium_priority=$(awk -F'|' '$5=="2" && $8!="completed" {count++} END {print count+0}' "$TASKS_FILE")
    local low_priority=$(awk -F'|' '$5=="3" && $8!="completed" {count++} END {print count+0}' "$TASKS_FILE")
    
    local today=$(date +%Y-%m-%d)
    local today_tasks=$(awk -F'|' -v today="$today" '$3==today && $8!="completed" {count++} END {print count+0}' "$TASKS_FILE")
    
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Total Tasks:${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "$total"
    printf "${CYAN}${BOLD}│${NC}    ${GREEN}Completed:${NC} %-61s ${CYAN}${BOLD}│${NC}\n" "$completed"
    printf "${CYAN}${BOLD}│${NC}    ${YELLOW}Pending:${NC} %-62s ${CYAN}${BOLD}│${NC}\n" "$pending"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    echo -e "${CYAN}${BOLD}│${NC}    ${WHITE}Priority Breakdown (Pending):${NC}${CYAN}${BOLD}                                           │${NC}"
    printf "${CYAN}${BOLD}│${NC}      ${RED}High:${NC} %-64s ${CYAN}${BOLD}│${NC}\n" "$high_priority"
    printf "${CYAN}${BOLD}│${NC}      ${YELLOW}Medium:${NC} %-61s ${CYAN}${BOLD}│${NC}\n" "$medium_priority"
    printf "${CYAN}${BOLD}│${NC}      ${GREEN}Low:${NC} %-65s ${CYAN}${BOLD}│${NC}\n" "$low_priority"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Tasks Today:${NC} %-60s ${CYAN}${BOLD}│${NC}\n" "$today_tasks"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    echo -e "${CYAN}${BOLD}│${NC}    ${WHITE}Tasks by Category:${NC}${CYAN}${BOLD}                                                 │${NC}"
    awk -F'|' '$8!="completed" {print $6}' "$TASKS_FILE" 2>/dev/null | sort | uniq -c | sort -rn | head -10 | while read count category; do
        printf "${CYAN}${BOLD}│${NC}      %-68s ${CYAN}${BOLD}│${NC}\n" "$category: $count"
    done
    
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# Manage reminders
manage_reminders() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                         MANAGE REMINDERS                                ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    echo "1. View All Reminders"
    echo "2. View Notification History"
    echo "3. Test Notification"
    echo "4. Change Reminder Time"
    echo "5. Change Notification Method"
    echo ""
    echo -ne "${YELLOW}Enter choice: ${NC}"
    read choice
    
    case $choice in
        1)
            echo -e "\n${CYAN}Upcoming Reminders:${NC}\n"
            if [ -s "$REMINDERS_FILE" ]; then
                local current_epoch=$(date +%s)
                printf "%-5s %-30s %-12s %-8s\n" "ID" "Description" "Date" "Time"
                echo "------------------------------------------------------------"
                while IFS='|' read -r id reminder_epoch date time desc; do
                    if [[ "$reminder_epoch" =~ ^[0-9]+$ ]] && [ "$reminder_epoch" -gt "$current_epoch" ]; then
                        local reminder_date=$(date -d "@$reminder_epoch" +"%Y-%m-%d %H:%M" 2>/dev/null)
                        printf "%-5s %-30s %-12s %-8s\n" "$id" "${desc:0:28}" "$date" "$time"
                    fi
                done < "$REMINDERS_FILE" | sort -t'|' -k2 -n
            else
                echo -e "${YELLOW}No reminders found.${NC}"
            fi
            ;;
        2)
            echo -e "\n${CYAN}Notification History:${NC}\n"
            if [ -f "$TASKS_DIR/notifications.txt" ] && [ -s "$TASKS_DIR/notifications.txt" ]; then
                tail -20 "$TASKS_DIR/notifications.txt"
                echo ""
                echo -ne "${YELLOW}Clear notification history? (y/n): ${NC}"
                read clear_choice
                if [ "$clear_choice" = "y" ] || [ "$clear_choice" = "Y" ]; then
                    > "$TASKS_DIR/notifications.txt"
                    echo -e "${GREEN}Notification history cleared!${NC}"
                fi
            else
                echo -e "${YELLOW}No notifications found.${NC}"
            fi
            ;;
        3)
            send_notification "Test Notification" "This is a test reminder from Task Scheduler!"
            echo -e "\n${GREEN}Test notification sent!${NC}"
            ;;
        4)
            load_config
            echo -e "\n${YELLOW}Current reminder time: ${REMINDER_TIME:-15} minutes${NC}"
            echo -ne "${YELLOW}Enter new reminder time (minutes): ${NC}"
            read new_time
            if [[ "$new_time" =~ ^[0-9]+$ ]]; then
                sed -i "s/REMINDER_TIME=.*/REMINDER_TIME=$new_time/" "$CONFIG_FILE" 2>/dev/null || echo "REMINDER_TIME=$new_time" >> "$CONFIG_FILE"
                echo -e "${GREEN}Reminder time updated!${NC}"
            else
                echo -e "${RED}Invalid input!${NC}"
            fi
            ;;
        5)
            load_config
            echo -e "\n${YELLOW}Current notification method: ${NOTIFICATION_METHOD:-terminal}${NC}"
            echo "Available methods:"
            echo "1. terminal (terminal bell)"
            echo "2. notify (notify-send - requires desktop environment)"
            echo ""
            echo -ne "${YELLOW}Enter method (1 or 2): ${NC}"
            read method_choice
            case $method_choice in
                1) new_method="terminal" ;;
                2) new_method="notify" ;;
                *)
                    echo -e "${RED}Invalid choice!${NC}"
                    sleep 2
                    return
                    ;;
            esac
            sed -i "s/NOTIFICATION_METHOD=.*/NOTIFICATION_METHOD=$new_method/" "$CONFIG_FILE" 2>/dev/null || echo "NOTIFICATION_METHOD=$new_method" >> "$CONFIG_FILE"
            echo -e "${GREEN}Notification method updated!${NC}"
            ;;
        *)
            return
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
}

# Send notification
send_notification() {
    local title=$1
    local message=$2
    
    load_config
    local method=${NOTIFICATION_METHOD:-terminal}
    
    case $method in
        notify)
            if command -v notify-send >/dev/null 2>&1; then
                notify-send "$title" "$message" -u critical -t 10000
            else
                echo -e "\a${RED}${BOLD}$title: $message${NC}"
            fi
            ;;
        terminal|*)
            echo -e "\a${RED}${BOLD}$title: $message${NC}"
            ;;
    esac
}

# Reminder daemon
reminder_daemon() {
    log_message "Reminder daemon started"
    
    while true; do
        if [ ! -f "$REMINDERS_FILE" ] || [ ! -s "$REMINDERS_FILE" ]; then
            sleep 60
            continue
        fi
        
        local current_epoch=$(date +%s)
        local temp_file=$(mktemp)
        local notified=0
        
        # Read reminders file line by line
        while IFS='|' read -r id reminder_epoch date time desc 2>/dev/null || [ -n "$id" ]; do
            # Skip empty lines
            [ -z "$id" ] && continue
            
            # Validate reminder_epoch is numeric
            if [[ "$reminder_epoch" =~ ^[0-9]+$ ]] && [ "$reminder_epoch" -le "$current_epoch" ]; then
                # Send notification
                load_config
                local method=${NOTIFICATION_METHOD:-terminal}
                
                case $method in
                    notify)
                        if command -v notify-send >/dev/null 2>&1; then
                            notify-send "Task Reminder" "$desc (Due: $date $time)" -u critical -t 10000 2>/dev/null
                        else
                            # Fallback: write to a notification file that can be checked
                            echo "[$(date '+%Y-%m-%d %H:%M:%S')] REMINDER: $desc (Due: $date $time)" >> "$TASKS_DIR/notifications.txt"
                        fi
                        ;;
                    terminal|*)
                        # For background daemon, write to notification file
                        echo "[$(date '+%Y-%m-%d %H:%M:%S')] REMINDER: $desc (Due: $date $time)" >> "$TASKS_DIR/notifications.txt"
                        # Also try to send to terminal if possible
                        echo -e "\a" > /dev/tty 2>/dev/null || true
                        ;;
                esac
                
                log_message "Reminder sent: ID=$id, Description=$desc"
                notified=1
            elif [[ "$reminder_epoch" =~ ^[0-9]+$ ]]; then
                # Keep reminder for future
                echo "$id|$reminder_epoch|$date|$time|$desc" >> "$temp_file"
            fi
        done < "$REMINDERS_FILE"
        
        if [ -f "$temp_file" ]; then
            mv "$temp_file" "$REMINDERS_FILE" 2>/dev/null || rm -f "$temp_file"
        fi
        
        if [ $notified -eq 1 ]; then
            # Wait a bit before checking again
            sleep 300
        else
            sleep 60
        fi
    done
}


# Show resource usage as a menu option
show_resource_usage_menu() {
    print_header
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                        CPU & RAM UTILIZATION                            ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    
    local script_pid=$$
    
    # Get CPU usage for this script process
    local cpu_usage="0.0"
    if command -v ps >/dev/null 2>&1; then
        cpu_usage=$(ps -p $script_pid -o %cpu --no-headers 2>/dev/null | tr -d ' ' | head -1)
        [ -z "$cpu_usage" ] && cpu_usage="0.0"
    fi
    
    # Get RAM usage for this script process
    local ram_usage="0.0"
    local ram_unit="KB"
    if command -v ps >/dev/null 2>&1; then
        local ram_kb=$(ps -p $script_pid -o rss --no-headers 2>/dev/null | tr -d ' ' | head -1)
        if [ -n "$ram_kb" ] && [ "$ram_kb" != "0" ] && [ "$ram_kb" != "" ]; then
            if [[ "$ram_kb" =~ ^[0-9]+$ ]]; then
                if [ $ram_kb -gt 1024 ]; then
                    ram_usage=$(awk "BEGIN {printf \"%.2f\", $ram_kb/1024}")
                    ram_unit="MB"
                else
                    ram_usage="$ram_kb"
                    ram_unit="KB"
                fi
            fi
        fi
    fi
    
    # Get system-wide CPU usage
    local system_cpu="0.0"
    if command -v top >/dev/null 2>&1; then
        system_cpu=$(top -bn1 | grep -i "cpu(s)" | head -1 | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}' 2>/dev/null)
        [ -z "$system_cpu" ] && system_cpu="0.0"
    elif command -v vmstat >/dev/null 2>&1; then
        system_cpu=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}' 2>/dev/null)
        [ -z "$system_cpu" ] && system_cpu="0.0"
    fi
    
    # Get system-wide RAM usage
    local total_ram=0
    local used_ram=0
    local ram_percent=0.0
    if command -v free >/dev/null 2>&1; then
        local ram_info=$(free -m | grep "^Mem:")
        if [ -n "$ram_info" ]; then
            total_ram=$(echo "$ram_info" | awk '{print $2}')
            used_ram=$(echo "$ram_info" | awk '{print $3}')
            [ -z "$total_ram" ] && total_ram=0
            [ -z "$used_ram" ] && used_ram=0
            if [ "$total_ram" -gt 0 ] 2>/dev/null; then
                ram_percent=$(awk "BEGIN {printf \"%.1f\", ($used_ram/$total_ram)*100}" 2>/dev/null)
                [ -z "$ram_percent" ] && ram_percent="0.0"
            fi
        fi
    fi
    
    # Display detailed resource information in a box
    echo -e "${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                        APPLICATION RESOURCE USAGE                            ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}Process ID:${NC} ${GREEN}%-55s ${CYAN}${BOLD}│${NC}\n" "$script_pid"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}CPU Usage:${NC} ${GREEN}%-57s ${CYAN}${BOLD}│${NC}\n" "${cpu_usage}%"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}RAM Usage:${NC} ${GREEN}%-57s ${CYAN}${BOLD}│${NC}\n" "${ram_usage} ${ram_unit}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    echo -e "${CYAN}${BOLD}│${NC}${WHITE}${BOLD}                          SYSTEM RESOURCE USAGE                              ${NC}${CYAN}${BOLD}│${NC}"
    echo -e "${CYAN}${BOLD}├──────────────────────────────────────────────────────────────────────────┤${NC}"
    printf "${CYAN}${BOLD}│${NC}    ${WHITE}System CPU Usage:${NC} ${YELLOW}%-50s ${CYAN}${BOLD}│${NC}\n" "${system_cpu}%"
    if [ "$total_ram" -gt 0 ] 2>/dev/null; then
        local free_ram=$((total_ram - used_ram))
        printf "${CYAN}${BOLD}│${NC}    ${WHITE}System RAM Usage:${NC} ${YELLOW}%-50s ${CYAN}${BOLD}│${NC}\n" "${used_ram}MB / ${total_ram}MB (${ram_percent}%)"
        printf "${CYAN}${BOLD}│${NC}    ${WHITE}Available RAM:${NC} ${GREEN}%-53s ${CYAN}${BOLD}│${NC}\n" "${free_ram}MB"
    else
        printf "${CYAN}${BOLD}│${NC}    ${WHITE}System RAM Usage:${NC} ${YELLOW}%-50s ${CYAN}${BOLD}│${NC}\n" "N/A"
    fi
    echo -e "${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────┘${NC}"
    echo ""
    read -p "Press Enter to continue..."
}

# Settings
settings() {
    print_header
    echo -e "${CYAN}${BOLD}Settings${NC}\n"
    
    load_config
    echo "Current Settings:"
    echo "  Notification Method: ${NOTIFICATION_METHOD:-terminal}"
    echo "  Reminder Time: ${REMINDER_TIME:-15} minutes before task"
    echo ""
    echo "1. Change Notification Method"
    echo "2. Change Reminder Time"
    echo "3. View Log File"
    echo "4. Clear Log File"
    echo "5. View Data Directory"
    echo ""
    echo -ne "${YELLOW}Enter choice: ${NC}"
    read choice
    
    case $choice in
        1)
            echo -e "\n${YELLOW}Available methods:${NC}"
            echo "1. terminal (terminal bell)"
            echo "2. notify (notify-send)"
            echo ""
            echo -ne "${YELLOW}Enter method (1 or 2): ${NC}"
            read method_choice
            case $method_choice in
                1) new_method="terminal" ;;
                2) new_method="notify" ;;
                *)
                    echo -e "${RED}Invalid choice!${NC}"
                    sleep 2
                    return
                    ;;
            esac
            sed -i "s/NOTIFICATION_METHOD=.*/NOTIFICATION_METHOD=$new_method/" "$CONFIG_FILE" 2>/dev/null || echo "NOTIFICATION_METHOD=$new_method" >> "$CONFIG_FILE"
            echo -e "${GREEN}Notification method updated!${NC}"
            ;;
        2)
            echo -e "\n${YELLOW}Current reminder time: ${REMINDER_TIME:-15} minutes${NC}"
            echo -ne "${YELLOW}Enter new reminder time (minutes): ${NC}"
            read new_time
            if [[ "$new_time" =~ ^[0-9]+$ ]]; then
                sed -i "s/REMINDER_TIME=.*/REMINDER_TIME=$new_time/" "$CONFIG_FILE" 2>/dev/null || echo "REMINDER_TIME=$new_time" >> "$CONFIG_FILE"
                echo -e "${GREEN}Reminder time updated!${NC}"
            else
                echo -e "${RED}Invalid input!${NC}"
            fi
            ;;
        3)
            echo -e "\n${CYAN}Recent log entries:${NC}\n"
            tail -20 "$LOG_FILE" 2>/dev/null || echo -e "${YELLOW}Log file is empty.${NC}"
            ;;
        4)
            echo -ne "${YELLOW}Clear log file? (y/n): ${NC}"
            read confirm
            if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                > "$LOG_FILE"
                echo -e "${GREEN}Log file cleared!${NC}"
            fi
            ;;
        5)
            echo -e "\n${CYAN}Data Directory: $TASKS_DIR${NC}"
            echo -e "${CYAN}Files:${NC}"
            ls -lh "$TASKS_DIR" 2>/dev/null
            ;;
        *)
            return
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
}

# Main loop
main() {
    init_scheduler
    load_config
    
    while true; do
        print_header
        print_menu
        read choice
        
        case $choice in
            1) add_task ;;
            2) view_all_tasks ;;
            3) view_tasks_by_date ;;
            4) view_tasks_by_category ;;
            5) view_tasks_by_priority ;;
            6) search_tasks ;;
            7) edit_task ;;
            8) delete_task ;;
            9) mark_complete ;;
            10) view_completed_tasks ;;
            11) view_statistics ;;
            12) manage_reminders ;;
            13) settings ;;
            14) show_resource_usage_menu ;;
            0)
                print_header
                echo -e "${GREEN}Thank you for using Task Scheduler!${NC}"
                echo ""
                exit 0
                ;;
            *)
                echo -e "${RED}Invalid choice! Please try again.${NC}"
                sleep 2
                ;;
        esac
    done
}

# Run main function
main

