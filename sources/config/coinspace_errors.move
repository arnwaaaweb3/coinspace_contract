// ============================================================
// FILE: sources/coinspace_errors.move
// MODULE: Error Codes Terpusat untuk Seluruh Package
// ============================================================
module coinspace_contract::coinspace_errors {
    
    // ============================================================
    // MODULE ERRORS (100-199)
    // ============================================================
    const EFileTooLarge: u64 = 100;
    const EInvalidContentHash: u64 = 101;
    const ENotCreator: u64 = 102;
    const ESupplyExhausted: u64 = 103;
    const EInvalidModuleType: u64 = 104;
    const EModuleAlreadyHidden: u64 = 105;
    const EInvalidRoyalty: u64 = 106;
    const EModuleHidden: u64 = 107;
    const EAlreadyReported: u64 = 108;
    const EModuleNotHidden: u64 = 109;

    // ============================================================
    // MARKETPLACE ERRORS (200-299)
    // ============================================================
    const EInsufficientPayment: u64 = 200;
    const EInvalidSplit: u64 = 201;
    const EPurchaseFailed: u64 = 202;
    const EAccessAlreadyGranted: u64 = 203;

    // ============================================================
    // CONFIG ERRORS (300-399)
    // ============================================================
    const ENotAdmin: u64 = 300;
    const EAlreadyAdmin: u64 = 301;
    const EMaxAdminsReached: u64 = 302;
    const EPlatformPaused: u64 = 303;
    const EAlreadyPaused: u64 = 304;
    const EAlreadyUnpaused: u64 = 305;
    const EInvalidFee: u64 = 306;
    const ENoActiveProposal: u64 = 307;
    const EProposalNotMet: u64 = 308;

    // ============================================================
    // GOVERNANCE ERRORS (400-499)
    // ============================================================
    const ENotEnoughApprovals: u64 = 400;
    const EProposalExpired: u64 = 401;
    const EAlreadyVoted: u64 = 402;

    // ============================================================
    // PUBLIC GETTER FUNCTIONS
    // ============================================================
    
    // Module Errors
    public fun e_file_too_large(): u64 { EFileTooLarge }
    public fun e_invalid_content_hash(): u64 { EInvalidContentHash }
    public fun e_not_creator(): u64 { ENotCreator }
    public fun e_supply_exhausted(): u64 { ESupplyExhausted }
    public fun e_invalid_module_type(): u64 { EInvalidModuleType }
    public fun e_module_already_hidden(): u64 { EModuleAlreadyHidden }
    public fun e_invalid_royalty(): u64 { EInvalidRoyalty }
    public fun e_module_hidden(): u64 { EModuleHidden }
    public fun e_already_reported(): u64 { EAlreadyReported }
    public fun e_module_not_hidden(): u64 { EModuleNotHidden }

    // Marketplace Errors
    public fun e_insufficient_payment(): u64 { EInsufficientPayment }
    public fun e_invalid_split(): u64 { EInvalidSplit }
    public fun e_purchase_failed(): u64 { EPurchaseFailed }
    public fun e_access_already_granted(): u64 { EAccessAlreadyGranted }

    // Config Errors
    public fun e_not_admin(): u64 { ENotAdmin }
    public fun e_already_admin(): u64 { EAlreadyAdmin }
    public fun e_max_admins_reached(): u64 { EMaxAdminsReached }
    public fun e_platform_paused(): u64 { EPlatformPaused }
    public fun e_already_paused(): u64 { EAlreadyPaused }
    public fun e_already_unpaused(): u64 { EAlreadyUnpaused }
    public fun e_invalid_fee(): u64 { EInvalidFee }
    public fun e_no_active_proposal(): u64 { ENoActiveProposal }
    public fun e_proposal_not_met(): u64 { EProposalNotMet }

    // Governance Errors
    public fun e_not_enough_approvals(): u64 { ENotEnoughApprovals }
    public fun e_proposal_expired(): u64 { EProposalExpired }
    public fun e_already_voted(): u64 { EAlreadyVoted }
}