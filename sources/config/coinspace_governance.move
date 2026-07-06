// ============================================================
// FILE: sources/coinspace_governance.move
// MODULE: Multi-Sig Governance untuk Fee Recipient
// ============================================================
module coinspace_contract::coinspace_governance {

    use coinspace_contract::coinspace_errors;

    const MAX_ADMINS: u64 = 5;
    const APPROVAL_THRESHOLD: u64 = 2;

    public struct GovernanceConfig has key {
        id: UID,
        admins: vector<address>,    
        pending_fee_recipient: Option<address>,   
        approvals: vector<bool>,
        approval_count: u64,        
    }

    fun init(ctx: &mut TxContext) {
        let deployer = tx_context::sender(ctx);
        
        let admins = vector[ deployer ];
        let approvals = vector[ false ];

        let governance = GovernanceConfig {
            id: object::new(ctx),
            admins,
            pending_fee_recipient: option::none(),
            approvals,
            approval_count: 0,
        };
        transfer::share_object(governance);
    }

    // ============================================================
    // PUBLIC ENTRY FUNCTIONS
    // ============================================================

    public fun add_admin(
        gov: &mut GovernanceConfig, 
        new_admin: address, 
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        assert!(is_admin(gov, sender), coinspace_errors::e_not_admin());
        assert!(!is_admin(gov, new_admin), coinspace_errors::e_already_admin());
        assert!(vector::length(&gov.admins) < MAX_ADMINS, coinspace_errors::e_max_admins_reached());

        vector::push_back(&mut gov.admins, new_admin);
        vector::push_back(&mut gov.approvals, false);
    }

    public fun propose_fee_recipient(
        gov: &mut GovernanceConfig, 
        new_recipient: address, 
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        assert!(is_admin(gov, sender), coinspace_errors::e_not_admin());

        gov.pending_fee_recipient = option::some(new_recipient);
        reset_approvals(gov);
        
        set_approval(gov, sender, true);
        gov.approval_count = 1;
    }

    public fun approve_fee_recipient(
        gov: &mut GovernanceConfig, 
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        assert!(is_admin(gov, sender), coinspace_errors::e_not_admin());
        assert!(option::is_some(&gov.pending_fee_recipient), coinspace_errors::e_no_active_proposal());

        if (!has_approved(gov, sender)) {
            set_approval(gov, sender, true);
            gov.approval_count = gov.approval_count + 1;
        }
    }

    // ============================================================
    // PACKAGE-LEVEL FUNCTIONS (Hanya dipanggil oleh coinspace_config)
    // ============================================================

    public(package) fun check_and_clear_ratified_proposal(
        gov: &mut GovernanceConfig, 
        ctx: &TxContext
    ): address {
        let sender = tx_context::sender(ctx);
        assert!(is_admin(gov, sender), coinspace_errors::e_not_admin());
        assert!(option::is_some(&gov.pending_fee_recipient), coinspace_errors::e_no_active_proposal());
        assert!(gov.approval_count >= APPROVAL_THRESHOLD, coinspace_errors::e_proposal_not_met());

        let ratified_recipient = *option::borrow(&gov.pending_fee_recipient);
        
        gov.pending_fee_recipient = option::none();
        reset_approvals(gov);
        gov.approval_count = 0;

        ratified_recipient
    }

    // ============================================================
    // VIEW FUNCTIONS
    // ============================================================

    public fun is_admin(gov: &GovernanceConfig, addr: address): bool {
        let mut i = 0;
        let len = vector::length(&gov.admins);
        while (i < len) {
            if (*vector::borrow(&gov.admins, i) == addr) { return true };
            i = i + 1;
        };
        false
    }

    public fun get_admins(gov: &GovernanceConfig): vector<address> {
        gov.admins
    }

    public fun get_pending_recipient(gov: &GovernanceConfig): Option<address> {
        gov.pending_fee_recipient
    }

    public fun get_approval_count(gov: &GovernanceConfig): u64 {
        gov.approval_count
    }

    public fun get_approval_threshold(): u64 {
        APPROVAL_THRESHOLD
    }

    public fun get_max_admins(): u64 {
        MAX_ADMINS
    }

    // ============================================================
    // INTERNAL HELPERS
    // ============================================================

    fun reset_approvals(gov: &mut GovernanceConfig) {
        let mut i = 0;
        let len = vector::length(&gov.approvals);
        while (i < len) {
            *vector::borrow_mut(&mut gov.approvals, i) = false;
            i = i + 1;
        };
        gov.approval_count = 0; // ✅ FIX: Reset approval_count juga!
    }

    fun has_approved(gov: &GovernanceConfig, addr: address): bool {
        let mut i = 0;
        let len = vector::length(&gov.admins);
        while (i < len) {
            if (*vector::borrow(&gov.admins, i) == addr) {
                return *vector::borrow(&gov.approvals, i)
            };
            i = i + 1;
        };
        false
    }

    fun set_approval(gov: &mut GovernanceConfig, addr: address, approved: bool) {
        let mut i = 0;
        let len = vector::length(&gov.admins);
        while (i < len) {
            if (*vector::borrow(&gov.admins, i) == addr) {
                *vector::borrow_mut(&mut gov.approvals, i) = approved;
                return
            };
            i = i + 1;
        };
        // ✅ FIX: Abort kalo admin gak ditemukan
        abort coinspace_errors::e_not_admin()
    }

    // ============================================================
    // TEST HELPERS
    // ============================================================
    #[test_only]
    #[allow(deprecated_usage)]
    public fun create_gov_for_testing(ctx: &mut TxContext): GovernanceConfig {
        let deployer = tx_context::sender(ctx);
        let mut admins = vector::empty<address>();
        vector::push_back(&mut admins, deployer);
        let mut approvals = vector::empty<bool>();
        vector::push_back(&mut approvals, false);

        GovernanceConfig {
            id: object::new(ctx),
            admins,
            pending_fee_recipient: option::none(),
            approvals,
            approval_count: 0,
        }
    }

    #[test_only]
    public fun destroy_gov_for_testing(gov: GovernanceConfig) {
        let GovernanceConfig {
            id,
            admins: _,
            pending_fee_recipient: _,
            approvals: _,
            approval_count: _,
        } = gov;
        object::delete(id);
    }
}