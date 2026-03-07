"""
TC-050 ~ TC-051: FR-006 Adapter Layer Consistency Test Cases

功能需求: FR-006 调用适配层
覆盖范围: Provider适配、统一接口、错误映射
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
# TC-050: Adapter Response Consistency
# =============================================================================

TC_050 = TestCase(
    id="TC-050",
    name="适配层 - 跨Provider响应一致性",
    fr_id="FR-006",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "适配层实现完成",
        "所有Provider可用(gpt/claude/gemini/kimi/deepseek/doubao)",
        "统一响应格式已定义"
    ],
    
    steps=[
        "1. 构造统一格式的请求",
        "2. 分别发送到不同Provider",
        "3. 验证所有Provider响应结构一致",
        "4. 验证响应字段类型一致",
        "5. 验证token计数格式一致",
        "6. 验证finish_reason映射一致",
        "7. 测试流式响应格式一致性"
    ],
    
    expected_results=[
        "所有Provider响应结构一致",
        "核心字段(content/role/usage)存在",
        "token计数格式统一",
        "finish_reason映射正确",
        "流式响应格式一致",
        "响应时间符合SLA"
    ],
    
    test_data={
        "providers": ["gpt-4", "claude-3", "gemini-pro", "kimi", "deepseek", "doubao"],
        "unified_request": {
            "model": "provider-specific-model-id",
            "messages": [{"role": "user", "content": "Hello, world!"}],
            "temperature": 0.7,
            "max_tokens": 100
        },
        "expected_response_fields": [
            "id", "object", "created", "model",
            "choices", "usage", "finish_reason"
        ]
    },
    
    success_criteria="所有Provider响应结构一致",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_adapter.py::test_response_consistency"
)


# =============================================================================
# TC-051: Adapter Error Mapping
# =============================================================================

TC_051 = TestCase(
    id="TC-051",
    name="适配层 - 错误码统一映射",
    fr_id="FR-006",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "错误映射表已定义",
        "Provider错误场景可模拟"
    ],
    
    steps=[
        "1. 测试Provider 401错误映射",
        "2. 测试Provider 429错误映射",
        "3. 测试Provider 500错误映射",
        "4. 测试Provider超时错误映射",
        "5. 测试Provider内容过滤错误映射",
        "6. 测试Provider上下文长度错误映射",
        "7. 验证错误信息可追溯Provider",
        "8. 验证重试策略按错误类型配置"
    ],
    
    expected_results=[
        "401映射为NN-4002(Invalid Signature)",
        "429映射为NN-4004(Quota Exceeded)",
        "500映射为NN-5003(SHA Provider Error)",
        "超时映射为可重试错误",
        "内容过滤映射为特定错误码",
        "上下文长度映射为NN-4001",
        "错误信息包含Provider标识",
        "重试策略符合错误类型"
    ],
    
    test_data={
        "error_mapping": [
            {"provider_error": 401, "nn_code": "NN-4002", "description": "Invalid Signature"},
            {"provider_error": 403, "nn_code": "NN-4002", "description": "Permission Denied"},
            {"provider_error": 429, "nn_code": "NN-4004", "description": "Quota Exceeded"},
            {"provider_error": 500, "nn_code": "NN-5003", "description": "SHA Provider Error"},
            {"provider_error": 503, "nn_code": "NN-5003", "description": "Service Unavailable"},
            {"provider_error": "timeout", "nn_code": "NN-5003", "retryable": True},
            {"provider_error": "content_filter", "nn_code": "NN-4001", "description": "Content Filtered"},
            {"provider_error": "context_length", "nn_code": "NN-4001", "description": "Context Too Long"}
        ]
    },
    
    success_criteria="错误码正确映射且可追溯",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_adapter_errors.py::test_error_mapping"
)


# Export all test cases
TEST_CASES = [TC_050, TC_051]
