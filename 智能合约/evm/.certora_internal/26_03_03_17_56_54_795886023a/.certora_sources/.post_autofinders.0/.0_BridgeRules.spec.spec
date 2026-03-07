methods {
    function messageLength() external returns (uint256);
}

rule message_len_constant() {
    uint256 len = messageLength();
    assert len == 253;
}
