/// Module: sui_fund
# [allow(lint(self_transfer))]
module sui_fund::fund{
    use sui::sui::SUI;
    use sui::balance::{Self, Balance};
    use sui::coin::{Self, Coin};

    // --- Errors ---
    const ETargetNotReached: u64 = 0;
    const ETargetReached: u64 = 1;
    const ECampaignEnded: u64 = 2;

    // --- Objects ---

    /// The Campaign 
    public struct Campaign has key {
        id: UID,
        target: u64,
        raised: Balance<SUI>,
        ended: bool
    }

    /// Admin Capability
    public struct AdminCap has key, store {
        id: UID,
        campaign_id: address
    }

    public struct Receipt has key, store {
        id: UID,
        campaign_id: address,
        amount: u64
    }

    // --- Entry Function ---

    /// Create a Campaign
    public fun create_campaign(target: u64, ctx: &mut TxContext) {
        let campaign_uid = object::new(ctx);
        let campaign_addr = object::uid_to_address(&campaign_uid);

        // Create Campaign
        let campaign = Campaign {
            id: campaign_uid,
            target,
            raised: balance::zero(),
            ended: false
        };

        // Create the Admin Cap
        let admin_cap = AdminCap {
            id : object::new(ctx),
            campaign_id : campaign_addr
        };

        // Share the campaign
        transfer::share_object(campaign);

        // Give admin rights to the creator
        transfer::public_transfer(admin_cap, tx_context::sender(ctx));
    }

    // Donate
    public fun donate(campaign: &mut Campaign, payment: Coin<SUI>, ctx: &mut TxContext) {
        assert!(campaign.ended == false, ECampaignEnded);

        let amount = coin::value(&payment);
        let campaign_addr = object::uid_to_address(&campaign.id);

        // Turn Coin into Balance adn add to campaign
        let coin_balance = coin::into_balance(payment);
        balance::join(&mut campaign.raised, coin_balance);

        // Mint the Receipt for the user
        let receipt = Receipt {
            id: object::new(ctx),
            campaign_id: campaign_addr,
            amount
        };

        transfer::public_transfer(receipt, tx_context::sender(ctx));
    }

    /// Withdraw
    /// Requires the AdminCap, This proves you are the owner.
    public fun withdraw_funds(
        cap: &AdminCap,
        campaign: &mut Campaign,
        ctx: &mut TxContext
    ){
        // Verify this Cap belongs to this Campaign
        assert!(cap.campaign_id == object::uid_to_address(&campaign.id), 0);

        // Check Logic
        let total_raised = balance::value(&campaign.raised);
        assert!(total_raised >= campaign.target, ETargetNotReached);

        campaign.ended =  true;

        // Take all funds out
        let funds = balance::split(&mut campaign.raised, total_raised);

        // Turn balance back into a Coin Object to send it
        let coin_to_send = coin::from_balance(funds, ctx);

        transfer::public_transfer(coin_to_send, tx_context::sender(ctx));
    }

    /// Refund
    /// User provides the Receipt. We burn it and return funds.
    public fun refund(
        receipt: Receipt,
        campaign: &mut Campaign,
        ctx: &mut TxContext
    ) {
        // Verify Receipt matched Campaign
        assert!(receipt.campaign_id == object::uid_to_address(&campaign.id), 0);

        assert!(balance::value(&campaign.raised) < campaign.target, ETargetReached);

        let Receipt {id, campaign_id: _, amount} = receipt;

        // Take money out of campaign
        let refund_balance = balance::split(&mut campaign.raised, amount);
        let coin_to_send = coin::from_balance(refund_balance, ctx);

        // Delete the receipt object
        object::delete(id);

        transfer::public_transfer(coin_to_send, tx_context::sender(ctx));
    }
}

