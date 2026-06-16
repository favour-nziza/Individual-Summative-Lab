#!/usr/bin/env bash
# =============================================================================
#  setup_project.sh  –  Student Attendance Tracker  –  Project Factory
#
#  USAGE:
#    chmod +x setup_project.sh
#    ./setup_project.sh <project_suffix>
#
#  FEATURES:
#    1. Directory architecture creation
#    2. Dynamic configuration via sed (attendance thresholds)
#    3. Signal trap (SIGINT) – archives & cleans up on Ctrl+C
#    4. Environment validation (python3 health-check + dir verification)
# =============================================================================

# ─── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ─── Helpers ──────────────────────────────────────────────────────────────────
info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*"; }
header()  { echo -e "\n${BOLD}$*${RESET}"; }

# ─── Validate CLI argument ────────────────────────────────────────────────────
if [[ -z "$1" ]]; then
    error "No project name supplied."
    echo -e "  Usage: $0 <project_suffix>\n  Example: $0 cohort_A\n"
    exit 1
fi

INPUT="$1"
PROJECT_DIR="attendance_tracker_${INPUT}"
ARCHIVE_NAME="attendance_tracker_${INPUT}_archive"

# ─── Signal Trap (SIGINT / Ctrl+C) ───────────────────────────────────────────
cleanup() {
    echo ""
    warn "Interrupt received!  Bundling current state before exit …"

    if [[ -d "$PROJECT_DIR" ]]; then
        tar -czf "${ARCHIVE_NAME}.tar.gz" "$PROJECT_DIR" 2>/dev/null
        if [[ $? -eq 0 ]]; then
            success "Archive created: ${ARCHIVE_NAME}.tar.gz"
        else
            error "Archive creation failed – manual cleanup may be needed."
        fi

        rm -rf "$PROJECT_DIR"
        info "Incomplete project directory '${PROJECT_DIR}' removed."
    else
        info "Nothing to archive – project directory was not yet created."
    fi

    echo ""
    warn "Setup aborted.  Goodbye."
    exit 130   # conventional exit code for SIGINT
}

trap cleanup SIGINT

# ─── Banner ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║   Student Attendance Tracker – Project Factory   ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
info "Project directory will be: ${BOLD}${PROJECT_DIR}${RESET}"
echo ""

# =============================================================================
#  STEP 1 – DIRECTORY ARCHITECTURE
# =============================================================================
header "── Step 1: Building Directory Architecture ──────────────────"

if [[ -d "$PROJECT_DIR" ]]; then
    warn "Directory '${PROJECT_DIR}' already exists – it will be overwritten."
    rm -rf "$PROJECT_DIR"
fi

mkdir -p "${PROJECT_DIR}/Helpers"
mkdir -p "${PROJECT_DIR}/reports"
success "Created: ${PROJECT_DIR}/"
success "Created: ${PROJECT_DIR}/Helpers/"
success "Created: ${PROJECT_DIR}/reports/"

# ─── attendance_checker.py ────────────────────────────────────────────────────
cat > "${PROJECT_DIR}/attendance_checker.py" << 'PYEOF'
#!/usr/bin/env python3
"""
Student Attendance Tracker - Main Logic
Reads student attendance data from assets.csv, applies thresholds
from config.json, and writes a summary report to reports/reports.log
"""

import csv
import json
import os
from datetime import datetime


def load_config(config_path: str) -> dict:
    """Load attendance thresholds from config.json."""
    with open(config_path, "r") as f:
        return json.load(f)


