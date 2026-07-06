// ============================================================
// FILE: tests/coinspace_marketplace_tests.move
// TEST: Unit Test untuk Marketplace Module
// ============================================================
#[test_only]
module coinspace_contract::coinspace_marketplace_tests {
    use sui::test_scenario;
    use sui::coin;
    use sui::sui::SUI;
    use sui::clock;

    use coinspace_contract::coinspace_marketplace;
    use coinspace_contract::coinspace_config;
    use coinspace_contract::coinspace_module;
    use coinspace_contract::coinspace_receipt;

    const DEFAULT_FEE_BPS: u64 = 500;

    // ============================================================
    // TEST 1: Purchase Standard Module (Unlimited Supply)
    // ============================================================
    #[test]
    fun test_successful_purchase_standard() {
        let admin = @0xAD;
        let creator = @0xBB;
        let buyer = @0xCC;
        let fee_vault = @0xFA;

        let mut scenario_val = test_scenario::begin(admin);
        let scenario = &mut scenario_val;

        // --- TX 1: Setup Platform ---
        let clock_obj = clock::create_for_testing(test_scenario::ctx(scenario));
        let config = coinspace_config::create_config_for_testing(fee_vault, test_scenario::ctx(scenario));
        coinspace_config::share_config_for_testing(config);

        // --- TX 2: Creator Publish Module ---
        test_scenario::next_tx(scenario, creator);
        let base_price_mist = 100_000_000_000; // 100 SUI
        let paid_module = coinspace_module::create_module_for_testing(
            creator,
            base_price_mist,
            true, // is_standard
            test_scenario::ctx(scenario)
        );
        let module_id = coinspace_module::get_id(&paid_module);
        coinspace_module::share_module_for_testing(paid_module);

        // --- TX 3: Buyer Purchase ---
        test_scenario::next_tx(scenario, buyer);
        let total_required_mist = base_price_mist + (base_price_mist * DEFAULT_FEE_BPS) / 10000;
        let mut payment_coin = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        coinspace_marketplace::purchase_standard(
            &config,
            &mut paid_module,
            &mut payment_coin,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        test_scenario::return_shared(config);
        test_scenario::return_shared(paid_module);
        coin::burn_for_testing(payment_coin);

        // --- TX 4: Verifikasi ---
        test_scenario::next_tx(scenario, buyer);
        let received_receipt: coinspace_receipt::AccessReceipt =
            test_scenario::take_from_sender(scenario);
        assert!(coinspace_receipt::get_module_id(&received_receipt) == module_id, 1);
        assert!(coinspace_receipt::get_buyer(&received_receipt) == buyer, 2);

        test_scenario::return_to_sender(scenario, received_receipt);

        // Cleanup
        test_scenario::next_tx(scenario, admin);
        let config = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);
        let paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        coinspace_config::destroy_config_for_testing(config);
        coinspace_module::destroy_module_for_testing(paid_module);
        clock::destroy_for_testing(clock_obj);
        test_scenario::end(scenario_val);
    }

