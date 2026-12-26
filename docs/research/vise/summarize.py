"""Summarise the VISE audit's published counts using only the standard library."""

import csv
from collections import Counter
from pathlib import Path

EVIDENCE = ("reported", "released", "mod_source", "mapped", "composite",
            "main_only", "external", "blocked")
CONFIDENCE = ("high", "medium", "low")
FIELDS = ("assessments", *EVIDENCE, *CONFIDENCE)


def summarize(stream):
    reader = csv.DictReader(stream)
    if reader.fieldnames != ["id", "area", *FIELDS]:
        raise ValueError("Unexpected CSV header")
    totals = Counter()
    areas = {}
    for row in reader:
        key = row["id"]
        if not key or key in areas or not row["area"] or None in row:
            raise ValueError(f"Invalid or duplicate area on line {reader.line_num}")
        values = {field: int(row[field]) for field in FIELDS}
        size = values["assessments"]
        if size <= 0 or min(values.values()) < 0:
            raise ValueError(f"Invalid count for {key}")
        for group in (EVIDENCE, CONFIDENCE):
            if sum(values[field] for field in group) != size:
                raise ValueError(f"Inconsistent {group[0]} group for {key}")
        areas[key] = values
        totals.update(values)
    if not areas:
        raise ValueError("No audit areas")
    return areas, totals


def main():
    with Path(__file__).with_name("capabilities.csv").open(
        newline="", encoding="utf-8-sig"
    ) as stream:
        areas, totals = summarize(stream)
    size = totals["assessments"]
    print(f"{size} assessments across {len(areas)} areas")
    for field in (*EVIDENCE, *CONFIDENCE):
        n = totals[field]
        print(f"{field:12} {n:2}  {n / size:5.1%}")
    for field in ("main_only", "blocked"):
        affected = [key for key, values in areas.items() if values[field]]
        print(f"{field} in {len(affected)} areas: {', '.join(affected)}")


if __name__ == "__main__":
    main()
