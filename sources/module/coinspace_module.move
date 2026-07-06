// ============================================================
// FILE: sources/coinspace_module.move
// MODULE: Manajemen Modul & Metadata Konten Inti
// ============================================================
module coinspace_contract::coinspace_module {

    use sui::event;
    use sui::clock::{Self, Clock};
    
    // Import error codes terpusat
    use coinspace_contract::coinspace_errors;

    // ============================================================
    // CONSTANTS
    // ============================================================
    const MAX_FILE_SIZE_BYTES: u64 = 15_728_640; // 15MB
    const MAX_ROYALTY_BPS: u64 = 10_000; // 100%
    const TYPE_STANDARD: u8 = 0;
    const TYPE_COLLECTIBLE: u8 = 1;

    // ============================================================
    // MAIN STRUCT: PaidModule
    // ============================================================
    public struct PaidModule has key, store {
        id: UID,
        title: vector<u8>,
        description: vector<u8>,
        creator: address,
        arweave_url: vector<u8>,
        price: u64, // dalam MIST (1 SUI = 10^9 MIST)
        module_type: u8, // 0 = Standard, 1 = Collectible
        max_supply: u64, // 0 untuk Standard
        current_supply: u64,
        creator_royalty_bps: u64,
        file_size_bytes: u64,
        content_hash: vector<u8>, // SHA-256
        report_count: u64,
        is_hidden: bool,
        created_at: u64,
        updated_at: u64,
    }

    // ============================================================
    // EVENTS
    // ============================================================
    public struct ModulePublished has copy, drop {
        module_id: address,
        creator: address,
        module_type: u8,
        price: u64,
        timestamp: u64,
    }

    public struct ModuleUnhidden has copy, drop {
        module_id: address,
        creator: address,
        timestamp: u64,
    }

    public struct SupplyIncremented has copy, drop {
        module_id: address,
        new_supply: u64,
        timestamp: u64,
    }

    public struct PriceUpdated has copy, drop {
        module_id: address,
        old_price: u64,
        new_price: u64,
        timestamp: u64,
    }

    // ============================================================
    // PUBLISH FUNCTION
    // ============================================================
    public fun publish_module(
        title: vector<u8>,
        description: vector<u8>,
        arweave_url: vector<u8>,
        price: u64,
        module_type: u8,
        max_supply: u64,
        creator_royalty_bps: u64,
        file_size_bytes: u64,
        content_hash: vector<u8>,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let creator = tx_context::sender(ctx);
        let timestamp = clock::timestamp_ms(clock);

        // Validasi input
        assert!(file_size_bytes <= MAX_FILE_SIZE_BYTES, coinspace_errors::e_file_too_large());
        assert!(!vector::is_empty(&content_hash), coinspace_errors::e_invalid_content_hash());
        assert!(creator_royalty_bps <= MAX_ROYALTY_BPS, coinspace_errors::e_invalid_royalty());

        // Normalisasi berdasarkan tipe module
        let (normalized_type, normalized_max_supply, normalized_royalty) =
            if (module_type == TYPE_COLLECTIBLE) {
                assert!(max_supply > 0, coinspace_errors::e_invalid_module_type());
                (TYPE_COLLECTIBLE, max_supply, creator_royalty_bps)
            } else if (module_type == TYPE_STANDARD) {
                (TYPE_STANDARD, 0, 0)
            } else {
                abort coinspace_errors::e_invalid_module_type()
            };

        // Buat objek module
        let new_module = PaidModule {
            id: object::new(ctx),
            title,
            description,
            creator,
            arweave_url,
            price,
            module_type: normalized_type,
            max_supply: normalized_max_supply,
            current_supply: 0,
            creator_royalty_bps: normalized_royalty,
            file_size_bytes,
            content_hash,
            report_count: 0,
            is_hidden: false,
            created_at: timestamp,
            updated_at: timestamp,
        };

        let module_id = object::uid_to_address(&new_module.id);
        
        // Share ke publik (bisa diakses semua orang)
        transfer::share_object(new_module);

        // Emit event untuk indexer
        event::emit(ModulePublished {
            module_id,
            creator,
            module_type: normalized_type,
            price,
            timestamp,
        });
    }

