# deploy_agent — Student Attendance Tracker: Project Factory

A shell-script "Project Factory" that bootstraps a fully-configured
**Student Attendance Tracker** workspace in seconds, demonstrating the
core Infrastructure-as-Code principles of **Reproducibility**,
**Efficiency**, and **Reliability**.

---

## Repository Contents

| File | Purpose |
|---|---|
| `setup_project.sh` | Master setup script (IaC entry-point) |
| `attendance_checker.py` | Source Python application (embedded in script) |
| `assets.csv` | Sample student attendance data |
| `config.json` | Default threshold configuration |
| `reports.log` | Placeholder log file |

---

## Prerequisites

| Requirement | Notes |
|---|---|
| Bash ≥ 3.2 | Pre-installed on Linux & macOS |
| `tar`, `sed` | Standard UNIX utilities (pre-installed) |
| `python3` | Required to *run* the app (optional for setup) |

---

## How to Run the Script

### 1 — Clone the repo

```bash
git clone https://github.com/<YourUsername>/deploy_agent_<YourUsername>.git
cd deploy_agent_<YourUsername>
```

### 2 — Make the script executable

```bash
chmod +x setup_project.sh
```

### 3 — Run with a project suffix

```bash
./setup_project.sh <project_suffix>
```

**Example:**

```bash
./setup_project.sh cohort_A
```

This creates a directory called `attendance_tracker_cohort_A/` with the
full structure inside it.

### 4 — Follow the prompts

```
Update attendance thresholds? [y/N]:
```

- Enter **y** to be prompted for custom Warning (default 75%) and Failure
  (default 50%) thresholds. The script uses `sed` to patch `config.json`
  in-place with your values.
- Enter **N** (or press Enter) to keep the defaults.

### 5 — Run the Python application

```bash
cd attendance_tracker_cohort_A
python3 attendance_checker.py
cat reports/reports.log
```

---

## Generated Directory Structure

```
attendance_tracker_{input}/
├── attendance_checker.py     ← Main application logic
├── Helpers/
│   ├── assets.csv            ← Student attendance data
│   └── config.json           ← Threshold config (patched by sed)
└── reports/
    └── reports.log           ← Generated attendance report
```

---

## How to Trigger the Archive Feature (SIGINT Trap)

If you interrupt the script mid-execution with **Ctrl + C**, the trap
handler fires automatically:

```
^C
[WARN]  Interrupt received!  Bundling current state before exit …
[OK]    Archive created: attendance_tracker_cohort_A_archive.tar.gz
[INFO]  Incomplete project directory 'attendance_tracker_cohort_A' removed.
[WARN]  Setup aborted.  Goodbye.
```

What happens:
1. The current (possibly incomplete) project directory is compressed into
   `attendance_tracker_{input}_archive.tar.gz`.
2. The original directory is deleted so the workspace stays clean.
3. The script exits with code `130` (standard Ctrl+C exit code).

**To inspect the archive:**

```bash
tar -tzf attendance_tracker_cohort_A_archive.tar.gz
tar -xzf attendance_tracker_cohort_A_archive.tar.gz   # to restore
```

---

## Environment Health Check

At the end of every run the script verifies:

- **python3** — runs `python3 --version`; prints a success message if
  found or a warning with the download URL if missing.
- **Directory structure** — confirms every expected file and folder exists
  and reports any discrepancies.

---

## Design Decisions

### Cross-platform `sed`

GNU sed (Linux) and BSD sed (macOS) differ in their `-i` flag syntax.
The script detects the variant at runtime:

```bash
if sed --version 2>/dev/null | grep -q GNU; then
    sed -i "s/.../.../" file           # GNU
else
    sed -i '' "s/.../.../" file        # BSD / macOS
fi
```

### Input validation on thresholds

Both threshold prompts loop until the user supplies a valid integer
(1–100), and the failure threshold is enforced to be strictly less than
the warning threshold.

### Idempotent setup

Running the script twice on the same suffix removes the previous
directory first, so re-runs always produce a clean, consistent workspace.

---

## IaC Principles Demonstrated

| Principle | How it's achieved |
|---|---|
| **Reproducibility** | Every run produces identical directory layouts and file contents |
| **Efficiency** | Full setup in < 2 seconds vs. 10+ minutes of manual work |
| **Reliability** | Validation, input checking, and trap handling eliminate human error |
