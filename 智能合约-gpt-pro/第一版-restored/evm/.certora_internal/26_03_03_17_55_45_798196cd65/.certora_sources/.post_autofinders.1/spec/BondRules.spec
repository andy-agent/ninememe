methods {
    function bondRequired(uint256 batchValue) external returns (uint256);
}

rule bond_min_holds(uint256 x) {
    uint256 b = bondRequired(x);
    assert b >= 10000000000000000000;
}
