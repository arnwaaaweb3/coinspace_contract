// ============================================================
// FILE: sources/coinspace_receipt.move
// MODULE: Access Receipt (Tiket Digital Pembeli)
// ============================================================
module coinspace_contract::coinspace_receipt {

    use sui::clock::Clock;

    public struct AccessReceipt has key, store {
        id: UID,
        module_id: address,
        buyer: address,
        purchased_at: u64,
    }

    /// Mint receipt (hanya bisa dipanggil internal package)
    public(package) fun mint_receipt(
        module_id: address,
        buyer: address,
        clock: &Clock,
        ctx: &mut TxContext
    ): AccessReceipt {
        AccessReceipt {
            id: object::new(ctx),
            module_id,
            buyer,
            purchased_at: sui::clock::timestamp_ms(clock),
        }
    }

    // ============================================================
    // VIEW FUNCTIONS
    // ============================================================
    public fun get_module_id(receipt: &AccessReceipt): address {
        receipt.module_id
    }

    public fun get_buyer(receipt: &AccessReceipt): address {
        receipt.buyer
    }

    public fun get_purchased_at(receipt: &AccessReceipt): u64 {
        receipt.purchased_at
    }
}