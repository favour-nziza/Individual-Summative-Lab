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
