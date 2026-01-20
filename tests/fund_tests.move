#[test_only]
module sui_fund::fund_tests {

    use sui::test_scenario;
    use sui_fund::fund;
    use sui_fund::fund::Campaign;
    use sui::coin;
    use sui::sui::{SUI};
    use sui_fund::fund::AdminCap;
    use sui::coin::Coin;

    const ADMIN: address = @0xA;
    const USER1: address = @0xB;
    const USER2: address = @0xC;

    #[test]
    fun test_campaign_success() {
        // Admin creates campaign with target 100
        let mut scenario = test_scenario::begin(ADMIN);
        {
            let ctx = test_scenario::ctx(&mut scenario);
            fund::create_campaign(100, ctx);
        };

        // User 1 Donates 60
        test_scenario::next_tx(&mut scenario, USER1);
        {
            let mut campaign = test_scenario::take_shared<Campaign>(&scenario);
            let ctx = test_scenario::ctx(&mut scenario);

            // Mint a face coin for testing
            let coin = coin::mint_for_testing<SUI>(60, ctx);

            fund::donate(&mut campaign, coin, ctx);
            test_scenario::return_shared(campaign);
        };

        // User 2 Donates 50 (Total 110)
        test_scenario::next_tx(&mut scenario, USER2);
        {
            let mut campaign = test_scenario::take_shared<Campaign>(&scenario);
            let  ctx = test_scenario::ctx(&mut scenario);

            let coin = coin::mint_for_testing<SUI>(50, ctx);
            fund::donate(&mut campaign, coin, ctx);

            test_scenario::return_shared(campaign);
        };

        // Admin Withdraw
        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let mut campaign = test_scenario::take_shared<Campaign>(&scenario);
            let admin_cap = test_scenario::take_from_sender<AdminCap>(&scenario);
            let ctx = test_scenario::ctx(&mut scenario);

            fund::withdraw_funds(&admin_cap, &mut campaign, ctx);

            test_scenario::return_shared(campaign);
            test_scenario::return_to_sender(&scenario, admin_cap);
        };

        // Verify Admin got the money
        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let coin = test_scenario::take_from_sender<Coin<SUI>>(&scenario);
            assert!(coin::value(&coin) == 110, 0);
            test_scenario::return_to_sender(&scenario, coin);
        };

        test_scenario::end(scenario);
    }

    #[test, expected_failure(abort_code = fund::ETargetNotReached)]
    fun test_withdraw_too_early() {
        let mut scenario = test_scenario::begin(ADMIN);

        // Admin creates campaign target 1000
        {
            let ctx = test_scenario::ctx(&mut scenario);
            fund::create_campaign(1000, ctx);
        };

        // Admin tries to withdraw immediately
        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let mut campaign = test_scenario::take_shared<Campaign>(&scenario);
            let admin_cap = test_scenario::take_from_sender<AdminCap>(&scenario);
            let ctx = test_scenario::ctx(&mut scenario);

            // Should fail here
            fund::withdraw_funds(&admin_cap, &mut campaign, ctx);

            test_scenario::return_shared(campaign);
            test_scenario::return_to_sender(&scenario, admin_cap);
        };

        test_scenario::end(scenario);
    }
}
