#!/usr/bin/env python3
"""
NeutralNet Test Report Generator

Generates HTML test report from pytest results.
"""

import argparse
import json
import os
import sys
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional


class TestReportGenerator:
    """Generate HTML test report."""
    
    def __init__(self, output_path: str):
        self.output_path = output_path
        self.results = {
            "timestamp": datetime.utcnow().isoformat(),
            "summary": {
                "total": 0,
                "passed": 0,
                "failed": 0,
                "skipped": 0,
                "error": 0
            },
            "test_suites": [],
            "fr_coverage": {},
            "tc_coverage": {}
        }
    
    def parse_pytest_results(self, log_dir: str = "test-results") -> Dict:
        """Parse pytest result logs."""
        log_path = Path(log_dir)
        
        if not log_path.exists():
            return self.results
        
        # Parse each test log
        for log_file in log_path.glob("*_tests.log"):
            suite_name = log_file.stem.replace("_tests", "")
            suite_results = self._parse_log_file(log_file)
            self.results["test_suites"].append({
                "name": suite_name,
                "results": suite_results
            })
            
            # Update summary
            for result in suite_results:
                self.results["summary"]["total"] += 1
                status = result.get("status", "unknown")
                if status in self.results["summary"]:
                    self.results["summary"][status] += 1
        
        return self.results
    
    def _parse_log_file(self, log_file: Path) -> List[Dict]:
        """Parse individual log file."""
        results = []
        
        try:
            with open(log_file, "r") as f:
                for line in f:
                    # Parse pytest output format
                    if line.startswith("tests/"):
                        parts = line.strip().split()
                        if len(parts) >= 2:
                            test_name = parts[0]
                            status = parts[1].lower()
                            
                            if status in ["passed", "failed", "skipped", "error"]:
                                results.append({
                                    "name": test_name,
                                    "status": status
                                })
        except Exception as e:
            print(f"Error parsing {log_file}: {e}")
        
        return results
    
    def calculate_fr_coverage(self) -> Dict:
        """Calculate FR coverage from test results."""
        fr_coverage = {}
        
        # FR to TC mapping
        fr_tc_map = {
            "FR-001": ["TC-001", "TC-002", "TC-003"],
            "FR-002": ["TC-010", "TC-011", "TC-012"],
            "FR-003": ["TC-020", "TC-021", "TC-022"],
            "FR-004": ["TC-030", "TC-031", "TC-032"],
            "FR-005": ["TC-040", "TC-041", "TC-042"],
            "FR-006": ["TC-050", "TC-051"],
            "FR-007": ["TC-060", "TC-061", "TC-062"],
            "FR-008": ["TC-070", "TC-071"],
            "FR-009": ["TC-080", "TC-081", "TC-082"],
            "FR-010": ["TC-090", "TC-091"],
            "FR-011": ["TC-100", "TC-101"],
            "FR-012": ["TC-110", "TC-111"],
            "FR-013": ["TC-120", "TC-121"],
            "FR-014": ["TC-130"],
            "FR-015": ["TC-140"],
        }
        
        for fr, tcs in fr_tc_map.items():
            # For now, assume all TCs are not covered
            # In real implementation, would check against actual test results
            fr_coverage[fr] = {
                "total_tc": len(tcs),
                "covered_tc": 0,
                "coverage_pct": 0.0,
                "tc_list": tcs
            }
        
        self.results["fr_coverage"] = fr_coverage
        return fr_coverage
    
    def generate_html(self) -> str:
        """Generate HTML report."""
        html = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>NeutralNet Test Report</title>
    <style>
        body {{
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            margin: 0;
            padding: 20px;
            background: #f5f5f5;
        }}
        .container {{
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            padding: 30px;
            border-radius: 8px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }}
        h1 {{
            color: #333;
            border-bottom: 3px solid #4CAF50;
            padding-bottom: 10px;
        }}
        h2 {{
            color: #555;
            margin-top: 30px;
        }}
        .summary {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
            gap: 15px;
            margin: 20px 0;
        }}
        .summary-card {{
            padding: 20px;
            border-radius: 8px;
            text-align: center;
        }}
        .summary-card.total {{ background: #e3f2fd; }}
        .summary-card.passed {{ background: #e8f5e9; }}
        .summary-card.failed {{ background: #ffebee; }}
        .summary-card.skipped {{ background: #fff3e0; }}
        .summary-card .number {{
            font-size: 36px;
            font-weight: bold;
            margin-bottom: 5px;
        }}
        .summary-card .label {{
            color: #666;
            font-size: 14px;
        }}
        table {{
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
        }}
        th, td {{
            padding: 12px;
            text-align: left;
            border-bottom: 1px solid #ddd;
        }}
        th {{
            background: #f5f5f5;
            font-weight: 600;
        }}
        .status-passed {{ color: #4CAF50; font-weight: bold; }}
        .status-failed {{ color: #f44336; font-weight: bold; }}
        .status-skipped {{ color: #ff9800; font-weight: bold; }}
        .fr-coverage {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 10px;
        }}
        .fr-item {{
            padding: 10px;
            border: 1px solid #ddd;
            border-radius: 4px;
        }}
        .fr-item .name {{
            font-weight: bold;
            margin-bottom: 5px;
        }}
        .fr-item .coverage {{
            font-size: 12px;
            color: #666;
        }}
        .timestamp {{
            color: #999;
            font-size: 12px;
            margin-top: 20px;
        }}
    </style>
</head>
<body>
    <div class="container">
        <h1>NeutralNet Test Report</h1>
        
        <h2>Summary</h2>
        <div class="summary">
            <div class="summary-card total">
                <div class="number">{self.results["summary"]["total"]}</div>
                <div class="label">Total Tests</div>
            </div>
            <div class="summary-card passed">
                <div class="number">{self.results["summary"]["passed"]}</div>
                <div class="label">Passed</div>
            </div>
            <div class="summary-card failed">
                <div class="number">{self.results["summary"]["failed"]}</div>
                <div class="label">Failed</div>
            </div>
            <div class="summary-card skipped">
                <div class="number">{self.results["summary"]["skipped"]}</div>
                <div class="label">Skipped</div>
            </div>
        </div>
        
        <h2>Test Suites</h2>
        <table>
            <thead>
                <tr>
                    <th>Suite</th>
                    <th>Total</th>
                    <th>Passed</th>
                    <th>Failed</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
"""
        
        for suite in self.results["test_suites"]:
            total = len(suite["results"])
            passed = sum(1 for r in suite["results"] if r["status"] == "passed")
            failed = sum(1 for r in suite["results"] if r["status"] == "failed")
            status = "PASSED" if failed == 0 else "FAILED"
            status_class = "status-passed" if failed == 0 else "status-failed"
            
            html += f"""
                <tr>
                    <td>{suite["name"].title()}</td>
                    <td>{total}</td>
                    <td>{passed}</td>
                    <td>{failed}</td>
                    <td class="{status_class}">{status}</td>
                </tr>
"""
        
        html += f"""
            </tbody>
        </table>
        
        <h2>FR Coverage</h2>
        <div class="fr-coverage">
"""
        
        for fr, coverage in self.results["fr_coverage"].items():
            html += f"""
            <div class="fr-item">
                <div class="name">{fr}</div>
                <div class="coverage">{coverage["covered_tc"]}/{coverage["total_tc"]} TCs ({coverage["coverage_pct"]:.1f}%)</div>
            </div>
"""
        
        html += f"""
        </div>
        
        <div class="timestamp">
            Generated: {self.results["timestamp"]}
        </div>
    </div>
</body>
</html>
"""
        
        return html
    
    def save_report(self):
        """Save HTML report to file."""
        html = self.generate_html()
        
        with open(self.output_path, "w") as f:
            f.write(html)
        
        print(f"Report saved to: {self.output_path}")


def main():
    parser = argparse.ArgumentParser(description="Generate NeutralNet test report")
    parser.add_argument("--output", "-o", default="test-results/report.html",
                       help="Output HTML file path")
    parser.add_argument("--log-dir", "-l", default="test-results",
                       help="Directory containing test logs")
    
    args = parser.parse_args()
    
    generator = TestReportGenerator(args.output)
    generator.parse_pytest_results(args.log_dir)
    generator.calculate_fr_coverage()
    generator.save_report()


if __name__ == "__main__":
    main()
