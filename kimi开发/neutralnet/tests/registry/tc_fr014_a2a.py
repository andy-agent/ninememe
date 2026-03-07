"""
TC-130: FR-014 A2A Phase-1 Protocol Compatibility Test Case

功能需求: FR-014 A2A Phase-1接口预留
覆盖范围: 协议对象兼容性、基础接口
"""

from dataclasses import dataclass
from typing import List, Optional


@dataclass
class TestCase:
    """Test case definition structure."""
    id: str
    name: str
    fr_id: str
    priority: str
    test_type: str
    preconditions: List[str]
    steps: List[str]
    expected_results: List[str]
    test_data: dict
    success_criteria: str
    related_defects: List[str]
    automated: bool
    automation_script: Optional[str]


# =============================================================================
# TC-130: A2A Protocol Compatibility
# =============================================================================

TC_130 = TestCase(
    id="TC-130",
    name="A2A协议 - Phase-1兼容性",
    fr_id="FR-014",
    priority="P2",
    test_type="contract",
    
    preconditions=[
        "A2A协议规范已定义",
        "NeutralNet对象已实现",
        "协议转换层已实现"
    ],
    
    steps=[
        "1. 验证A2A discover对象与NeutralNet兼容",
        "2. 验证A2A list对象与NeutralNet兼容",
        "3. 验证A2A invoke对象与NeutralNet兼容",
        "4. 验证A2A settle对象与NeutralNet兼容",
        "5. 测试A2A到NeutralNet协议转换",
        "6. 测试NeutralNet到A2A协议转换",
        "7. 验证字段映射正确",
        "8. 验证扩展字段可透传"
    ],
    
    expected_results=[
        "A2A discover与NeutralNet Session兼容",
        "A2A list与NeutralNet discover兼容",
        "A2A invoke与NeutralNet invoke兼容",
        "A2A settle与NeutralNet settlement兼容",
        "协议双向转换正确",
        "字段映射准确",
        "扩展字段可透传",
        "不破坏现有功能"
    ],
    
    test_data={
        "a2a_objects": {
            "discover": {
                "fields": ["capability", "constraints", "price"],
                "maps_to": "NeutralNet Session + Endpoint"
            },
            "list": {
                "fields": ["items", "pagination"],
                "maps_to": "NeutralNet discover response"
            },
            "invoke": {
                "fields": ["task", "parameters", "callback"],
                "maps_to": "NeutralNet invoke request"
            },
            "settle": {
                "fields": ["transaction", "proof"],
                "maps_to": "NeutralNet settlement"
            }
        },
        "compatibility_checks": [
            "field_presence",
            "type_compatibility",
            "required_fields",
            "extension_handling"
        ]
    },
    
    success_criteria="协议对象兼容现有Session/Settlement体系",
    related_defects=[],
    automated=False,
    automation_script="tests/contract/test_a2a_compatibility.py::test_protocol_compatibility"
)


# Export all test cases
TEST_CASES = [TC_130]