def load_students(csv_path: str) -> list:
    """Load student attendance records from assets.csv."""
    students = []
    with open(csv_path, newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            students.append(row)
    return students


def calculate_attendance(student: dict) -> float:
    """Calculate attendance percentage for a single student."""
    attended = int(student.get("classes_attended", 0))
    total = int(student.get("total_classes", 1))
    return (attended / total) * 100


def classify_student(percentage: float, warning_threshold: float, failure_threshold: float) -> str:
    """Return status label based on attendance percentage."""
    if percentage >= warning_threshold:
        return "OK"
    elif percentage >= failure_threshold:
        return "WARNING"
    else:
        return "FAILURE"


def generate_report(students: list, config: dict, report_path: str) -> None:
    """Analyse all students and write the attendance report."""
    warning_threshold = config.get("warning_threshold", 75)
    failure_threshold = config.get("failure_threshold", 50)

    os.makedirs(os.path.dirname(report_path), exist_ok=True)

    lines = [
        "=" * 60,
        "  STUDENT ATTENDANCE REPORT",
        "  Generated: " + datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "  Warning threshold : " + str(warning_threshold) + "%",
        "  Failure threshold : " + str(failure_threshold) + "%",
        "=" * 60,
        "",
    ]

    summary = {"OK": 0, "WARNING": 0, "FAILURE": 0}

    for student in students:
        pct = calculate_attendance(student)
        status = classify_student(pct, warning_threshold, failure_threshold)
        summary[status] += 1
        lines.append(
            "  {:<25} | {:5.1f}% | {}".format(student["name"], pct, status)
        )

    lines += [
        "",
        "-" * 60,
        "  Summary  ->  OK: {}  |  WARNING: {}  |  FAILURE: {}".format(
            summary["OK"], summary["WARNING"], summary["FAILURE"]
        ),
        "=" * 60,
    ]

    with open(report_path, "w") as f:
        f.write("\n".join(lines) + "\n")

    print("[attendance_checker] Report written to", report_path)
    print("[attendance_checker]", len(students), "students processed.")


def main():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    config_path = os.path.join(base_dir, "Helpers", "config.json")
    csv_path    = os.path.join(base_dir, "Helpers", "assets.csv")
    report_path = os.path.join(base_dir, "reports", "reports.log")

    print("[attendance_checker] Loading configuration …")
    config = load_config(config_path)

    print("[attendance_checker] Loading student data …")
    students = load_students(csv_path)

    print("[attendance_checker] Generating report …")
    generate_report(students, config, report_path)


if __name__ == "__main__":
    main()
PYEOF

success "Created: ${PROJECT_DIR}/attendance_checker.py"

# ─── Helpers/assets.csv ───────────────────────────────────────────────────────
cat > "${PROJECT_DIR}/Helpers/assets.csv" << 'CSVEOF'
name,student_id,classes_attended,total_classes
Alice Johnson,S001,38,40
Bob Martinez,S002,28,40
Carol White,S003,35,40
David Lee,S004,18,40
Eva Nguyen,S005,40,40
Frank Brown,S006,22,40
Grace Kim,S007,30,40
Henry Davis,S008,15,40
Isabella Wilson,S009,36,40
James Taylor,S010,25,40
CSVEOF

success "Created: ${PROJECT_DIR}/Helpers/assets.csv"

# ─── Helpers/config.json (default thresholds) ────────────────────────────────
cat > "${PROJECT_DIR}/Helpers/config.json" << 'JSONEOF'
{
  "warning_threshold": 75,
  "failure_threshold": 50
}
JSONEOF

success "Created: ${PROJECT_DIR}/Helpers/config.json"

# ─── reports/reports.log (placeholder) ───────────────────────────────────────
cat > "${PROJECT_DIR}/reports/reports.log" << 'LOGEOF'
# Attendance Reports Log
# This file is auto-generated by attendance_checker.py
# Run the application to populate this file with student attendance data.
LOGEOF

success "Created: ${PROJECT_DIR}/reports/reports.log"

# =============================================================================
#  STEP 2 – DYNAMIC CONFIGURATION (sed)
# =============================================================================
header "── Step 2: Dynamic Threshold Configuration ──────────────────"

echo -e "Current defaults:  ${BOLD}Warning = 75%${RESET}   ${BOLD}Failure = 50%${RESET}"
echo ""

read -rp "  Update attendance thresholds? [y/N]: " UPDATE_CHOICE

if [[ "$UPDATE_CHOICE" =~ ^[Yy]$ ]]; then

    # ── Warning threshold ──────────────────────────────────────────────────────
    while true; do
        read -rp "  Enter new Warning threshold (1-100) [default 75]: " NEW_WARNING
        NEW_WARNING="${NEW_WARNING:-75}"
        if [[ "$NEW_WARNING" =~ ^[0-9]+$ ]] && (( NEW_WARNING >= 1 && NEW_WARNING <= 100 )); then
            break
        fi
        warn "Please enter a whole number between 1 and 100."
    done

    # ── Failure threshold ──────────────────────────────────────────────────────
    while true; do
        read -rp "  Enter new Failure threshold (1-100) [default 50]: " NEW_FAILURE
        NEW_FAILURE="${NEW_FAILURE:-50}"
        if [[ "$NEW_FAILURE" =~ ^[0-9]+$ ]] && (( NEW_FAILURE >= 1 && NEW_FAILURE <= 100 )); then
            if (( NEW_FAILURE < NEW_WARNING )); then
                break
            else
                warn "Failure threshold (${NEW_FAILURE}) must be less than Warning threshold (${NEW_WARNING})."
            fi
        else
            warn "Please enter a whole number between 1 and 100."
        fi
    done

    CONFIG_FILE="${PROJECT_DIR}/Helpers/config.json"

    # sed in-place substitution – works on both GNU sed (Linux) and BSD sed (macOS)
    if sed --version 2>/dev/null | grep -q GNU; then
        # GNU sed
        sed -i "s/\"warning_threshold\": [0-9]*/\"warning_threshold\": ${NEW_WARNING}/" "$CONFIG_FILE"
        sed -i "s/\"failure_threshold\": [0-9]*/\"failure_threshold\": ${NEW_FAILURE}/" "$CONFIG_FILE"
    else
        # BSD sed (macOS) – requires empty string after -i
        sed -i '' "s/\"warning_threshold\": [0-9]*/\"warning_threshold\": ${NEW_WARNING}/" "$CONFIG_FILE"
        sed -i '' "s/\"failure_threshold\": [0-9]*/\"failure_threshold\": ${NEW_FAILURE}/" "$CONFIG_FILE"
    fi

    success "config.json updated  →  warning_threshold: ${NEW_WARNING}%  |  failure_threshold: ${NEW_FAILURE}%"
    info "Updated config.json contents:"
    cat "$CONFIG_FILE" | sed 's/^/    /'

else
    info "Keeping default thresholds (Warning: 75%  |  Failure: 50%)."
fi

# =============================================================================
#  STEP 3 – ENVIRONMENT VALIDATION (Health Check)
# =============================================================================
header "── Step 3: Environment Health Check ─────────────────────────"

# ── Python 3 check ─────────────────────────────────────────────────────────
PYTHON_VERSION=$(python3 --version 2>&1)
if [[ $? -eq 0 ]]; then
    success "python3 is installed  →  ${PYTHON_VERSION}"
else
    warn "python3 was NOT found on this system."
    warn "Install it from https://www.python.org/downloads/ before running the app."
fi

# ── Directory structure verification ───────────────────────────────────────
echo ""
info "Verifying project directory structure …"

ALL_OK=true
EXPECTED_ITEMS=(
    "${PROJECT_DIR}"
    "${PROJECT_DIR}/attendance_checker.py"
    "${PROJECT_DIR}/Helpers"
    "${PROJECT_DIR}/Helpers/assets.csv"
    "${PROJECT_DIR}/Helpers/config.json"
    "${PROJECT_DIR}/reports"
    "${PROJECT_DIR}/reports/reports.log"
)

for ITEM in "${EXPECTED_ITEMS[@]}"; do
    if [[ -e "$ITEM" ]]; then
        success "Found: ${ITEM}"
    else
        error "Missing: ${ITEM}"
        ALL_OK=false
    fi
done

# =============================================================================
#  FINAL SUMMARY
# =============================================================================
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════╗${RESET}"
if $ALL_OK; then
    echo -e "${BOLD}║   ${GREEN}✔  Setup completed successfully!${RESET}${BOLD}               ║${RESET}"
    echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
    echo ""
    info "To run the attendance tracker:"
    echo -e "   ${BOLD}cd ${PROJECT_DIR} && python3 attendance_checker.py${RESET}"
else
    echo -e "${BOLD}║   ${RED}✖  Setup finished with warnings.${RESET}${BOLD}                ║${RESET}"
    echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
    echo ""
    warn "One or more expected files are missing. Review the errors above."
fi
echo ""
