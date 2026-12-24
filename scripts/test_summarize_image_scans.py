"""Contrôler la lecture des rapports sans lancer de scanner ou de réseau."""
import json
import tempfile
import unittest
from pathlib import Path

from summarize_image_scans import enforce_clean_reports, read_report, render


class TrivyReportTests(unittest.TestCase):
    def test_counts_distinct_and_fixable(self):
        with tempfile.TemporaryDirectory() as folder:
            report = Path(folder) / "api.json"
            report.write_text(json.dumps({"Results": [
                {"Target": "packages", "Vulnerabilities": [
                    {"Severity": "HIGH", "VulnerabilityID": "CVE-1", "FixedVersion": "1.2"},
                    {"Severity": "CRITICAL", "VulnerabilityID": "CVE-1"},
                    {"Severity": "MEDIUM", "VulnerabilityID": "CVE-2"},
                ]},
                {"Target": "other packages", "Vulnerabilities": [
                    {"Severity": "HIGH", "VulnerabilityID": "CVE-3", "FixedVersion": "4.5"},
                ]},
            ]}), encoding="utf-8")
            counts, distinct, fixable = read_report(report)
            self.assertEqual(counts["HIGH"], 2)
            self.assertEqual(counts["CRITICAL"], 1)
            self.assertEqual(distinct, 2)
            self.assertEqual(fixable, 2)
            self.assertIn("| api | 1 | 2 | 2 | 2 |", render([report]))

    def test_invalid_scan_never_passes(self):
        with tempfile.TemporaryDirectory() as folder:
            report = Path(folder) / "postgresql.json"
            report.write_text("{}", encoding="utf-8")
            with self.assertRaises(ValueError):
                read_report(report)
            with self.assertRaises(FileNotFoundError):
                read_report(Path(folder) / "absent.json")

    def test_empty_or_malformed_results_fail_closed(self):
        cases = [
            {"Results": []},
            {"Results": [{}]},
            {"Results": [{"Target": ""}]},
            {"Results": [{"Target": "packages", "Vulnerabilities": {}}]},
            {"Results": [{"Target": "packages", "Vulnerabilities": [{"Severity": "HIGH"}]}]},
            {"Results": [{"Target": "packages", "Vulnerabilities": [{"VulnerabilityID": "CVE-1"}]}]},
        ]
        with tempfile.TemporaryDirectory() as folder:
            report = Path(folder) / "api.json"
            for case in cases:
                with self.subTest(case=case):
                    report.write_text(json.dumps(case), encoding="utf-8")
                    with self.assertRaises(ValueError):
                        enforce_clean_reports([report])
            with self.assertRaises(ValueError):
                enforce_clean_reports([])

    def test_valid_clean_target_and_comparison_only(self):
        with tempfile.TemporaryDirectory() as folder:
            retained = Path(folder) / "api.json"
            upstream = Path(folder) / "postgresql-amont.json"
            for result in [{"Target": "packages"}, {"Target": "packages", "Vulnerabilities": None},
                           {"Target": "packages", "Vulnerabilities": []}]:
                with self.subTest(result=result):
                    retained.write_text(json.dumps({"Results": [result]}), encoding="utf-8")
                    enforce_clean_reports([retained])
            upstream.write_text(json.dumps({"Results": [{"Target": "packages", "Vulnerabilities": [
                {"Severity": "CRITICAL", "VulnerabilityID": "CVE-1"},
            ]}]}), encoding="utf-8")
            self.assertIn("| postgresql-amont | 1 | 0 | 1 | 0 |", render([retained, upstream]))
            with self.assertRaisesRegex(ValueError, "CRITICAL"):
                enforce_clean_reports([retained, upstream])

    def test_high_blocks_retained_image(self):
        with tempfile.TemporaryDirectory() as folder:
            report = Path(folder) / "frontend.json"
            report.write_text(json.dumps({"Results": [{"Target": "packages", "Vulnerabilities": [
                {"Severity": "HIGH", "VulnerabilityID": "CVE-1"},
            ]}]}), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "HIGH"):
                enforce_clean_reports([report])


if __name__ == "__main__":
    unittest.main()