    // ============================================================
    // UNHIDE MODULE (Hanya Creator)
    // ============================================================
    public fun unhide_module(
        paid_mod: &mut PaidModule,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let sender = tx_context::sender(ctx);
        assert!(sender == paid_mod.creator, coinspace_errors::e_not_creator());
        assert!(paid_mod.is_hidden == true, coinspace_errors::e_module_already_hidden());

        paid_mod.is_hidden = false;
        paid_mod.report_count = 0;
        paid_mod.updated_at = clock::timestamp_ms(clock);

        event::emit(ModuleUnhidden {
            module_id: object::uid_to_address(&paid_mod.id),
            creator: sender,
            timestamp: clock::timestamp_ms(clock),
        });
    }

    // ============================================================
    // UPDATE PRICE (Hanya Creator)
    // ============================================================
    public fun update_price(
        paid_mod: &mut PaidModule,
        new_price: u64,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let sender = tx_context::sender(ctx);
        assert!(sender == paid_mod.creator, coinspace_errors::e_not_creator());
        assert!(!paid_mod.is_hidden, coinspace_errors::e_module_hidden());

        let old_price = paid_mod.price;
        paid_mod.price = new_price;
        paid_mod.updated_at = clock::timestamp_ms(clock);

        event::emit(PriceUpdated {
            module_id: object::uid_to_address(&paid_mod.id),
            old_price,
            new_price,
            timestamp: clock::timestamp_ms(clock),
        });
    }

    // ============================================================
    // UPDATE ARWEAVE URL (Hanya Creator)
    // ============================================================
    public fun update_arweave_url(
        paid_mod: &mut PaidModule,
        new_url: vector<u8>,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let sender = tx_context::sender(ctx);
        assert!(sender == paid_mod.creator, coinspace_errors::e_not_creator());
        assert!(!paid_mod.is_hidden, coinspace_errors::e_module_hidden());

        paid_mod.arweave_url = new_url;
        paid_mod.updated_at = clock::timestamp_ms(clock);
    }

    // ============================================================
    // INTERNAL PACKAGE FUNCTIONS (Hanya untuk module dalam package)
    // ============================================================
    
    /// Increment supply saat mint collectible (dipanggil oleh marketplace)
    public(package) fun increment_supply(
        paid_mod: &mut PaidModule,
        clock: &Clock,
    ) {
        assert!(paid_mod.module_type == TYPE_COLLECTIBLE, coinspace_errors::e_invalid_module_type());
        assert!(paid_mod.current_supply < paid_mod.max_supply, coinspace_errors::e_supply_exhausted());
        assert!(!paid_mod.is_hidden, coinspace_errors::e_module_hidden());

        paid_mod.current_supply = paid_mod.current_supply + 1;
        paid_mod.updated_at = clock::timestamp_ms(clock);

        event::emit(SupplyIncremented {
            module_id: object::uid_to_address(&paid_mod.id),
            new_supply: paid_mod.current_supply,
            timestamp: clock::timestamp_ms(clock),
        });
    }

    /// Update status moderasi (dipanggil oleh coinspace_moderation)
    public(package) fun mutate_moderation_status(
        paid_mod: &mut PaidModule,
        new_count: u64,
        should_hide: bool,
        timestamp: u64,
    ) {
        paid_mod.report_count = new_count;
        if (should_hide) {
            paid_mod.is_hidden = true;
        };
        paid_mod.updated_at = timestamp;
    }

    /// Cek apakah supply sudah habis
    public(package) fun is_supply_exhausted(paid_mod: &PaidModule): bool {
        paid_mod.module_type == TYPE_COLLECTIBLE &&
        paid_mod.current_supply >= paid_mod.max_supply
    }