    // ============================================================
    // TEST 2: Purchase Collectible Module (Limited Supply)
    // ============================================================
    #[test]
    fun test_successful_purchase_collectible() {
        let admin = @0xAD;
        let creator = @0xBB;
        let buyer1 = @0xCC;
        let buyer2 = @0xDD;
        let fee_vault = @0xFA;

        let mut scenario_val = test_scenario::begin(admin);
        let scenario = &mut scenario_val;

        // --- TX 1: Setup Platform ---
        let clock_obj = clock::create_for_testing(test_scenario::ctx(scenario));
        let config = coinspace_config::create_config_for_testing(fee_vault, test_scenario::ctx(scenario));
        coinspace_config::share_config_for_testing(config);

        // --- TX 2: Creator Publish Collectible (max supply = 10) ---
        test_scenario::next_tx(scenario, creator);
        let base_price_mist = 50_000_000_000; // 50 SUI
        let paid_module = coinspace_module::create_module_for_testing(
            creator,
            base_price_mist,
            false, // is_collectible
            test_scenario::ctx(scenario)
        );
        let module_id = coinspace_module::get_id(&paid_module);
        coinspace_module::share_module_for_testing(paid_module);

        // --- TX 3: Buyer 1 Purchase ---
        test_scenario::next_tx(scenario, buyer1);
        let total_required_mist = base_price_mist + (base_price_mist * DEFAULT_FEE_BPS) / 10000;
        let mut payment_coin1 = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        // DI SINI FIXED: Pas 5 Argumen (config, paid_module, payment_coin1, clock_obj, ctx)
        coinspace_marketplace::purchase_collectible(
            &config,
            &mut paid_module,
            &mut payment_coin1,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        test_scenario::return_shared(config);
        test_scenario::return_shared(paid_module);
        coin::burn_for_testing(payment_coin1);

        // --- TX 4: Verify Buyer 1 ---
        test_scenario::next_tx(scenario, buyer1);
        let received_receipt1: coinspace_receipt::AccessReceipt =
            test_scenario::take_from_sender(scenario);
        assert!(coinspace_receipt::get_module_id(&received_receipt1) == module_id, 5);

        let paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let (current_supply, max_supply, is_exhausted) = coinspace_module::get_supply_info(&paid_module);
        assert!(current_supply == 1, 7);
        assert!(max_supply == 10, 8);
        assert!(!is_exhausted, 9);
        test_scenario::return_shared(paid_module);

        // --- TX 5: Buyer 2 Purchase ---
        test_scenario::next_tx(scenario, buyer2);
        let mut payment_coin2 = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module2 = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config2 = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        // DI SINI FIXED JUGA: Pas 5 Argumen
        coinspace_marketplace::purchase_collectible(
            &config2,
            &mut paid_module2,
            &mut payment_coin2,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        test_scenario::return_shared(config2);
        test_scenario::return_shared(paid_module2);
        coin::burn_for_testing(payment_coin2);

        // --- TX 6: Verify Buyer 2 ---
        test_scenario::next_tx(scenario, buyer2);
        let received_receipt2: coinspace_receipt::AccessReceipt =
            test_scenario::take_from_sender(scenario);
        assert!(coinspace_receipt::get_module_id(&received_receipt2) == module_id, 10);

        test_scenario::next_tx(scenario, buyer2);
        let paid_module3 = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let (current_supply2, _, _) = coinspace_module::get_supply_info(&paid_module3);
        assert!(current_supply2 == 2, 12);

        // ==================== CLEANUP & PEMBERSIHAN TOTAL ====================
        test_scenario::return_shared(paid_module3);

        // Kembalikan objek kuitansi berharga milik pembeli agar ownership clear
        test_scenario::return_to_address<coinspace_receipt::AccessReceipt>(buyer1, received_receipt1);
        test_scenario::return_to_address<coinspace_receipt::AccessReceipt>(buyer2, received_receipt2);

        // Bersihkan data testing global agar memori aman
        test_scenario::next_tx(scenario, admin);
        let config_to_clean = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);
        let module_to_clean = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        
        coinspace_config::destroy_config_for_testing(config_to_clean);
        coinspace_module::destroy_module_for_testing(module_to_clean);
        clock::destroy_for_testing(clock_obj);

        // Hancurkan scenario utama di baris paling bontot
        test_scenario::end(scenario_val);
    }
    
    // ============================================================
    // TEST 3: Purchase Failed - Insufficient Payment
    // ============================================================
    #[test]
    #[expected_failure(abort_code = coinspace_contract::coinspace_errors::EInsufficientPayment, location = coinspace_contract::coinspace_marketplace)]
    fun test_purchase_insufficient_payment() {
        let admin = @0xAD;
        let creator = @0xBB;
        let buyer = @0xCC;
        let fee_vault = @0xFA;

        let mut scenario_val = test_scenario::begin(admin);
        let scenario = &mut scenario_val;

        // --- TX 1: Setup ---
        let clock_obj = clock::create_for_testing(test_scenario::ctx(scenario));
        let config = coinspace_config::create_config_for_testing(fee_vault, test_scenario::ctx(scenario));
        coinspace_config::share_config_for_testing(config);

        // --- TX 2: Creator Publish ---
        test_scenario::next_tx(scenario, creator);
        let base_price_mist = 100_000_000_000;
        let paid_module = coinspace_module::create_module_for_testing(
            creator,
            base_price_mist,
            true,
            test_scenario::ctx(scenario)
        );
        coinspace_module::share_module_for_testing(paid_module);

        // --- TX 3: Buyer attempts with insufficient payment ---
        test_scenario::next_tx(scenario, buyer);
        let insufficient_amount = 50_000_000_000;
        let mut payment_coin = coin::mint_for_testing<SUI>(insufficient_amount, test_scenario::ctx(scenario));
        let mut paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        coinspace_marketplace::purchase_standard(
            &config,
            &mut paid_module,
            &mut payment_coin,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        // Cleanup (not reached)
        test_scenario::return_shared(config);
        test_scenario::return_shared(paid_module);
        coin::burn_for_testing(payment_coin);
        clock::destroy_for_testing(clock_obj);
        test_scenario::end(scenario_val);
    }

    // ============================================================
    // TEST 4: Purchase Failed - Module Hidden
    // ============================================================
    #[test]
    #[expected_failure(abort_code = coinspace_contract::coinspace_errors::EModuleHidden, location = coinspace_contract::coinspace_marketplace)]
    fun test_purchase_hidden_module() {
        let admin = @0xAD;
        let creator = @0xBB;
        let buyer = @0xCC;
        let fee_vault = @0xFA;

        let mut scenario_val = test_scenario::begin(admin);
        let scenario = &mut scenario_val;

        // --- TX 1: Setup ---
        let clock_obj = clock::create_for_testing(test_scenario::ctx(scenario));
        let config = coinspace_config::create_config_for_testing(fee_vault, test_scenario::ctx(scenario));
        coinspace_config::share_config_for_testing(config);

        // --- TX 2: Creator Publish and Hide Module ---
        test_scenario::next_tx(scenario, creator);
        let base_price_mist = 100_000_000_000;
        let mut paid_module = coinspace_module::create_module_for_testing(
            creator,
            base_price_mist,
            true,
            test_scenario::ctx(scenario)
        );
        coinspace_module::mutate_moderation_status(&mut paid_module, 5, true, 12345);
        coinspace_module::share_module_for_testing(paid_module);

        // --- TX 3: Buyer attempts to purchase hidden module ---
        test_scenario::next_tx(scenario, buyer);
        let total_required_mist = base_price_mist + (base_price_mist * DEFAULT_FEE_BPS) / 10000;
        let mut payment_coin = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        coinspace_marketplace::purchase_standard(
            &config,
            &mut paid_module,
            &mut payment_coin,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        // Cleanup (not reached)
        test_scenario::return_shared(config);
        test_scenario::return_shared(paid_module);
        coin::burn_for_testing(payment_coin);
        clock::destroy_for_testing(clock_obj);
        test_scenario::end(scenario_val);
    }

    // ============================================================
    // TEST 5: Purchase Failed - Supply Exhausted (Collectible)
    // ============================================================
    #[test]
    #[expected_failure(abort_code = coinspace_contract::coinspace_errors::ESupplyExhausted, location = coinspace_contract::coinspace_marketplace)]
    fun test_purchase_exhausted_supply() {
        let admin = @0xAD;
        let creator = @0xBB;
        let buyer1 = @0xCC;
        let buyer2 = @0xDD;
        let fee_vault = @0xFA;

        let mut scenario_val = test_scenario::begin(admin);
        let scenario = &mut scenario_val;

        // --- TX 1: Setup ---
        let clock_obj = clock::create_for_testing(test_scenario::ctx(scenario));
        let config = coinspace_config::create_config_for_testing(fee_vault, test_scenario::ctx(scenario));
        coinspace_config::share_config_for_testing(config);

        // --- TX 2: Creator Publish Collectible (max supply = 1) ---
        test_scenario::next_tx(scenario, creator);
        let base_price_mist = 50_000_000_000;
        let mut paid_module = coinspace_module::create_module_for_testing(
            creator,
            base_price_mist,
            false, // is_collectible
            test_scenario::ctx(scenario)
        );
        coinspace_module::set_max_supply_for_testing(&mut paid_module, 1);
        coinspace_module::share_module_for_testing(paid_module);

        // --- TX 3: Buyer 1 buys the only copy ---
        test_scenario::next_tx(scenario, buyer1);
        let total_required_mist = base_price_mist + (base_price_mist * DEFAULT_FEE_BPS) / 10000;
        let mut payment_coin1 = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module1 = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config1 = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        coinspace_marketplace::purchase_collectible(
            &config1,
            &mut paid_module1,
            &mut payment_coin1,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        test_scenario::return_shared(config1);
        test_scenario::return_shared(paid_module1);
        coin::burn_for_testing(payment_coin1);

        // --- TX 4: Buyer 2 tries to buy (supply exhausted) ---
        test_scenario::next_tx(scenario, buyer2);
        let mut payment_coin2 = coin::mint_for_testing<SUI>(total_required_mist, test_scenario::ctx(scenario));
        let mut paid_module2 = test_scenario::take_shared<coinspace_module::PaidModule>(scenario);
        let config2 = test_scenario::take_shared<coinspace_config::PlatformConfig>(scenario);

        coinspace_marketplace::purchase_collectible(
            &config2,
            &mut paid_module2,
            &mut payment_coin2,
            &clock_obj,
            test_scenario::ctx(scenario)
        );

        // Cleanup (not reached)
        test_scenario::return_shared(config2);
        test_scenario::return_shared(paid_module2);
        coin::burn_for_testing(payment_coin2);
        clock::destroy_for_testing(clock_obj);
        test_scenario::end(scenario_val);
    }
}
