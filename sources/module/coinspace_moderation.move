// ============================================================
// FILE: sources/coinspace_moderation.move
// MODULE: Sistem Moderasi Komunitas & Pelaporan Konten
// ============================================================
module coinspace_contract::coinspace_moderation {
    
    use sui::event;
    use sui::clock::{Self, Clock};
    
    use coinspace_contract::coinspace_module::{Self, PaidModule};
    use coinspace_contract::coinspace_errors;

    // ============================================================
    // CONSTANTS & RULES
    // ============================================================
    const REPORT_THRESHOLD: u64 = 5; // Auto-hide setelah 5 report

    // ============================================================
    // MODERATION EVENTS
    // ============================================================
    public struct ModuleReported has copy, drop {
        module_id: address,
        reporter: address,
        report_count: u64,
        timestamp: u64,
    }

    public struct ModuleHidden has copy, drop {
        module_id: address,
        trigger: address,
        timestamp: u64,
    }

    public struct ModuleUnhidden has copy, drop {
        module_id: address,
        creator: address,
        timestamp: u64,
    }

    // ============================================================
    // REPORT FUNCTION (Community Report)
    // ============================================================
    /// Siapa pun bisa melaporkan modul jika kontennya melanggar aturan.
    /// Setelah melewati threshold (5 report), modul otomatis di-hide.
    public fun report_module(
        paid_mod: &mut PaidModule,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let reporter = tx_context::sender(ctx);
        let timestamp = clock::timestamp_ms(clock);
        let module_id = coinspace_module::get_id(paid_mod);

        // Baca current report count
        let current_count = coinspace_module::get_report_count(paid_mod);
        let new_count = current_count + 1;
        let should_hide = (new_count >= REPORT_THRESHOLD);

        // Update status via internal channel
        coinspace_module::mutate_moderation_status(
            paid_mod,
            new_count,
            should_hide,
            timestamp,
        );

        // Emit event kalo di-hide
        if (should_hide) {
            event::emit(ModuleHidden {
                module_id,
                trigger: reporter,
                timestamp,
            });
        };

        // Selalu emit event report
        event::emit(ModuleReported {
            module_id,
            reporter,
            report_count: new_count,
            timestamp,
        });
    }

    // ============================================================
    // UNHIDE FUNCTION (Hanya Creator)
    // ============================================================
    /// Creator bisa mengembalikan modul ke status visible setelah
    /// terbukti tidak bersalah atau false report.
    public fun unhide_module(
        paid_mod: &mut PaidModule,
        clock: &Clock,
        ctx: &mut TxContext,
    ) {
        let sender = tx_context::sender(ctx);
        let creator = coinspace_module::get_creator(paid_mod);
        assert!(sender == creator, coinspace_errors::e_not_creator());
        
        let timestamp = clock::timestamp_ms(clock);
        let module_id = coinspace_module::get_id(paid_mod);
        
        // Reset report count & unhide via internal channel
        coinspace_module::mutate_moderation_status(
            paid_mod,
            0,      // reset report count
            false,  // unhide
            timestamp,
        );
        
        event::emit(ModuleUnhidden {
            module_id,
            creator: sender,
            timestamp,
        });
    }

    // ============================================================
    // VIEW FUNCTIONS (Read-Only)
    // ============================================================
    public fun get_moderation_status(paid_mod: &PaidModule): (u64, bool) {
        (coinspace_module::get_report_count(paid_mod), coinspace_module::is_hidden(paid_mod))
    }

    public fun is_hidden(paid_mod: &PaidModule): bool {
        coinspace_module::is_hidden(paid_mod)
    }

    public fun get_report_count(paid_mod: &PaidModule): u64 {
        coinspace_module::get_report_count(paid_mod)
    }

    public fun get_report_threshold(): u64 {
        REPORT_THRESHOLD
    }

    // ============================================================
    // TEST HELPERS (hanya untuk unit test)
    // ============================================================
    #[test_only]
    public fun set_report_threshold_for_testing(): u64 {
        REPORT_THRESHOLD
    }
}