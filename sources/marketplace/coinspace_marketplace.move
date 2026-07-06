// ============================================================
// FILE: sources/coinspace_marketplace.move
// MODULE: Transaksi P2P & Split Logic
// ============================================================
module coinspace_contract::coinspace_marketplace {
    use sui::coin;
    use sui::coin::Coin;
    use sui::sui::SUI;
    use sui::clock::Clock;

    // Modul internal Coinspace
    use coinspace_contract::coinspace_config::{Self, PlatformConfig};
    use coinspace_contract::coinspace_module::{Self, PaidModule};
    use coinspace_contract::coinspace_receipt;
    use coinspace_contract::coinspace_errors;

    // =============================================================================
    // PURCHASE FLOW
    // =============================================================================

    /// Membeli modul tipe Standard (Mint on Demand, Unlimited Supply)
    #[allow(lint(self_transfer))]
    public fun purchase_standard(
        config: &PlatformConfig,
        paid_mod: &mut PaidModule,
        payment: &mut Coin<SUI>,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        let buyer = tx_context::sender(ctx);

        // Validasi
        coinspace_config::assert_not_paused(config);
        assert!(!coinspace_module::is_hidden(paid_mod), coinspace_errors::e_module_hidden());
        assert!(coinspace_module::is_standard(paid_mod), coinspace_errors::e_invalid_module_type());

        let base_price = coinspace_module::get_price(paid_mod);
        assert!(base_price > 0, coinspace_errors::e_invalid_module_type());

        // Hitung total pembayaran dengan fee dinamis
        let fee_bps = coinspace_config::get_fee_basis_points(config);
        let platform_fee = (base_price * fee_bps) / 10000;
        let total_required = base_price + platform_fee;

        assert!(coin::value(payment) >= total_required, coinspace_errors::e_insufficient_payment());

        // Split & Transfer
        let creator = coinspace_module::get_creator(paid_mod);
        split_and_transfer(payment, config, base_price, platform_fee, creator, ctx);

        // Mint receipt
        let mod_id = coinspace_module::get_id(paid_mod);
        let receipt = coinspace_receipt::mint_receipt(mod_id, buyer, clock, ctx);
        transfer::public_transfer(receipt, buyer);
    }

    /// Membeli modul tipe Collectible (Limited Supply)
    #[allow(lint(self_transfer))]
    public fun purchase_collectible(
        config: &PlatformConfig,
        paid_mod: &mut PaidModule,
        payment: &mut Coin<SUI>,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        let buyer = tx_context::sender(ctx);

        // Validasi
        coinspace_config::assert_not_paused(config);
        assert!(!coinspace_module::is_hidden(paid_mod), coinspace_errors::e_module_hidden());
        assert!(coinspace_module::is_collectible(paid_mod), coinspace_errors::e_invalid_module_type());
        assert!(!coinspace_module::is_supply_exhausted(paid_mod), coinspace_errors::e_supply_exhausted());

        let base_price = coinspace_module::get_price(paid_mod);
        assert!(base_price > 0, coinspace_errors::e_invalid_module_type());

        // Hitung total pembayaran dengan fee dinamis
        let fee_bps = coinspace_config::get_fee_basis_points(config);
        let platform_fee = (base_price * fee_bps) / 10000;
        let total_required = base_price + platform_fee;

        assert!(coin::value(payment) >= total_required, coinspace_errors::e_insufficient_payment());

        // Split & Transfer
        let creator = coinspace_module::get_creator(paid_mod);
        split_and_transfer(payment, config, base_price, platform_fee, creator, ctx);

        // Increment supply (khusus collectible)
        coinspace_module::increment_supply(paid_mod, clock);

        // Mint receipt
        let mod_id = coinspace_module::get_id(paid_mod);
        let receipt = coinspace_receipt::mint_receipt(mod_id, buyer, clock, ctx);
        transfer::public_transfer(receipt, buyer);
    }

    /// Klaim modul gratis (harga 0 SUI)
    #[allow(lint(self_transfer))]
    public fun claim_free_module(
        config: &PlatformConfig,
        paid_mod: &mut PaidModule,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        let buyer = tx_context::sender(ctx);

        // Validasi
        coinspace_config::assert_not_paused(config);
        assert!(!coinspace_module::is_hidden(paid_mod), coinspace_errors::e_module_hidden());
        assert!(coinspace_module::is_free(paid_mod), coinspace_errors::e_invalid_module_type());

        // Kalo collectible, cek supply & increment
        if (coinspace_module::is_collectible(paid_mod)) {
            assert!(!coinspace_module::is_supply_exhausted(paid_mod), coinspace_errors::e_supply_exhausted());
            coinspace_module::increment_supply(paid_mod, clock);
        };

        // Mint receipt (gratis, tanpa payment)
        let mod_id = coinspace_module::get_id(paid_mod);
        let receipt = coinspace_receipt::mint_receipt(mod_id, buyer, clock, ctx);
        transfer::public_transfer(receipt, buyer);
    }

    // =============================================================================
    // INTERNAL HELPERS
    // =============================================================================

    /// Split payment menjadi: platform fee + creator revenue
    /// Sisa koin (kelebihan) otomatis kembali ke pembeli
    fun split_and_transfer(
        payment: &mut Coin<SUI>,
        config: &PlatformConfig,
        base_price: u64,
        platform_fee: u64,
        creator: address,
        ctx: &mut TxContext
    ) {
        let total_required = base_price + platform_fee;
        assert!(coin::value(payment) >= total_required, coinspace_errors::e_insufficient_payment());

        // 1. Transfer platform fee
        let fee_coin = coin::split(payment, platform_fee, ctx);
        transfer::public_transfer(fee_coin, coinspace_config::get_fee_recipient(config));

        // 2. Transfer creator revenue
        let creator_coin = coin::split(payment, base_price, ctx);
        transfer::public_transfer(creator_coin, creator);

        // ✅ Sisa koin (payment) tetap di tangan pembeli
        // Karena payment adalah reference &mut, kelebihan otomatis kembali
    }
}