methods {
    function messageLength() external returns (uint256) envfree;
}

rule message_len_constant() {
    uint256 len = messageLength();
    assert len == 253;
}
