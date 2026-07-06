// ============================================================
// FILE: sources/coinspace_config.move
// MODULE: Platform Configuration & Circuit Breaker
// ============================================================
module coinspace_contract::coinspace_config {
    use coinspace_contract::coinspace_governance::{Self, GovernanceConfig};
    use coinspace_contract::coinspace_errors;

    const DEFAULT_FEE_BASIS_POINTS: u64 = 500;

    public struct PlatformConfig has key {
        id: UID,
        fee_recipient: address,
        fee_basis_points: u64,
        is_paused: bool,
    }

    fun init(ctx: &mut TxContext) {
        let config = PlatformConfig {
            id: object::new(ctx),
            fee_recipient: tx_context::sender(ctx),
            fee_basis_points: DEFAULT_FEE_BASIS_POINTS,
            is_paused: false,
        };
        transfer::share_object(config);
    }

    // ============================================================
    // GOVERNANCE EXECUTION
    // ============================================================

    public fun execute_fee_recipient(
        gov: &mut GovernanceConfig,
        config: &mut PlatformConfig,
        _ctx: &mut TxContext
    ) {
        let new_recipient = coinspace_governance::check_and_clear_ratified_proposal(gov, _ctx);
        config.fee_recipient = new_recipient;
    }

    public fun update_fee_basis_points(
        config: &mut PlatformConfig,
        gov: &GovernanceConfig,
        new_fee_bps: u64,
        _ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(_ctx);
        assert!(coinspace_governance::is_admin(gov, sender), coinspace_errors::e_not_admin());
        config.fee_basis_points = new_fee_bps;
    }

    // ============================================================
    // CIRCUIT BREAKER
    // ============================================================

    public fun pause(
        config: &mut PlatformConfig, 
        gov: &GovernanceConfig, 
        _ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(_ctx);
        assert!(coinspace_governance::is_admin(gov, sender), coinspace_errors::e_not_admin());
        config.is_paused = true;
    }

    public fun unpause(
        config: &mut PlatformConfig, 
        gov: &GovernanceConfig, 
        _ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(_ctx);
        assert!(coinspace_governance::is_admin(gov, sender), coinspace_errors::e_not_admin());
        config.is_paused = false;
    }

    // ============================================================
    // VIEW FUNCTIONS
    // ============================================================

    public fun get_fee_recipient(config: &PlatformConfig): address {
        config.fee_recipient
    }

    public fun get_fee_basis_points(config: &PlatformConfig): u64 {
        config.fee_basis_points
    }

    public fun is_paused(config: &PlatformConfig): bool {
        config.is_paused
    }

    public fun assert_not_paused(config: &PlatformConfig) {
        assert!(!config.is_paused, coinspace_errors::e_platform_paused());
    }

    public fun get_default_fee(): u64 {
        DEFAULT_FEE_BASIS_POINTS
    }

    // ============================================================
    // TEST HELPERS
    // ============================================================
    #[test_only]
    public fun create_config_for_testing(fee_recipient: address, ctx: &mut TxContext): PlatformConfig {
        PlatformConfig {
            id: object::new(ctx),
            fee_recipient,
            fee_basis_points: DEFAULT_FEE_BASIS_POINTS,
            is_paused: false,
        }
    }

    #[test_only]
    public fun share_config_for_testing(config: PlatformConfig) {
        transfer::share_object(config);
    }

    #[test_only]
    public fun destroy_config_for_testing(config: PlatformConfig) {
        let PlatformConfig { id, fee_recipient: _, fee_basis_points: _, is_paused: _ } = config;
        object::delete(id);
    }

    #[test_only]
    public fun create_paused_config_for_testing(fee_recipient: address, ctx: &mut TxContext): PlatformConfig {
        PlatformConfig {
            id: object::new(ctx),
            fee_recipient,
            fee_basis_points: DEFAULT_FEE_BASIS_POINTS,
            is_paused: true,
        }
    }
}