    // ============================================================
    // VIEW FUNCTIONS (Read-Only)
    // ============================================================
    public fun get_id(paid_mod: &PaidModule): address {
        object::uid_to_address(&paid_mod.id)
    }

    public fun get_price(paid_mod: &PaidModule): u64 {
        paid_mod.price
    }

    public fun get_creator(paid_mod: &PaidModule): address {
        paid_mod.creator
    }

    public fun get_module_id(paid_mod: &PaidModule): address {
        object::uid_to_address(&paid_mod.id)
    }

    public fun get_module_type(paid_mod: &PaidModule): u8 {
        paid_mod.module_type
    }

    public fun is_standard(paid_mod: &PaidModule): bool {
        paid_mod.module_type == TYPE_STANDARD
    }

    public fun is_collectible(paid_mod: &PaidModule): bool {
        paid_mod.module_type == TYPE_COLLECTIBLE
    }

    public fun is_free(paid_mod: &PaidModule): bool {
        paid_mod.price == 0
    }

    public fun is_hidden(paid_mod: &PaidModule): bool {
        paid_mod.is_hidden
    }

    public fun get_report_count(paid_mod: &PaidModule): u64 {
        paid_mod.report_count
    }

    public fun get_royalty_bps(paid_mod: &PaidModule): u64 {
        paid_mod.creator_royalty_bps
    }

    public fun get_arweave_url(paid_mod: &PaidModule): vector<u8> {
        paid_mod.arweave_url
    }

    public fun get_title(paid_mod: &PaidModule): vector<u8> {
        paid_mod.title
    }

    public fun get_description(paid_mod: &PaidModule): vector<u8> {
        paid_mod.description
    }

    public fun get_file_info(paid_mod: &PaidModule): (u64, vector<u8>) {
        (paid_mod.file_size_bytes, paid_mod.content_hash)
    }

    public fun get_timestamps(paid_mod: &PaidModule): (u64, u64) {
        (paid_mod.created_at, paid_mod.updated_at)
    }

    public fun get_supply_info(paid_mod: &PaidModule): (u64, u64, bool) {
        (
            paid_mod.current_supply,
            paid_mod.max_supply,
            is_supply_exhausted(paid_mod)
        )
    }

    // ============================================================
    // TEST HELPERS (hanya untuk unit test)
    // ============================================================
    #[test_only]
    public fun create_module_for_testing(
        creator: address,
        price: u64,
        is_standard: bool,
        ctx: &mut TxContext,
    ): PaidModule {
        let module_type = if (is_standard) { TYPE_STANDARD } else { TYPE_COLLECTIBLE };
        let max_supply = if (is_standard) { 0 } else { 10 };
        PaidModule {
            id: object::new(ctx),
            title: b"Test Module",
            description: b"Test Description",
            creator,
            arweave_url: b"https://arweave.net/test",
            price,
            module_type,
            max_supply,
            current_supply: 0,
            creator_royalty_bps: 0,
            file_size_bytes: 1024,
            content_hash: b"test_hash_123",
            report_count: 0,
            is_hidden: false,
            created_at: 0,
            updated_at: 0,
        }
    }

    #[test_only]
    #[allow(lint(custom_state_change))]
    public fun share_module_for_testing(paid_mod: PaidModule) {
        transfer::share_object(paid_mod);
    }

    #[test_only]
    public fun set_max_supply_for_testing(paid_mod: &mut PaidModule, new_max_supply: u64) {
        paid_mod.max_supply = new_max_supply;
    }

    #[test_only]
    public fun destroy_module_for_testing(paid_mod: PaidModule) {
        let PaidModule {
            id,
            title: _,
            description: _,
            creator: _,
            arweave_url: _,
            price: _,
            module_type: _,
            max_supply: _,
            current_supply: _,
            creator_royalty_bps: _,
            file_size_bytes: _,
            content_hash: _,
            report_count: _,
            is_hidden: _,
            created_at: _,
            updated_at: _,
        } = paid_mod;
        object::delete(id);
    }
}